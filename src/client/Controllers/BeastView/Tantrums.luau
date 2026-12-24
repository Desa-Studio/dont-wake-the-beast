--!strict
-- Tantrums: which beasts throw their tantrum now, and where the drawing of each one goes meanwhile (spec
-- 007, A1). Chase owns it and moves the drawings. No more than a few show at once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Tantrums)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local TantrumRules = require(ReplicatedStorage.Shared.Rules.TantrumRules)
local CreatureDrawings = require(script.Parent.CreatureDrawings)
local Queries = require(script.Parent.Queries)

-- A beast that woke up at `from` and how long ago, with how far its drawing reaches from its middle, once
-- there is one. The body of the server is as big for every species.
type Tantrum = {
	read plan: TantrumRules.Plan,
	read from: CFrame,
	box: TantrumRules.Box?,
	seconds: number,
}

local Tantrums = {}

local playing: { [Model]: Tantrum } = {}

-- Has the beast of `model` throw its tantrum from now on. Returns false when as many as may show already do,
-- or its body is not here.
function Tantrums.start(model: Model): boolean
	local body = Queries.bodyOf(model)
	local count = 0
	for other in playing do
		count += if other == model then 0 else 1
	end
	if body == nil or count >= Config.MaxShown then
		return false
	end
	playing[model] = {
		plan = TantrumRules.planOf(Queries.speciesOf(model), CameraShot.isStill()),
		from = body.CFrame,
		box = nil,
		seconds = 0,
	}
	return true
end

-- Whether the beast of `model` is at its tantrum.
function Tantrums.owns(model: Model): boolean
	return playing[model] ~= nil
end

-- Forgets the tantrum of `model`.
function Tantrums.forget(model: Model)
	playing[model] = nil
end

-- How far `drawing`, of a beast with `body`, reaches from its middle: as its creature stands, or its blocks.
local function boxOf(drawing: Model, body: BasePart): TantrumRules.Box
	local ground = -body.Size.Y / 2
	local box = CreatureDrawings.standingBox(drawing)
	if box then
		return { low = Vector3.new(box.low.X, ground, box.low.Z), high = box.high }
	end
	local middle, size = drawing:GetBoundingBox()
	local at = drawing:GetPivot():PointToObjectSpace(middle.Position)
	local low = at - size / 2
	return { low = Vector3.new(low.X, ground, low.Z), high = at + size / 2 }
end

-- Where `drawing`, that of `model`, at its tantrum, goes `seconds` after the last time, its body being
-- at `at`: there, once it is over.
function Tantrums.advance(model: Model, drawing: Model, at: CFrame, seconds: number): CFrame
	local tantrum, body = playing[model], Queries.bodyOf(model)
	if tantrum == nil or body == nil then
		return at
	end
	tantrum.seconds += seconds
	if tantrum.seconds >= tantrum.plan.seconds + Config.CatchUpSeconds then
		playing[model] = nil
		return at
	end
	local box = tantrum.box or boxOf(drawing, body)
	tantrum.box = box
	return TantrumRules.place(tantrum.plan, tantrum.from, at, tantrum.seconds, box)
end

return Tantrums
