--!strict
-- Hearts: the hearts that rise from a companion that somebody taps: a few of blocks, made once each and used
-- again, that look at the camera, go up and shrink away.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Companions)
local BlockParts = require(ReplicatedStorage.Shared.Infra.BlockParts)
local BlockTypes = require(ReplicatedStorage.Shared.Types.Block)

type Heart = { model: Model, from: Vector3, seconds: number }

local HEART = Config.Heart
-- A heart is five blocks wide and tall.
local UNIT = HEART.Studs / 5
-- The most at once: one more takes the place of the oldest.
local MOST = 4
-- The share of its time a heart grows in, and the one after which it shrinks.
local GROWN, SHRINKS = 0.2, 0.7
local SMALLEST = 0.05

-- A block of `wide` by `tall` units, `depth` deep, with its middle at `x` and `y` units.
local function block(
	name: string,
	x: number,
	y: number,
	wide: number,
	tall: number,
	color: Color3?
): BlockTypes.Block
	local depth = if color then 1.2 else 1
	return {
		Name = name,
		Size = Vector3.new(wide, tall, depth) * UNIT,
		Offset = Vector3.new(x, y, 0) * UNIT,
		Color = color or HEART.Color,
	}
end

local BLOCKS: { BlockTypes.Block } = {
	block("Middle", 0, 0.5, 5, 2),
	block("Left", -1, 2, 1, 1),
	block("Right", 1, 2, 1, 1),
	block("Low", 0, -1, 3, 1),
	block("Tip", 0, -2, 1, 1),
	block("Shine", -1, 1, 1, 1, HEART.Shine),
}

local Hearts = {}

local spares: { Heart } = {}
local rising: { Heart } = {}

local function make(): Heart
	local model = Instance.new("Model")
	model.Name = "Heart"
	for _, spec in BLOCKS do
		local part = BlockParts.make(spec, Enum.Material.SmoothPlastic)
		part.CastShadow = false
		part.Parent = model
	end
	model.WorldPivot = CFrame.identity
	return { model = model, from = Vector3.zero, seconds = 0 }
end

local function rest(heart: Heart)
	heart.model.Parent = nil
	table.insert(spares, heart)
end

-- A heart rises from `at`, under `parent`.
function Hearts.rise(at: Vector3, parent: Instance)
	if #rising >= MOST then
		rest(table.remove(rising, 1) :: Heart)
	end
	local heart = table.remove(spares) or make()
	heart.from, heart.seconds = at, 0
	heart.model:ScaleTo(SMALLEST)
	heart.model:PivotTo(CFrame.new(at))
	heart.model.Parent = parent
	table.insert(rising, heart)
end

-- How big a heart is after `share` of its time.
local function sizeAt(share: number): number
	if share < GROWN then
		return math.max(SMALLEST, share / GROWN)
	elseif share > SHRINKS then
		return math.max(SMALLEST, (1 - share) / (1 - SHRINKS))
	end
	return 1
end

-- Moves the hearts on by `seconds`, turned to `camera`.
function Hearts.step(seconds: number, camera: Vector3?)
	for index = #rising, 1, -1 do
		local heart = rising[index]
		heart.seconds += seconds
		local share = heart.seconds / HEART.Seconds
		if share >= 1 then
			table.remove(rising, index)
			rest(heart)
			continue
		end
		local at = heart.from + Vector3.new(0, HEART.RiseStuds * math.sin(share * math.pi / 2), 0)
		local seen = if camera then Vector3.new(camera.X, at.Y, camera.Z) else at
		heart.model:ScaleTo(sizeAt(share))
		heart.model:PivotTo(
			if (seen - at).Magnitude > 0.1 then CFrame.lookAt(at, seen) else CFrame.new(at)
		)
	end
end

-- Forgets every heart.
function Hearts.clear()
	for _, list in { rising, spares } do
		for _, heart in list do
			heart.model:Destroy()
		end
		table.clear(list)
	end
end

return Hearts
