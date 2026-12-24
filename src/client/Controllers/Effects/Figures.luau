--!strict
-- Figures: what a burst moves besides its particles: the coins that fly to the player, the ring that
-- climbs the character, the wave over the ground, the column of light of a rebirth and the bubble that wraps a beast. Each
-- one is made once, comes into the world when its burst starts and leaves it when it ends. In `Low`
-- they show without glow.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local ParticleSheets = require(ReplicatedStorage.Shared.Config.ParticleSheets)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Rings = require(script.Parent.Rings)
local Sheets = require(script.Parent.Sheets)

-- What a figure may need to know of the burst: how many coins, how wide the bubble or how far the wave,
-- and the color of that.
export type Extra = {
	read count: number?,
	read size: number?,
	read color: Color3?,
	-- How long the burst lasts.
	read seconds: number?,
}

export type Figure = {
	-- Comes into the world under `spot`, the anchor of its burst.
	read start: (spot: BasePart, extra: Extra) -> (),
	-- Shows itself `done` of its time through, from 0 to 1, at `place`; `goal` is where the player
	-- is.
	read step: (done: number, place: CFrame, goal: Vector3) -> (),
	read stop: () -> (),
	read setDetail: (detail: Creature.Detail) -> (),
}

local NEON, PLAIN = Enum.Material.Neon, Enum.Material.SmoothPlastic
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)

local COIN_SIZE = Vector3.new(0.3, 1.7, 1.7)
local COIN_COLOR = Color3.fromRGB(255, 222, 60)
-- The share of the time a coin flies, the rest is its turn to leave; how high it goes; how far from
-- the middle of the plate it leaves; and how fast it spins, in radians for the whole flight.
local COIN_FLIGHT = 0.6
local COIN_ARC = 5
local COIN_SCATTER = 2
local COIN_SPIN = 14
-- The golden angle spreads any number of coins evenly round the plate.
local COIN_TURN = math.rad(137.5)

local RING_COLOR = Color3.fromRGB(96, 255, 72)
local RING_RADIUS = 2.9
local RING_WIDTH = 0.45
local RING_HEIGHT = 0.5
-- How far down and up of the middle of the character the ring goes, and how far behind the first
-- one the second goes, as a share of the time.
local RING_LOW, RING_HIGH = -2.6, 3
local RING_DELAY = 0.2

local COLUMN_COLOR = Color3.fromRGB(255, 176, 64)
-- Without glow the gold turns brown in the shade: in `Low` it is paler.
local COLUMN_COLOR_LOW = Color3.fromRGB(255, 236, 150)
local COLUMN_WIDTH = 6
local COLUMN_HEIGHT = 60
local COLUMN_CLEAR = 0.65
-- The feet of the character, from the middle of it.
local FEET = 3

local BUBBLE_CLEAR = 0.45
-- The bubble has its full size after this share of the time, and bursts after that one.
local BUBBLE_GROWN = 0.3
local BUBBLE_BURSTS = 0.8

-- How thick the band of a wave is, as a share of how far it runs, and how high over the ground it goes
-- from the middle of the burst.
local WAVE_WIDTH = 0.1
local WAVE_DOWN = -0.6
local WAVE_TURN = 70
-- How far the dark one goes, in shares of the way of the other, and how dark it is.
local WAVE_SHORT, WAVE_DARK = 0.72, 0.5
local WAVE_STUDS = 12
-- The picture of the painted one is 64 pixels to each side of its middle, and the ring is drawn 54 out.
local PAINTED_MARGIN = 64 / 54

