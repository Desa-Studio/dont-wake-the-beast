--!strict
-- Sleepers: the beasts that sleep in the world, looked up once for all the peers that ask in the same frame,
-- each with a radius of its own. BeastView has it forget them at every step and when one of them changes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Queries = require(script.Parent.Queries)

type NearBeast = ClientContext.NearBeast

local Sleepers = {}

local known: { NearBeast }? = nil

-- Has the next question look at the models again.
function Sleepers.forget()
	known = nil
end

-- The sleeping beasts of `models` that `me` sees within `radius` studs of `camera`. `topOf` gives how far over the middle
-- of its body the drawing of one reaches.
function Sleepers.near<T>(
	models: { [Model]: T },
	me: number?,
	camera: Vector3,
	radius: number,
	topOf: (value: T) -> number
): { NearBeast }
	local all = known or Queries.sleeping(models, me, topOf)
	known = all
	local found: { NearBeast } = {}
	for _, beast in all do
		if (beast.position - camera).Magnitude <= radius then
			table.insert(found, beast)
		end
	end
	return found
end

return Sleepers
