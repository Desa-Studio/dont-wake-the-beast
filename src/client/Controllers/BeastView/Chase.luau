--!strict
-- Chase: the drawings BeastView moves every frame rather than a few times per second: a beast
-- that runs loose follows its body, which the server moves, and a beast in a tantrum shakes on
-- it. BeastView owns it and calls `step` every frame.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Queries = require(script.Parent.Queries)

-- How long a shake lasts and how much of it is left.
type Shake = { total: number, left: number }

local Chase = {}

local running: { [Model]: boolean } = {}
local shakes: { [Model]: Shake } = {}

-- Makes the drawing of `model` follow its body every frame while `runs`, or stop.
function Chase.run(model: Model, runs: boolean)
	running[model] = if runs then true else nil
end

-- Shakes the drawing of `model` for `seconds`, fading out.
function Chase.shake(model: Model, seconds: number)
	shakes[model] = { total = seconds, left = seconds }
end

-- Forgets `model`, whose drawing is gone.
function Chase.forget(model: Model)
	running[model] = nil
	shakes[model] = nil
end

-- Whether Chase moves the drawing of `model` this frame, so nothing else should.
function Chase.owns(model: Model): boolean
	return running[model] == true or shakes[model] ~= nil
end

-- How far the drawing of a shaking beast is off its body now, after `seconds` more of `shake`.
local function jitterOf(shake: Shake, seconds: number): Vector3
	shake.left -= seconds
	if shake.left <= 0 then
		return Vector3.zero
	end
	local phase = (shake.total - shake.left) * BeastLook.ShakeSpeed
	local size = BeastLook.ShakeStuds * shake.left / shake.total
	return Vector3.new(math.sin(phase), 0, math.cos(phase)) * size
end

local function place(model: Model, drawing: Model?, offset: Vector3)
	local body = Queries.bodyOf(model)
	if body and drawing then
		drawing:PivotTo(body.CFrame + offset)
	end
end

-- Moves the drawings of the running and shaking beasts after `seconds` of frame. `drawingOf`
-- gives the drawing of a model.
function Chase.step(seconds: number, drawingOf: (model: Model) -> Model?)
	for model, shake in shakes do
		local offset = jitterOf(shake, seconds)
		if shake.left <= 0 then
			shakes[model] = nil
		end
		place(model, drawingOf(model), offset)
	end
	for model in running do
		if shakes[model] == nil then
			place(model, drawingOf(model), Vector3.zero)
		end
	end
end

return Chase
