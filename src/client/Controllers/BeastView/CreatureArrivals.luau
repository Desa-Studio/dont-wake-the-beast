--!strict
-- CreatureArrivals: the drawings that wait for the variant of their mutation, and which of them change
-- into it in a frame once its meshes are there. Changing one builds it again, which is too much work
-- to do for a whole pen at once. CreatureDrawings puts them here and changes the ones it is given.
local CreatureVariants = require(script.Parent.CreatureVariants)

-- A drawing that waits for the variant `key` of its creature: the parts to change then, and how far
-- under its pivot the ground is.
type Waiting = { key: string, parts: { Instance }, drop: number }

-- A drawing to change now into what `source` draws.
export type Due = {
	model: Model,
	parts: { Instance },
	drop: number,
	source: CreatureVariants.Source,
	distance: number,
}

local CreatureArrivals = {}

local waiting: { [Model]: Waiting } = {}
-- The variants that are there and may still have drawings to change.
local arrived: { [string]: CreatureVariants.Source } = {}

-- Has `model`, just filled, change into the variant `key` once it arrives.
function CreatureArrivals.await(model: Model, key: string, drop: number)
	local worn = {}
	for _, child in model:GetChildren() do
		if child ~= model.PrimaryPart then
			table.insert(worn, child)
		end
	end
	waiting[model] = { key = key, parts = worn, drop = drop }
	model.Destroying:Once(function()
		waiting[model] = nil
	end)
end

-- The variant `key` arrived as `source`, or will never do: nobody waits for that one any more.
function CreatureArrivals.arrive(key: string, source: CreatureVariants.Source?)
	arrived[key] = source
	if source == nil then
		for model, wait in waiting do
			if wait.key == key then
				waiting[model] = nil
			end
		end
	end
end

-- Whether there may be drawings to change: without any, a frame costs nothing here.
function CreatureArrivals.any(): boolean
	return next(arrived) ~= nil
end

local function nearestFirst(a: Due, b: Due): boolean
	return a.distance < b.distance
end

-- Takes out the drawings to change now, `limit` at most: the nearest to `camera` first, and the ones
-- out of the world last.
function CreatureArrivals.take(camera: Vector3?, limit: number): { Due }
	local due: { Due } = {}
	for model, wait in waiting do
		local source = arrived[wait.key]
		if source then
			local distance = 0
			if model.Parent == nil then
				distance = math.huge
			elseif camera then
				distance = (camera - model:GetPivot().Position).Magnitude
			end
			table.insert(due, {
				model = model,
				parts = wait.parts,
				drop = wait.drop,
				source = source,
				distance = distance,
			})
		end
	end
	if #due <= limit then
		table.clear(arrived)
	else
		table.sort(due, nearestFirst)
		for at = #due, limit + 1, -1 do
			due[at] = nil
		end
	end
	for _, each in due do
		waiting[each.model] = nil
	end
	return due
end

return CreatureArrivals
