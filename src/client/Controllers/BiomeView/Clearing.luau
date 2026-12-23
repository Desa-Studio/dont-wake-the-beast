--!strict
-- Clearing: hides what grows in a strip where a beast lies, asleep or lost, so no tree stands through
-- it, and shows it again once the beast goes. BiomeView gives it the things it plants and calls
-- `check` now and then; only a beast that lay down, moved or left since the last time costs anything.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local BlockParts = require(ReplicatedStorage.Shared.Infra.BlockParts)

-- One thing planted in a strip: where, how much room it takes, its parts as they are made and how
-- many beasts lie on it.
export type Thing = { x: number, z: number, room: number, parts: { BasePart }, beasts: number }

-- A beast that lies in the world: where, and what it hides.
type Lying = { at: Vector3, things: { Thing } }

local TAG = "Beast"
-- How far a beast of a species without a look of its own reaches from its middle.
local PLAIN_REACH = 2

local Clearing = {}

local planted: { [Model]: { Thing } } = {}
local lying: { [Model]: Lying } = {}
-- How far a beast of each species reaches, worked out once.
local reaches: { [string]: number } = {}

local function reachOf(model: Model): number
	local species = model:GetAttribute("Species")
	local look = if type(species) == "string" then BeastLook.Species[species] else nil
	if type(species) ~= "string" or look == nil then
		return PLAIN_REACH
	end
	local reach = reaches[species] or BlockParts.footprint(look.Blocks)
	reaches[species] = reach
	return reach
end

-- Where `model` lies, or nil while it is carried, runs or has no body here.
local function placeOf(model: Model): Vector3?
	local state = model:GetAttribute("State")
	local lies = state == "Sleeping" or (state == "Loose" and model:GetAttribute("Awake") ~= true)
	local body = if lies then model.PrimaryPart else nil
	return if body then body.Position else nil
end

local function show(part: BasePart, thing: Thing)
	part.LocalTransparencyModifier = if thing.beasts > 0 then 1 else 0
end

-- Counts one beast more or less, `change`, on `thing`, and shows it or hides it if that decides it.
local function count(thing: Thing, change: number)
	local before = thing.beasts > 0
	thing.beasts += change
	if before ~= (thing.beasts > 0) then
		for _, part in thing.parts do
			show(part, thing)
		end
	end
end

local function leave(model: Model)
	local entry = lying[model]
	if entry then
		lying[model] = nil
		for _, thing in entry.things do
			count(thing, -1)
		end
	end
end

local function lie(model: Model, at: Vector3)
	local reach = reachOf(model)
	local under: { Thing } = {}
	for _, things in planted do
		for _, thing in things do
			local x, z, near = thing.x - at.X, thing.z - at.Z, thing.room + reach
			if x * x + z * z < near * near then
				table.insert(under, thing)
				count(thing, 1)
			end
		end
	end
	lying[model] = { at = at, things = under }
end

-- Follows from now on the `things` planted in the biome `model`, or none with nil.
function Clearing.plant(model: Model, things: { Thing }?)
	planted[model] = things
	-- Every beast is looked at again, against what there is now.
	for beast in lying do
		leave(beast)
	end
end

-- Adds `part`, just made, to `thing`.
function Clearing.grow(thing: Thing, part: BasePart)
	table.insert(thing.parts, part)
	show(part, thing)
end

-- Looks at which beasts lie where, and hides or shows what stands there.
function Clearing.check()
	for model in lying do
		if not model:HasTag(TAG) or not model:IsDescendantOf(game) then
			leave(model)
		end
	end
	for _, model in CollectionService:GetTagged(TAG) do
		if model:IsA("Model") then
			local at, entry = placeOf(model), lying[model]
			if entry and entry.at ~= at then
				leave(model)
				entry = nil
			end
			if at and entry == nil then
				lie(model, at)
			end
		end
	end
end

return Clearing
