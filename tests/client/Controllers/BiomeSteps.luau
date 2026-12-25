--!strict
-- BiomeSteps: what the specs of BiomeView do with a biome: lay one as the server does, say it is built and
-- look for what the client drew over it.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BiomeLooks = require(ReplicatedStorage.Shared.Config.BiomeLooks)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local BiomeSteps = {}

BiomeSteps.SEED = 7
-- What each client draws of a pothole, and not in the field.
BiomeSteps.RIM = "Rim"
BiomeSteps.DEEP = "Deep"
BiomeSteps.CLOD = "Clod"
-- How high a rock is laid here, half of it over the ground: about as much as the server's.
local ROCK_HEIGHT = 16

local function lay(model: Model, name: string, zone: WorldLayout.Zone, height: number)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = Vector3.new(zone.size.x, height, zone.size.z)
	part.Position = Vector3.new(zone.center.x, 0, zone.center.z)
	part.Parent = model
end

-- What the server lays for the biome `name`, without the attribute that says it is all there.
function BiomeSteps.biome(harness: ClientHarness.Harness, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	local strip = WorldLayout.biome(name)
	local center = { x = 0, z = -(strip.start + strip.length / 2) }
	lay(model, "Ground", { center = center, size = { x = strip.width, z = strip.length } }, 1)
	local laid: { [string]: { WorldLayout.Zone } } = {
		Rock = SpawnRules.rocks(BiomeSteps.SEED, name),
		Mud = SpawnRules.mud(BiomeSteps.SEED, name),
		Pothole = SpawnRules.potholes(BiomeSteps.SEED, name),
		Lane = SpawnRules.lanes(BiomeSteps.SEED, name),
	}
	for kind, zones in laid do
		for _, zone in zones do
			lay(model, kind, zone, if kind == "Rock" then ROCK_HEIGHT else 1)
		end
	end
	CollectionService:AddTag(model, "Biome")
	model.Parent = harness.serverRoot
	return model
end

-- Says that `model` is built and gives the client the frames to dress it.
function BiomeSteps.build(harness: ClientHarness.Harness, model: Model)
	model:SetAttribute("Built", #model:GetChildren())
	task.wait()
	for _ = 1, 5 do
		ClientHarness.advance(harness, 1 / 60)
	end
end

function BiomeSteps.dressingOf(harness: ClientHarness.Harness, name: string): { BasePart }
	local views = harness.viewRoot:FindFirstChild("BiomeViews")
	local view = views and views:FindFirstChild(name)
	local parts: { BasePart } = {}
	for _, item in if view then view:GetDescendants() else {} do
		if item:IsA("BasePart") then
			table.insert(parts, item)
		end
	end
	return parts
end

-- Those of the parts of `name` that are pieces of `pieces`.
function BiomeSteps.partsAs(
	harness: ClientHarness.Harness,
	name: string,
	pieces: { string }
): { BasePart }
	local found = {}
	for _, part in BiomeSteps.dressingOf(harness, name) do
		local model = part.Parent
		if model and table.find(pieces, model.Name) then
			table.insert(found, part)
		end
	end
	return found
end

-- Whether `part` is of a pothole.
function BiomeSteps.isOfHole(part: BasePart): boolean
	local name = part.Name
	return name == BiomeSteps.RIM or name == BiomeSteps.DEEP or name == BiomeSteps.CLOD
end

-- What grows in the field of `name`: neither a pothole nor what covers a hazard.
function BiomeSteps.fieldOf(harness: ClientHarness.Harness, name: string): { BasePart }
	local look, found = BiomeLooks[name], {}
	for _, part in BiomeSteps.dressingOf(harness, name) do
		local kind = (part.Parent :: Instance).Name
		if
			not BiomeSteps.isOfHole(part)
			and kind ~= look.Mud
			and not table.find(look.Rocks, kind)
		then
			table.insert(found, part)
		end
	end
	return found
end

return BiomeSteps
