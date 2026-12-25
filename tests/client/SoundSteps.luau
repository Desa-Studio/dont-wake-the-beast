--!strict
-- SoundSteps: what the specs of Audio do with the client: join, make each cue happen and read which
-- sounds play. Every sound gets the same asset id. It lasts 1.09 s of real time, after which its player
-- says it is not playing: nothing here waits for a frame of the engine between a cue and its reading.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

-- Reason: state messages are plain tables, as they cross the wire.
type Values = { [string]: any }

export type Steps = { harness: ClientHarness.Harness, ctx: ClientContext.ClientContext }
export type Cue = { read name: string, read run: (s: Steps) -> () }

local ASSET = "rbxassetid://9118823101"
local COMMON = "meadow_common"
local PLOT = 3

local SoundSteps = {}

function SoundSteps.new(): Steps
	local harness = ClientHarness.new()
	for name in Sounds do
		harness.sounds[name] = ASSET
	end
	-- Reason: `boot` sets it; no step runs before.
	return { harness = harness, ctx = nil :: any }
end

function SoundSteps.boot(s: Steps): ClientContext.ClientContext
	s.ctx = ClientHarness.boot(s.harness)
	return s.ctx
end

function SoundSteps.destroy(s: Steps)
	ClientHarness.destroy(s.harness)
end

function SoundSteps.send(s: Steps, values: Values, cleared: { string }?)
	local listener = assert(s.harness.stateListener, "expected ClientState to listen")
	listener({ values = values, cleared = cleared or {} })
end

-- A bar of the cargo that holds `value` now and does not fall.
function SoundSteps.carried(id: string, value: number): Values
	return { id = id, species = COMMON, value = value, at = 1000, rate = 0 }
end

function SoundSteps.cart(mode: string, cage: number): Values
	local state = { value = cage, at = 1000, rate = 0 }
	return { index = 1, slots = 2, mode = mode, cage = state, cageMax = 100 }
end

-- Lets the deferred engine signals run: they are queued before this thread is. A frame of the engine
-- would do it too, but on a busy PC one takes over a second: the sound would be over, and a test that
-- makes every cue happen waits for a dozen.
-- Only the first level of deferred signals runs: what one of them defers in turn comes later, so this
-- is no proof that something does not happen after a chain of two.
local function settle()
	task.defer(coroutine.running())
	coroutine.yield()
end

-- The same as ClientHarness.check, without a frame of the engine.
local function check(s: Steps)
	settle()
	s.harness.frame:Fire(BeastLook.ViewCheckSeconds)
end

-- The first message of the server, with `more` in it, and a look of every controller. The player
-- stands on their plate.
function SoundSteps.join(s: Steps, more: Values?)
	local center = WorldLayout.plot(PLOT).plate.center
	s.harness.ownPosition = Vector3.new(center.x, 3, center.z)
	local values: Values = {
		plot = PLOT,
		pen = { { species = COMMON } },
		coins = 100,
		uncollected = { value = 50, at = 1000, rate = 10 },
		upgrades = { Feeder = 1 },
		rebirths = 0,
		biomes = { "Meadow" },
		cart = SoundSteps.cart("parked", 100),
		-- The music waits for them (decision D98).
		settings = { sound = true, music = true, effects = "Auto", pajamas = true },
	}
	for key, value in more or {} do
		values[key] = value
	end
	SoundSteps.send(s, values)
	check(s)
end

-- The AudioPlayer of the sound `name`, or nil without one.
function SoundSteps.player(s: Steps, name: string): AudioPlayer?
	for _, instance in s.harness.viewRoot:GetDescendants() do
		if instance:IsA("AudioPlayer") and instance.Name == name then
			return instance
		end
	end
	return nil
end

function SoundSteps.isPlaying(s: Steps, name: string): boolean
	local player = SoundSteps.player(s, name)
	return player ~= nil and player.IsPlaying
end

-- The names of the sounds that play now, in order.
function SoundSteps.playing(s: Steps): { string }
	local names = {}
	for _, instance in s.harness.viewRoot:GetDescendants() do
		if instance:IsA("AudioPlayer") and instance.IsPlaying then
			table.insert(names, instance.Name)
		end
	end
	table.sort(names)
	return names
end

