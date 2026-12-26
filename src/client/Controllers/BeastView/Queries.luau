--!strict
-- Queries: what BeastView reads of the beasts' models, and the questions its peers ask about
-- them. Each question takes the set of models BeastView follows; none of them changes anything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

local BODY_NAME = "Body"
-- The states in which a beast lies in the world, where it is drawn and can be captured.
local LYING: { [string]: boolean } = { Sleeping = true, Loose = true }
table.freeze(LYING)
local STATES: { [string]: Beast.State } = {
	Sleeping = "Sleeping",
	Carried = "Carried",
	Loose = "Loose",
	Penned = "Penned",
	Gone = "Gone",
}
table.freeze(STATES)

local Queries = {}

-- The server's stand-in body of `model`, or nil while it has not streamed in.
function Queries.bodyOf(model: Model): BasePart?
	local body = model:FindFirstChild(BODY_NAME)
	return if body and body:IsA("BasePart") then body else nil
end

-- The state the server shows on `model`, or nil when it shows none it knows.
function Queries.stateOf(model: Model): Beast.State?
	local state = model:GetAttribute("State")
	return if type(state) == "string" then STATES[state] else nil
end

-- The text attribute `name` of `model`, or nil when it has none.
function Queries.textOf(model: Model, name: string): string?
	local value = model:GetAttribute(name)
	return if type(value) == "string" then value else nil
end

-- The species the server shows on `model`, or nil.
function Queries.speciesOf(model: Model): string?
	return Queries.textOf(model, "Species")
end

-- What to draw for the beast of `model`, playing `clip`.
function Queries.specOf(model: Model, clip: string): ClientContext.DrawingSpec
	return {
		name = model.Name,
		species = Queries.speciesOf(model),
		mutation = Queries.textOf(model, "Mutation"),
		size = Queries.textOf(model, CreatureView.SizeAttribute),
		clip = clip,
	}
end

-- Whether a beast in `state` lies in the world, where it is drawn.
function Queries.lies(state: Beast.State?): boolean
	return state ~= nil and LYING[state] == true
end

-- Whether `model` was laid for another player than `me` (Services/Beasts.layFor): for `me` it is not there, but in
-- the arms of that player.
function Queries.isOthers(model: Model, me: number?): boolean
	local laidFor = model:GetAttribute("LaidFor")
	return laidFor ~= nil and laidFor ~= me and Queries.lies(Queries.stateOf(model))
end

-- Whether the player `me` may capture `model`, wherever it is: it lies in the world, not for somebody else, and
-- it is not a loose beast they lost themselves, which the server refuses with lost_it.
function Queries.mayCapture(model: Model, me: number?): boolean
	local state = Queries.stateOf(model)
	local lostByMe = me ~= nil and model:GetAttribute("LostBy") == me
	return Queries.lies(state)
		and not (state == "Loose" and lostByMe)
		and not Queries.isOthers(model, me)
end

-- How far apart two points are on the ground, as the server measures reach.
local function groundDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- The id of the nearest beast of `models` that `me`, standing at `here`, may capture, with its
-- body streamed in and within Config/Trip.CaptureDistance on the ground. nil when none is.
function Queries.nearestCapturable<T>(models: { [Model]: T }, here: Vector3, me: number?): string?
	local nearest: string? = nil
	local best = TripConfig.CaptureDistance
	for model in models do
		local body, id = Queries.bodyOf(model), model:GetAttribute("BeastId")
		local distance = if body then groundDistance(body.Position, here) else math.huge
		if type(id) == "string" and distance <= best and Queries.mayCapture(model, me) then
			nearest, best = id, distance
		end
	end
	return nearest
end

-- The state of the beast of `models` with the id `beastId`, or nil when none has it.
function Queries.stateById<T>(models: { [Model]: T }, beastId: string): Beast.State?
	for model in models do
		if model:GetAttribute("BeastId") == beastId then
			return Queries.stateOf(model)
		end
	end
	return nil
end

-- Every model of `models` of a Carried beast with a carrier, and that carrier's UserId.
function Queries.carried<T>(models: { [Model]: T }): { [Model]: number }
	local found: { [Model]: number } = {}
	for model in models do
		local carrier = model:GetAttribute("Carrier")
		if Queries.stateOf(model) == "Carried" and type(carrier) == "number" then
			found[model] = carrier
		end
	end
	return found
end

-- The Sleeping beasts of `models` with a body and a species, wherever they are, that `me` sees.
-- `topOf` gives how far over the middle of its body the drawing of one reaches.
function Queries.sleeping<T>(
	models: { [Model]: T },
	me: number?,
	topOf: (value: T) -> number
): { ClientContext.NearBeast }
	local found: { ClientContext.NearBeast } = {}
	for model, value in models do
		local body, species = Queries.bodyOf(model), Queries.speciesOf(model)
		local id = model:GetAttribute("BeastId")
		local isSleeping = Queries.stateOf(model) == "Sleeping" and not Queries.isOthers(model, me)
		if body and isSleeping and type(id) == "string" and species then
			table.insert(found, {
				id = id,
				species = species,
				mutation = Queries.textOf(model, "Mutation"),
				size = Queries.textOf(model, CreatureView.SizeAttribute),
				stray = Queries.textOf(model, "Stray"),
				position = body.Position,
				body = body,
				top = topOf(value),
			})
		end
	end
	return found
end

-- Every Loose beast of `models` with its body that `me` may catch, and that body.
function Queries.catchable<T>(models: { [Model]: T }, me: number?): { [Model]: BasePart }
	local found: { [Model]: BasePart } = {}
	for model in models do
		local body = Queries.bodyOf(model)
		if body and Queries.stateOf(model) == "Loose" and Queries.mayCapture(model, me) then
			found[model] = body
		end
	end
	return found
end

return Queries
