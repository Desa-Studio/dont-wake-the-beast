--!strict
-- EffectSteps: the steps the specs of Effects share: a client with a character and a screen, what
-- the server tells it when something worth celebrating happens, and what the effects show then.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

-- Reason: state messages are plain tables, as they cross the wire.
type Values = { [string]: any }

local COMMON = "meadow_common"
local PLOT = 3
local FRAME = 1 / 60

local EffectSteps = {}

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local root: BasePart
local coins = 0

function EffectSteps.send(values: Values)
	local listener = assert(harness.stateListener, "expected ClientState to listen")
	listener({ values = values, cleared = {} })
end

function EffectSteps.frame(seconds: number?)
	harness.frame:Fire(seconds or FRAME)
end

-- Lets `seconds` go by in short frames.
function EffectSteps.wait(seconds: number)
	for _ = 1, math.ceil(seconds / FRAME) do
		EffectSteps.frame()
	end
end

function EffectSteps.levels(feeder: number): Values
	return { Pen = 0, Feeder = feeder, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
end

-- The first message of the server.
function EffectSteps.join()
	coins = 5000
	EffectSteps.send({
		plot = PLOT,
		trip = {},
		pen = PenSteps.beasts(5, COMMON),
		coins = coins,
		uncollected = { value = 300, at = 0, rate = 5 },
		upgrades = EffectSteps.levels(1),
		speed = 140,
		rebirths = 2,
	})
	ClientHarness.check(harness)
end

-- Boots the client with its character and a screen, and returns its harness, its context and the
-- root of the character; `detail` arrives before anything starts.
function EffectSteps.boot(
	detail: ("High" | "Low")?
): (ClientHarness.Harness, ClientContext.ClientContext, BasePart)
	harness = ClientHarness.new()
	local screen = Instance.new("Folder")
	screen.Name = "Screen"
	screen.Parent = harness.viewRoot
	harness.guiRoot = screen
	if detail then
		require(StarterPlayer.StarterPlayerScripts.Client.Controllers.Effects).setDetail(detail)
	end
	ctx = ClientHarness.boot(harness)
	root = ClientHarness.character(harness, ctx.deps.userId :: number, harness.here)
	return harness, ctx, root
end

-- Takes the client down.
function EffectSteps.destroy()
	ClientHarness.destroy(harness)
end

-- The coins the server last told of.
function EffectSteps.coins(): number
	return coins
end

-- The anchor of every burst of `name` made so far.
function EffectSteps.made(name: string): { BasePart }
	local found = {}
	local effects = assert(harness.viewRoot:FindFirstChild("Effects"), "expected the effects")
	for _, item in effects:GetDescendants() do
		if item.Name == name and item:IsA("BasePart") then
			table.insert(found, item)
		end
	end
	return found
end

-- Whether `item` is seen in the world or on the screen.
local function shows(item: Instance): boolean
	if item:IsA("ParticleEmitter") then
		return item.Enabled
	elseif item:IsA("PVAdornment") then
		return item.Visible and item.Transparency < 1
	elseif item:IsA("GuiObject") then
		return item.Visible and item.BackgroundTransparency < 1
	end
	return item:IsA("BasePart") and item.Transparency < 1
end

-- What the effects and the screen show of `className`, or of everything.
function EffectSteps.shown(className: string?): { Instance }
	local found = {}
	for _, item in harness.viewRoot:GetDescendants() do
		local inViews = item:FindFirstAncestor("Effects") or item:FindFirstAncestor("Screen")
		if inViews and shows(item) and (className == nil or item:IsA(className)) then
			table.insert(found, item)
		end
	end
	return found
end

-- The bursts of `name` that play now.
function EffectSteps.playing(name: string): { BasePart }
	local found = {}
	for _, spot in EffectSteps.made(name) do
		for _, item in spot:GetDescendants() do
			if shows(item) then
				table.insert(found, spot)
				break
			end
		end
	end
	return found
end

function EffectSteps.near(a: Vector3, b: Vector3, studs: number): boolean
	return (a - b).Magnitude <= studs
end

-- Takes a sleeping beast `offset` studs away into the arms and returns where it slept.
function EffectSteps.capture(offset: Vector3, species: string?): Vector3
	local model = ClientHarness.beast(harness, "Sleeping", offset)
	model:SetAttribute("Species", species or COMMON)
	ClientHarness.check(harness)
	local place = (model.PrimaryPart :: BasePart).Position
	model:SetAttribute("State", "Carried")
	model:SetAttribute("Carrier", ctx.deps.userId)
	EffectSteps.send({
		trip = { { id = model.Name, species = species or COMMON, value = 80, at = 0, rate = 1 } },
	})
	EffectSteps.frame()
	return place
end

-- Takes `count` sleeping beasts into the cart in one message.
function EffectSteps.captureMany(count: number)
	local trip = {}
	for index = 1, count do
		local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(index, -2, 6))
		table.insert(trip, { id = model.Name, species = COMMON, value = 80, at = 0, rate = 1 })
	end
	ClientHarness.check(harness)
	EffectSteps.send({ trip = trip })
	EffectSteps.frame()