-- Stops everything that plays, so that only what comes next is read.
function SoundSteps.quiet(s: Steps)
	for _, name in SoundSteps.playing(s) do
		assert(SoundSteps.player(s, name), "expected a player"):Stop()
	end
end

-- The plate empties into the coins of the player.
function SoundSteps.collect(s: Steps)
	local now = s.harness.clock:now()
	SoundSteps.send(s, { uncollected = { value = 100, at = now, rate = 10 } })
	SoundSteps.send(s, { uncollected = { value = 0, at = now, rate = 10 } })
end

-- A carried beast `offset` studs from the camera that gets away awake, lost by `lostBy`.
function SoundSteps.escape(s: Steps, offset: Vector3, lostBy: number)
	local model = ClientHarness.beast(s.harness, "Carried", offset)
	check(s)
	model:SetAttribute("State", "Loose")
	model:SetAttribute("LostBy", lostBy)
	model:SetAttribute("Awake", true)
	settle()
end

local function purchase(outcome: string): (s: Steps) -> ()
	return function(s: Steps)
		local key = "SecondChance"
		ClientHarness.notice(s.harness, { kind = "purchase", key = key, outcome = outcome })
	end
end

local function sends(values: Values, cleared: { string }?): (s: Steps) -> ()
	return function(s: Steps)
		SoundSteps.send(s, values, cleared)
		check(s)
	end
end

local function pressButton(s: Steps)
	local Button = require(StarterPlayer.StarterPlayerScripts.Client.UI.Primitives.Button)
	local button = Button.new(s.harness.viewRoot, {
		text = "Go",
		theme = "green",
		style = "Stud",
		onActivated = function() end,
	})
	button.activate()
	button.setDisabled(true)
	button.destroy()
end

local function refuse(s: Steps)
	s.harness.answers.CartTakeOut = function(): unknown
		return { ok = false, code = "no_cart" }
	end
	s.ctx.CartControls.takeOut()
end

local function buyBiome(s: Steps)
	s.ctx.BiomeControls.buy("Swamp")
	SoundSteps.send(s, { biomes = { "Meadow", "Swamp" } })
end

-- What makes each cue happen after `join`, in an order in which each leaves the state the next needs.
SoundSteps.Cues = table.freeze({
	{
		name = "Bump",
		run = function(s: Steps)
			ClientHarness.notice(s.harness, { kind = "bump", hazard = "rock" })
		end,
	},
	{
		name = "Tantrum",
		run = function(s: Steps)
			SoundSteps.escape(s, Vector3.new(10, 0, 0), 1)
		end,
	},
	{
		name = "GuardStep",
		run = function(s: Steps)
			s.ctx.GuardView.Stepped:Fire(1)
		end,
	},
	{ name = "Capture", run = sends({ trip = { SoundSteps.carried("a", 31) } }) },
	{ name = "Restless", run = sends({ trip = { SoundSteps.carried("a", 29) } }) },
	{
		name = "Deliver",
		run = sends({ trip = {}, pen = { { species = COMMON }, { species = COMMON } } }),
	},
	{ name = "Coins", run = SoundSteps.collect },
	{ name = "CartOut", run = sends({ cart = SoundSteps.cart("out", 100) }) },
	{ name = "CageLow", run = sends({ cart = SoundSteps.cart("out", 29) }) },
	{ name = "CartBreak", run = sends({ cart = SoundSteps.cart("broken", 0) }) },
	{ name = "CartPark", run = sends({ cart = SoundSteps.cart("parked", 100) }) },
	{ name = "Upgrade", run = sends({ upgrades = { Feeder = 2 } }) },
	{ name = "Rebirth", run = sends({ rebirths = 1 }) },
	{ name = "Purchase", run = purchase("granted") },
	{ name = "Rescue", run = purchase("rescued") },
	{
		name = "Reward",
		run = function(s: Steps)
			s.ctx.CollectionControls.Claimed:Fire("Meadow", 5000)
		end,
	},
	{
		name = "Legendary",
		run = sends({ legendary = { species = "swamp_legendary", biome = "Swamp" } }),
	},
	{ name = "Unlock", run = buyBiome },
	{ name = "Click", run = pressButton },
	{ name = "Refused", run = refuse },
}) :: { Cue }

return SoundSteps
