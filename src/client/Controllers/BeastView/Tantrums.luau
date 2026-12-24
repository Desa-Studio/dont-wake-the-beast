--!strict
-- Tantrums: which beasts throw their tantrum now, and where the drawing of each one goes meanwhile (spec
-- 007, A1). Chase owns it and moves the drawings. No more than a few show at once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Tantrums)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local TantrumRules = require(ReplicatedStorage.Shared.Rules.TantrumRules)
local Queries = require(script.Parent.Queries)

-- A beast that woke up at `from`, with a body of `half` studs, and how long ago.
type Tantrum = {
	read plan: TantrumRules.Plan,
	read from: CFrame,
	read half: Vector3,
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
		half = body.Size / 2,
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

-- Where the drawing of `model`, at its tantrum, goes `seconds` after the last time, its body being at
-- `body`: there, once it is over.
function Tantrums.advance(model: Model, body: CFrame, seconds: number): CFrame
	local tantrum = playing[model]
	if tantrum == nil then
		return body
	end
	tantrum.seconds += seconds
	if tantrum.seconds >= tantrum.plan.seconds + Config.CatchUpSeconds then
		playing[model] = nil
		return body
	end
	return TantrumRules.place(tantrum.plan, tantrum.from, body, tantrum.seconds, tantrum.half)
end

return Tantrums