local function piece(name: string, shape: Enum.PartType, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Color = color
	part.Material = PLAIN
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

-- How far along a coin is that leaves `at` of the way through its turns.
local function coinProgress(done: number, at: number): number
	return math.clamp((done - at * (1 - COIN_FLIGHT)) / COIN_FLIGHT, 0, 1)
end

local function coins(): Figure
	local all: { Part } = {}
	local count = 0
	local function stop()
		for _, coin in all do
			coin.Parent = nil
			coin.Transparency = 1
		end
	end
	return {
		start = function(spot: BasePart, extra: Extra)
			count = extra.count or EffectLooks.CoinsMin
			for index = 1, count do
				local coin = all[index] or piece("Coin", Enum.PartType.Cylinder, COIN_COLOR)
				all[index] = coin
				coin.Size = COIN_SIZE
				coin.Transparency = 0
				coin.CFrame = spot.CFrame
				coin.Parent = spot
			end
		end,
		step = function(done: number, place: CFrame, goal: Vector3)
			for index = 1, count do
				local way = coinProgress(done, (index - 1) / count)
				local angle, coin = index * COIN_TURN, all[index]
				local scatter = Vector3.new(math.cos(angle), 0, math.sin(angle)) * COIN_SCATTER
				-- It leaves slowly and is pulled in faster and faster.
				local at = (place.Position + scatter):Lerp(goal, way * way)
				local lift = Vector3.new(0, COIN_ARC * math.sin(math.pi * way), 0)
				coin.CFrame = CFrame.new(at + lift) * CFrame.Angles(0, angle + COIN_SPIN * way, 0)
				if way >= 1 then
					coin.Transparency = 1
				end
			end
		end,
		stop = stop,
		setDetail = function() end,
	}
end

-- One hoop lying flat, unlit: its own green whatever the light of the biome.
local function hoop(): CylinderHandleAdornment
	local made = Instance.new("CylinderHandleAdornment")
	made.Name = "Ring"
	made.Color3 = RING_COLOR
	made.Height = RING_HEIGHT
	made.Radius = RING_RADIUS
	made.InnerRadius = RING_RADIUS - RING_WIDTH
	made.Visible = false
	return made
end

local function ring(): Figure
	local hoops = { hoop(), hoop() }
	return {
		start = function(spot: BasePart)
			for _, one in hoops do
				one.Adornee = spot
				one.Parent = spot
			end
		end,
		step = function(done: number)
			for index, one in hoops do
				local late = (index - 1) * RING_DELAY
				local way = math.clamp((done - late) / (1 - RING_DELAY), 0, 1)
				local height = RING_LOW + (RING_HIGH - RING_LOW) * math.sin(way * math.pi / 2)
				one.Visible = done >= late and way < 1
				one.CFrame = CFrame.new(0, height, 0) * CFrame.Angles(math.pi / 2, 0, 0)
				one.Transparency = way * way
			end
		end,
		stop = function()
			for _, one in hoops do
				one.Visible = false
				one.Parent = nil
			end
		end,
		setDetail = function() end,
	}
end

local function column(): Figure
	local beam = piece("Column", Enum.PartType.Cylinder, COLUMN_COLOR)
	return {
		start = function(spot: BasePart)
			beam.Parent = spot
		end,
		step = function(done: number, place: CFrame)
			-- It opens at once, holds and closes into a thread as it fades.
			local open = math.min(1, done / 0.12)
			local close = math.clamp((done - 0.45) / 0.55, 0, 1)
			local width = COLUMN_WIDTH * open * (1 - 0.85 * close * close)
			beam.Size = Vector3.new(COLUMN_HEIGHT, width, width)
			beam.Transparency = COLUMN_CLEAR + (1 - COLUMN_CLEAR) * close
			local middle = place.Position + Vector3.new(0, COLUMN_HEIGHT / 2 - FEET, 0)
			beam.CFrame = CFrame.new(middle) * UPRIGHT
		end,
		stop = function()
			beam.Transparency = 1
			beam.Parent = nil
		end,
		setDetail = function(detail: Creature.Detail)
			local isLow = detail == "Low"
			beam.Material = if isLow then PLAIN else NEON
			beam.Color = if isLow then COLUMN_COLOR_LOW else COLUMN_COLOR
		end,
	}
end

local function bubble(): Figure
	local ball = piece("Bubble", Enum.PartType.Ball, CreatureView.BubbleColor)
	local full = EffectLooks.BubbleArms
	return {
		start = function(spot: BasePart, extra: Extra)
			full = extra.size or EffectLooks.BubbleArms
			ball.Parent = spot
		end,
		step = function(done: number, place: CFrame)
			local grown = math.min(1, done / BUBBLE_GROWN)
			local gone = math.clamp((done - BUBBLE_BURSTS) / (1 - BUBBLE_BURSTS), 0, 1)
			-- It comes out a little too big and settles, and swells as it bursts.
			local swell = math.sin(grown * math.pi * 0.62) / math.sin(math.pi * 0.62)
			ball.Size = Vector3.one * math.max(0.05, full * (swell + 0.15 * gone))
			ball.Transparency = BUBBLE_CLEAR + (1 - BUBBLE_CLEAR) * gone
			ball.CFrame = place
		end,
		stop = function()
			ball.Transparency = 1
			ball.Parent = nil
		end,
		setDetail = function() end,
	}
end

-- The light ring of a wave, painted: one particle that lies on the ground (Config/ParticleSheets.Ring). Out
-- until it is let go.
local function paintedRing(): (Attachment, ParticleEmitter)
	local middle = Instance.new("Attachment")
	middle.Name = "Painted"
	middle.Position = Vector3.new(0, WAVE_DOWN, 0)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.LightEmission = 0
	emitter.LightInfluence = 0
	-- Slow enough to stay, and not still: the way it goes is what lays it flat.
	emitter.Speed = NumberRange.new(0.01)
	emitter.SpreadAngle = Vector2.zero
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	Sheets.wear(emitter, ParticleSheets.Ring)
	emitter.Parent = middle
	return middle, emitter
end

-- How wide a painted ring that runs `studs` is along its life: as Rings, most of it at once.
local function widthOf(studs: number): NumberSequence
	local full = 2 * studs * PAINTED_MARGIN
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, full * 0.3),
		NumberSequenceKeypoint.new(0.2, full * 0.85),
		NumberSequenceKeypoint.new(1, full),
	})
