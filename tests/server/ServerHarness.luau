--!strict
-- ServerHarness: boots the server modules against the doubles of tests/fakes, in the order of
-- Main, and holds the steps the service specs share: a player who enters, an action, a frame.
-- A spec calls `jest.resetModules()` before `boot`, so every test gets fresh modules, and
-- `destroy` after each test.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Config = require(ReplicatedStorage.Shared.Config.Persistence)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local RefusalCodes = require(ReplicatedStorage.Shared.Infra.Net.RefusalCodes)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)
local FakeAnalytics = require(ReplicatedStorage.Tests.fakes.FakeAnalytics)
local FakeBadgeDesk = require(ReplicatedStorage.Tests.fakes.FakeBadgeDesk)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local FakeCodeSource = require(ReplicatedStorage.Tests.fakes.FakeCodeSource)
local FakeHumanoidEvents = require(ReplicatedStorage.Tests.fakes.FakeHumanoidEvents)
local FakeMarketplace = require(ReplicatedStorage.Tests.fakes.FakeMarketplace)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)
local FakeProfileStore = require(ReplicatedStorage.Tests.fakes.FakeProfileStore)
local FakeScoreStore = require(ReplicatedStorage.Tests.fakes.FakeScoreStore)
local FakeStoreEvents = require(ReplicatedStorage.Tests.fakes.FakeStoreEvents)
local HarnessModules = require(script.Parent.HarnessModules)

type Answer = (player: Player, name: unknown, args: unknown, opId: unknown) -> Context.ActionResult
-- One message of PlayerStateSync on the wire.
type StateMessage = { values: { [string]: unknown }, cleared: { string } }

-- `modules`: names of services, or a module table (a double such as FakeTrip) used as it is.
-- `devTools` hands DevTools the root as its stage, as Main does in Studio. `sharedAhead` is how many
-- seconds the clock the clients share is ahead of the one of the server: 0 unless a test says so.
-- `purchases` are the trial purchases of `devTools`. Without `whenConnected`, as the services take
-- it, every player sees the game at once.
export type Options = {
	read modules: { string | Lifecycle.Module }?,
	read seed: number?,
	read world: boolean?,
	read devTools: boolean?,
	read sharedAhead: number?,
	read purchases: { read nextMode: () -> string }?,
	-- What sells instead of `marketplace` of the harness.
	read marketplace: ShopTypes.Marketplace?,
	read whenConnected: ((player: Player, fn: () -> ()) -> () -> ())?,
	-- How often a mother runs after who takes her beast, from 0 to 1; never without it, so that no test
	-- meets one by chance.
	read guards: number?,
}

export type Harness = {
	clock: FakeClock.FakeClock,
	frame: Packages.Signal<number>,
	players: FakePlayers.FakePlayers,
	-- Jumps and deaths reach the services only when a test fires them: `jump` and `die`.
	humanoidEvents: FakeHumanoidEvents.FakeHumanoidEvents,
	store: FakeProfileStore.FakeProfileStore,
	-- What the store reports about itself: the saves that fail, and what a test fires.
	storeEvents: FakeStoreEvents.FakeStoreEvents,
	-- The shop sells through it: nothing is for sale until a test says so.
	marketplace: FakeMarketplace.FakeMarketplace,
	-- Every event the analytics sent, in `sent`.
	analytics: FakeAnalytics.FakeAnalytics,
	-- The tag each player shows in the chat; none has an entry until the server gives one.
	chatTags: { [Player]: string? },
	-- Where the best Speeds are kept, and every pair of numbers the list of players was given.
	scores: FakeScoreStore.FakeScoreStore,
	-- The badges Roblox gave, and those it was asked for.
	badges: FakeBadgeDesk.FakeBadgeDesk,
	-- The gift codes of the live config: none until a test publishes them.
	giftCodes: FakeCodeSource.FakeCodeSource,
	-- What the team switched off in the live config: nothing until a test publishes it.
	switches: FakeCodeSource.FakeCodeSource,
	-- Who invited each player, by UserId, as Roblox says it.
	referrers: { [number]: unknown },
	stats: { [Player]: { { speed: number, rebirths: number } } },
	ctx: Context.ServerContext,
	root: Folder,
	-- Every state message and every notice the transport took, by player, in order.
	sent: { [Player]: { unknown } },
	notices: { [Player]: { unknown } },
	operations: number,
	seed: number?,
	-- Seconds since the Unix epoch: WALL_START plus the fake clock, so it moves with `step` and
	-- `run`. It is the `deps.wallTime` of the services.
	wallNow: () -> number,
	-- What NetRouter handed to the transport: the entry point of a real client call.
	answer: Answer?,
}

