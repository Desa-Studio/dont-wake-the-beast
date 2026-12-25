--!strict
-- Chase: the drawings BeastView moves every frame rather than a few times per second. The server
-- moves the body of a beast that runs loose only every Config/Movement.CheckSeconds, so its drawing
-- glides and turns from one place to the next; a beast that has just woken up throws its tantrum
-- (Tantrums), or shakes on its body when enough others do. BeastView owns it and calls `step` every frame.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local Expressions = require(script.Parent.Expressions)
local Faces = require(script.Parent.Faces)
local Queries = require(script.Parent.Queries)
local Tantrums = require(script.Parent.Tantrums)

-- How long a glide takes: what the server lets pass between two places and a quarter more, so that
-- the drawing is still on its way when the next one comes a little late.
local GLIDE_SECONDS = MovementConfig.CheckSeconds * 1.25

-- How long a shake lasts and how much of it is left.
type Shake = { total: number, left: number }
-- A drawing on its way `from` a place `to` the last one the server gave: it has been `elapsed`
-- seconds on the way and is `at` now. `woken` is the drawing whose eyes it has opened.
type Glide = { from: CFrame, to: CFrame, at: CFrame, elapsed: number, woken: Model? }

local Chase = {}

local running: { [Model]: Glide } = {}
local shakes: { [Model]: Shake } = {}

-- Makes the drawing of `model` follow its body every frame while `runs`, or stop.
function Chase.run(model: Model, runs: boolean)
	local body = if runs then Queries.bodyOf(model) else nil
	if body == nil then
		running[model] = nil
	elseif running[model] == nil then
		local at = body.CFrame
		running[model] = { from = at, to = at, at = at, elapsed = 0, woken = nil }
	end
end

-- Has the drawing of `model` throw the tantrum of its species, or shake for `seconds`, fading out, when as
-- many as may show already do.
function Chase.shake(model: Model, seconds: number)
	if Tantrums.start(model) then
		shakes[model] = nil
		return
	end
	shakes[model] = { total = seconds, left = seconds }
end

-- Forgets `model`, whose drawing is gone.
function Chase.forget(model: Model)
	running[model] = nil
	shakes[model] = nil
	Tantrums.forget(model)
end

-- Whether Chase moves the drawing of `model` this frame, so nothing else should.
function Chase.owns(model: Model): boolean
	return running[model] ~= nil or shakes[model] ~= nil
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

-- Moves `glide` on by `seconds` towards `place`, where the body is now. A new place starts another
-- glide from where the drawing is; one too far to be a step of a running beast is taken at once.
local function advance(glide: Glide, place: CFrame, seconds: number)
	if place ~= glide.to then
		local far = (place.Position - glide.at.Position).Magnitude > BeastLook.GlideStuds
		glide.from, glide.to = if far then place else glide.at, place
		glide.elapsed = 0
	end
	glide.elapsed += seconds
	glide.at = glide.from:Lerp(glide.to, math.min(glide.elapsed / GLIDE_SECONDS, 1))
end

-- Moves the drawings of the running and shaking beasts after `seconds` of frame. `drawingOf`
-- gives the drawing of a model.
function Chase.step(seconds: number, drawingOf: (model: Model) -> Model?)
	for model, glide in running do
		local body, drawing = Queries.bodyOf(model), drawingOf(model)
		if body and drawing then
			if glide.woken ~= drawing then
				glide.woken = drawing
				Faces.wake(drawing)
				Expressions.want(drawing, "Furious")
			end
			advance(glide, body.CFrame, seconds)
			if shakes[model] == nil then
				drawing:PivotTo(Tantrums.advance(model, drawing, glide.at, seconds))
			end
		end
	end
	for model, shake in shakes do
		local offset = jitterOf(shake, seconds)
		if shake.left <= 0 then
			shakes[model] = nil
		end
		local body, drawing, glide = Queries.bodyOf(model), drawingOf(model), running[model]
		if body and drawing then
			drawing:PivotTo((if glide then glide.at else body.CFrame) + offset)
		end
	end
end

return Chase
