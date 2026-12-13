--!strict
-- ServerHarness: boots the server modules against the doubles of tests/fakes, in the order of
-- Main, and holds the steps the service specs share: a player who enters, an action, a frame.
-- A spec calls `jest.resetModules()` before `boot`, so every test gets fresh modules, and
-- `destroy` after each test.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local FakeHumanoidEvents = require(ReplicatedStorage.Tests.fakes.FakeHumanoidEvents)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)
local FakeProfileStore = require(ReplicatedStorage.Tests.fakes.FakeProfileStore)
local FakeStoreEvents = require(ReplicatedStorage.Tests.fakes.FakeStoreEvents)

type Answer = (player: Player, name: unknown, args: unknown, opId: unknown) -> Context.ActionResult
-- One message of PlayerStateSync on the wire.
type StateMessage = { values: { [string]: unknown }, cleared: { string } }

-- `modules`: names of services, or a module table (a double such as FakeTrip) used as it is.
-- `devTools` hands DevTools the root as its stage, as Main does in Studio.
export type Options = {
	read modules: { string | Lifecycle.Module }?,
	read seed: number?,
	read world: boolean?,
	read devTools: boolean?,
}

export type Harness = {
	clock: FakeClock.FakeClock,
	frame: Packages.Signal<number>,
	players: FakePlayers.FakePlayers,
	-- Jumps and deaths reach the services only when a test fires them: `jump` and `die`.
	humanoidEvents: FakeHumanoidEvents.FakeHumanoidEvents,
	store: FakeProfileStore.FakeProfileStore,
	-- What the store reports about itself; Persistence hears it when a test fires one.
	storeEvents: FakeStoreEvents.FakeStoreEvents,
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

-- The boot order of Main, without DevTools, which only Studio boots.
local BOOT_ORDER = table.freeze({
	"PlayerSession",
	"PlayerInput",
	"NetRouter",
	"PlayerStateSync",
	"Persistence",
	"Wallet",
	"Upgrades",
	"Movement",
	"World",
	"Hazards",
	"Beasts",
	"Pen",
	"Trip",
	"Treadmill",
	"Rebirth",
})
-- Where the fake clock starts.
local CLOCK_START = 1000
-- The Unix time the fake clock's 0 stands for: realistic, so that a `settledAt` hours back is still
-- a time after 1970.
local WALL_START = 1765000000
-- The length of one frame, as the frame signal reports it.
local FRAME_SECONDS = 1 / 60
-- What `run` lets pass in each step: the pace of the delivery check of Trip.
local RUN_STEP_SECONDS = 0.2

local ServerHarness = {}

-- The Unix time of the fake clock's 0, for a spec that builds a saved `settledAt`.
ServerHarness.WALL_START = WALL_START

-- The modules a harness can boot, by name. Built on each call, after the spec reset the modules,
-- so that every boot gets fresh copies.
local function catalog(): { [string]: Lifecycle.Module }
	local Services = ServerScriptService.Server.Services
	return {
		PlayerSession = require(Services.PlayerSession),
		PlayerInput = require(Services.PlayerInput),
		NetRouter = require(Services.NetRouter),
		PlayerStateSync = require(ReplicatedStorage.Shared.Infra.PlayerStateSync),
		Persistence = require(Services.Persistence),
		Wallet = require(Services.Wallet),
		Upgrades = require(Services.Upgrades),
		Movement = require(Services.Movement),
		World = require(Services.World),
		Hazards = require(Services.Hazards),
		Beasts = require(Services.Beasts),
		Pen = require(Services.Pen),
		Trip = require(Services.Trip),
		Treadmill = require(Services.Treadmill),
		Rebirth = require(Services.Rebirth),
		DevTools = require(Services.DevTools),
	}
end

local function modulesOf(options: Options): { Lifecycle.Module }
	local known = catalog()
	local modules: { Lifecycle.Module } = {}
	for _, entry in options.modules or BOOT_ORDER do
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

-- Boots the modules of `options` (Main's boot order by default) against fresh doubles.
function ServerHarness.boot(options: Options?): Harness
	local chosen: Options = options or {}
	local h = {
		clock = FakeClock.new(CLOCK_START),
		frame = Signal.new() :: Packages.Signal<number>,
		players = FakePlayers.new(),
		humanoidEvents = FakeHumanoidEvents.new(),
		store = FakeProfileStore.new(ProfileRules.template()),
		storeEvents = FakeStoreEvents.new(),
		root = Instance.new("Folder"),
		sent = {},
		notices = {},
		operations = 0,
		seed = chosen.seed,
	}
	-- Reason: `ctx` is filled below, once the modules have booted against the harness.
	local harness = (h :: any) :: Harness
	harness.wallNow = function(): number
		return WALL_START + harness.clock:now()
	end
	local deps: Context.ServerDeps = {
		players = h.players:asService(),
		clock = function()
			return h.clock:now()
		end,
		-- The server's clock and the shared one are the same fake clock.
		serverTime = function()
			return h.clock:now()
		end,
		wallTime = harness.wallNow,
		seed = chosen.seed or 1,
		frame = h.frame,
		net = transportOf(harness),
		humanoidEvents = h.humanoidEvents:asEvents(),
		profileStore = h.store:asStore(),
		profileStoreEvents = FakeStoreEvents.asEvents(h.storeEvents),
		worldRoot = if chosen.world then h.root else nil,
		devTools = if chosen.devTools then { stage = h.root } else nil,
	}
	-- Reason: Lifecycle builds the context by name; these are the modules the spec asked for.
	harness.ctx = Lifecycle.run(modulesOf(chosen), deps) :: any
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

-- Sends an action the way a client would, each with its own operation id.
function ServerHarness.act(
	h: Harness,
	session: Context.Session,
	name: string,
	args: Context.ActionArgs
): Context.ActionResult
	h.operations += 1
	return h.ctx.NetRouter.dispatch(session, name, args, `op-{h.operations}`)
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