-- Where the fake clock starts.
local CLOCK_START = 1000
-- The Unix time the fake clock's 0 stands for: realistic, so that a `settledAt` hours back is still
-- a time after 1970.
local WALL_START = 1765000000
-- The length of one frame, as the frame signal reports it.
local FRAME_SECONDS = 1 / 60
-- What `run` lets pass in each step: the pace of the delivery check of Trip.
local RUN_STEP_SECONDS = 0.2
-- The steps of the tutorial (decision D90): a player with all of them did it.
local TUTORIAL_DONE = 7

local ServerHarness = {}

-- The Unix time of the fake clock's 0, for a spec that builds a saved `settledAt`.
ServerHarness.WALL_START = WALL_START

local function modulesOf(options: Options): { Lifecycle.Module }
	local known = HarnessModules.catalog()
	local modules: { Lifecycle.Module } = {}
	for _, entry in options.modules or HarnessModules.BOOT_ORDER do
		if type(entry) == "string" then
			local module = known[entry]
			if not module then
				error(`unknown module "{entry}"`, 0)
			end
			table.insert(modules, module)
		else
			table.insert(modules, entry)
		end
	end
	return modules
end

local function record(into: { [Player]: { unknown } }, player: Player, payload: unknown)
	local list = into[player]
	if not list then
		list = {}
		into[player] = list
	end
	table.insert(list, payload)
end

local function transportOf(h: Harness): Context.ServerTransport
	return {
		onAction = function(answer: Answer)
			h.answer = answer
		end,
		sendState = function(player: Player, payload: unknown)
			record(h.sent, player, payload)
		end,
		sendNotice = function(player: Player, payload: unknown)
			record(h.notices, player, payload)
		end,
	}
end

-- What the services receive from outside: the doubles of `h`.
local function depsOf(h: Harness, chosen: Options): Context.ServerDeps
	return {
		players = h.players:asService(),
		clock = function()
			return h.clock:now()
		end,
		serverTime = function()
			return h.clock:now() + (chosen.sharedAhead or 0)
		end,
		wallTime = h.wallNow,
		seed = chosen.seed or 1,
		frame = h.frame,
		net = transportOf(h),
		humanoidEvents = h.humanoidEvents:asEvents(),
		profileStore = h.store:asStore(),
		profileStoreEvents = FakeStoreEvents.asEvents(h.storeEvents),
		worldRoot = if chosen.world then h.root else nil,
		devTools = if chosen.devTools
			then { stage = h.root, purchases = chosen.purchases }
			else nil,
		marketplace = chosen.marketplace or h.marketplace:asMarketplace(),
		analytics = h.analytics:asSink(),
		whenConnected = chosen.whenConnected,
		guards = chosen.guards or 0,
		setChatTag = function(player: Player, tag: string?)
			h.chatTags[player] = tag
		end,
		showStats = function(player: Player, speed: number, rebirths: number)
			h.stats[player] = h.stats[player] or {}
			table.insert(h.stats[player], { speed = speed, rebirths = rebirths })
		end,
		bestSpeeds = h.scores:asStore(),
		badges = h.badges:asDesk(),
		giftCodes = h.giftCodes:asSource(),
		switches = h.switches:asSource(),
		referrerOf = function(player: Player): unknown
			return h.referrers[player.UserId]
		end,
	}
end

-- The profile a player of the harness starts with: the template of the game with the tutorial done
-- and told of what lies on the ground, so that the protection of the first beast, the steps and the tips stay
-- out of the specs of everything else. They played before, so they start without the free Second Chance. A spec of
-- the tutorial seeds `tutorialStep = 0` itself, with PenSteps.seeded.
function ServerHarness.veteran(): Profile.Profile
	local profile = ProfileRules.template()
	profile.createdAt = 1700000000
	profile.tutorialStep = TUTORIAL_DONE
	profile.metHazards = { pothole = true, mud = true, rock = true, noise = true }
	return profile
end