end

-- A ring that runs over the ground and breaks, and a darker one behind it, which is the one that is seen
-- on snow. The first one is painted, but in `Low`, or while its picture is not uploaded, it is of plain arcs.
local function wave(): Figure
	local rings: { Rings.Ring } = {}
	local studs, isPlain, isPainted = WAVE_STUDS, false, false
	local middle: Attachment? = nil
	local painted: ParticleEmitter? = nil

	-- Lets the painted ring go from `spot`, to last `seconds`.
	local function paint(spot: BasePart, color: Color3, seconds: number)
		if middle == nil or painted == nil then
			middle, painted = paintedRing()
		end
		local emitter = painted
		if middle and emitter then
			middle.Parent = spot
			emitter.Color = ColorSequence.new(color)
			emitter.Lifetime = NumberRange.new(seconds)
			emitter.Size = widthOf(studs)
			emitter:Emit(1)
		end
	end

	return {
		start = function(spot: BasePart, extra: Extra)
			studs = extra.size or WAVE_STUDS
			local color = extra.color or RING_COLOR
			for index, one in { color, color:Lerp(Color3.new(), WAVE_DARK) } do
				rings[index] = rings[index] or Rings.build(spot, one, WAVE_DOWN)
				Rings.wear(rings[index], spot, one)
			end
			local seconds = extra.seconds
			isPainted = seconds ~= nil and not isPlain and ParticleSheets.Ring.Texture ~= nil
			if isPainted and seconds then
				paint(spot, color, seconds * (1 - RING_DELAY))
			end
		end,
		step = function(done: number)
			local width = studs * WAVE_WIDTH
			if isPainted then
				Rings.hide(rings[1])
			else
				Rings.draw(rings[1], done / (1 - RING_DELAY), studs, width, WAVE_TURN)
			end
			local late = (done - RING_DELAY) / (1 - RING_DELAY)
			Rings.draw(rings[2], late, studs * WAVE_SHORT, width, -WAVE_TURN)
		end,
		stop = function()
			for _, one in rings do
				Rings.hide(one)
			end
		end,
		setDetail = function(detail: Creature.Detail)
			isPlain = detail == "Low"
			if isPlain and isPainted and painted then
				isPainted = false
				painted:Clear()
			end
		end,
	}
end

local BUILDERS: { [EffectLooks.FigureName]: () -> Figure } = {
	Coins = coins,
	Ring = ring,
	Column = column,
	Bubble = bubble,
	Wave = wave,
}
table.freeze(BUILDERS)

local Figures = {}

-- Makes the figure `name`, out of the world.
function Figures.build(name: EffectLooks.FigureName): Figure
	return BUILDERS[name]()
end

return Figures