end

-- Brings `species` home from the arms: it leaves the cargo and it is in the pen.
function EffectSteps.deliver(species: string, count: number)
	EffectSteps.send({
		trip = { { id = `home-{count}`, species = species, value = 80, at = 0, rate = 1 } },
	})
	local pen = PenSteps.beasts(count, COMMON)
	table.insert(pen, { species = species } :: any)
	EffectSteps.send({ trip = {}, pen = pen })
	EffectSteps.frame()
end

-- Collects the plate standing on it, `at` seconds of the server.
function EffectSteps.collect(at: number)
	local plate = WorldLayout.plot(PLOT).plate.center
	harness.ownPosition = Vector3.new(plate.x, 3, plate.z)
	coins += 300
	EffectSteps.send({ uncollected = { value = 300, at = at, rate = 0 } })
	EffectSteps.send({ coins = coins, uncollected = { value = 0, at = at, rate = 0 } })
	EffectSteps.frame()
end

function EffectSteps.rescue(outcome: string?)
	ClientHarness.notice(
		harness,
		{ kind = "purchase", key = "SecondChance", outcome = outcome or "rescued" }
	)
	EffectSteps.frame()
end

-- How each burst of the card is reached in the game, and where it must show.
export type Case = { read name: string, read play: () -> Vector3, read studs: number }
local CASES: { Case } = {
	{
		name = "Poof",
		studs = 0.1,
		play = function()
			return EffectSteps.capture(Vector3.new(6, -2, 0))
		end,
	},
	{
		name = "Confetti",
		studs = 12,
		play = function()
			EffectSteps.deliver(COMMON, 5)
			local pen = WorldLayout.plot(PLOT).pen
			return Vector3.new(pen.x, 0, pen.z)
		end,
	},
	{
		name = "CoinFly",
		studs = 3,
		play = function()
			EffectSteps.collect(1)
			local plate = WorldLayout.plot(PLOT).plate.center
			return Vector3.new(plate.x, 0, plate.z)
		end,
	},
	{
		name = "Glow",
		studs = 4,
		play = function()
			EffectSteps.send({ upgrades = EffectSteps.levels(2) })
			EffectSteps.frame()
			return root.Position
		end,
	},
	{
		name = "Rebirth",
		studs = 4,
		play = function()
			EffectSteps.send({ rebirths = 3 })
			EffectSteps.frame()
			return root.Position
		end,
	},
	{
		name = "Rescue",
		studs = 4,
		play = function()
			EffectSteps.rescue()
			return root.Position
		end,
	},
}
table.freeze(CASES)
EffectSteps.CASES = CASES

-- What `Low` keeps: pieces without glow, and none of them a particle.
local KEPT: { [string]: boolean } = { Glow = true, Rebirth = true, Rescue = true }
table.freeze(KEPT)
EffectSteps.KEPT = KEPT

return EffectSteps