-- Boots the modules of `options` (Main's boot order by default) against fresh doubles.
function ServerHarness.boot(options: Options?): Harness
	local chosen: Options = options or {}
	local h = {
		clock = FakeClock.new(CLOCK_START),
		frame = Signal.new() :: Packages.Signal<number>,
		players = FakePlayers.new(),
		humanoidEvents = FakeHumanoidEvents.new(),
		store = FakeProfileStore.new(ServerHarness.veteran()),
		storeEvents = FakeStoreEvents.new(),
		marketplace = FakeMarketplace.new(),
		analytics = FakeAnalytics.new(),
		chatTags = {},
		scores = FakeScoreStore.new(),
		badges = FakeBadgeDesk.new(),
		giftCodes = FakeCodeSource.new(),
		switches = FakeCodeSource.new(),
		referrers = {},
		stats = {},
		root = Instance.new("Folder"),
		sent = {},
		notices = {},
		operations = 0,
		seed = chosen.seed,
	}
	-- Reason: `ctx` is filled below, once the modules have booted against the harness.
	local harness = (h :: any) :: Harness
	harness.store.onError = function(message: string, key: string)
		harness.storeEvents.OnError:Fire(message, Config.StoreName, key)
	end
	harness.wallNow = function(): number
		return WALL_START + harness.clock:now()
	end
	-- Reason: Lifecycle builds the context by name; these are the modules the spec asked for.
	harness.ctx = Lifecycle.run(modulesOf(chosen), depsOf(harness, chosen)) :: any
	return harness
end

-- A player in the game with a loaded profile and a character standing at `position`.
function ServerHarness.enter(
	h: Harness,
	userId: number,
	position: Vector3
): (Player, Context.Session)
	local player = h.players:join(userId)
	h.store:answer()
	h.players:spawn(player)
	local session = h.ctx.PlayerSession.get(player)
	assert(session and session.state == "ready", "expected a ready session")
	ServerHarness.moveTo(h, player, position)
	return player, session
end

-- Puts the character of `player` at `position`.
function ServerHarness.moveTo(_h: Harness, player: Player, position: Vector3)
	local character = player.Character
	assert(character, "expected a character")
	character:PivotTo(CFrame.new(position))
end

-- The Humanoid of the current character of `player`.
local function humanoidOf(player: Player): Humanoid
	local character = assert(player.Character, "expected a character")
	return assert(character:FindFirstChildOfClass("Humanoid"), "expected a Humanoid")
end

-- The character of `player` jumps, as the engine reports it.
function ServerHarness.jump(h: Harness, player: Player)
	h.humanoidEvents:jump(humanoidOf(player))
end

-- The character of `player` dies, as the engine reports it.
function ServerHarness.die(h: Harness, player: Player)
	h.humanoidEvents:die(humanoidOf(player))
end

-- Whether RefusalCodes says that the action `name` may be refused with `code`.
local function isListed(name: string, code: string): boolean
	local own = RefusalCodes.byAction[name]
	return table.find(RefusalCodes.common, code) ~= nil
		or (own ~= nil and table.find(own, code) ~= nil)
end

-- Sends an action the way a client would, each with its own operation id. Throws for a refusal that
-- RefusalCodes does not list: the client has no words for it.
function ServerHarness.act(
	h: Harness,
	session: Context.Session,
	name: string,
	args: Context.ActionArgs
): Context.ActionResult
	h.operations += 1
	local answer = h.ctx.NetRouter.dispatch(session, name, args, `op-{h.operations}`)
	if answer.ok == false and not isListed(name, answer.code) then
		error(`{name} answered "{answer.code}", which RefusalCodes does not list`, 2)
	end
	return answer
end

-- Lets `seconds` pass on the clock and runs one frame.
function ServerHarness.step(h: Harness, seconds: number)
	h.clock:advance(seconds)
	h.frame:Fire(FRAME_SECONDS)
end

-- Lets `seconds` pass in steps of RUN_STEP_SECONDS, one frame each.
function ServerHarness.run(h: Harness, seconds: number)
	local left = seconds
	while left > 0 do
		local slice = math.min(RUN_STEP_SECONDS, left)
		ServerHarness.step(h, slice)
		left -= slice
	end
end

-- The last value of `key` that reached the client of `player`, or nil if none did or it was
-- cleared since.
function ServerHarness.lastState(h: Harness, player: Player, key: string): unknown
	local messages = h.sent[player] or {}
	for index = #messages, 1, -1 do
		-- Reason: the harness's own transport only takes messages of PlayerStateSync.
		local message = messages[index] :: StateMessage
		if message.values[key] ~= nil then
			return message.values[key]
		end
		if table.find(message.cleared, key) then
			return nil
		end
	end
	return nil
end

-- How many messages to the client of `player` carried a value of `key`.
function ServerHarness.stateCount(h: Harness, player: Player, key: string): number
	local count = 0
	for _, payload in h.sent[player] or {} do
		-- Reason: see `lastState`.
		local message = payload :: StateMessage
		if message.values[key] ~= nil then
			count += 1
		end
	end
	return count
end

-- Takes out of the place what the harness put in it.
function ServerHarness.destroy(h: Harness)
	h.root:Destroy()
end

return ServerHarness
