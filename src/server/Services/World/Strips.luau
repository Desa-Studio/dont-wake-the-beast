--!strict
-- Strips: the biomes of the map, one strip after the other in the order of Rules/WorldLayout
-- (decision D78). Each biome is a Model named after it with its ground, in the colour of
-- Config/Biomes, the lanes of its wild beasts, its potholes, its mud pools and its rocks
-- (Rules/SpawnRules); each biome after the first also has its gate: a translucent neon wall from side
-- to side that only the characters of the players who opened the biome walk through
-- (World/Characters). Each Model is tagged `Biome` and gets the attribute `Built` with its last part:
-- from then on Controllers/BiomeView dresses it on each client, which only needs what is laid here.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local BiomeLooks = require(ReplicatedStorage.Shared.Config.BiomeLooks)
local Config = require(ReplicatedStorage.Shared.Config.World)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Characters = require(script.Parent.Characters)
local Parts = require(script.Parent.Parts)

-- The tag and the attribute every client follows the biomes by.
local BIOME_TAG = "Biome"
local BUILT = "Built"
-- A pothole is the dark of a hole in the lighter earth BiomeView lays round it.
local POTHOLE = Color3.fromRGB(44, 32, 26)
-- Its top: over the mud and barely over the earth, so that it reads as a hole and not as a lid.
local POTHOLE_TOP = 0.14
-- How far past the sides of its zone its oval reaches, so that its corners are not left out by much.
local POTHOLE_REACH = { x = 1.12, z = 1.35 }
-- Mud reads wetter than a pothole; its top stays under the potholes' marks, so where
-- a pool and a pothole overlap the pothole shows and nothing flickers.
local MUD = Color3.fromRGB(196, 146, 100)
local MUD_THICKNESS = Parts.MARK_THICKNESS / 2
-- A lane is ground trodden flat by the beast that runs over it: under the mud and the potholes.
local LANE_THICKNESS = Parts.MARK_THICKNESS / 5
local LANE_SHADE = 0.22
-- The rocks are a warm grey that stands out from the ground of Canyon and from the mud. Each goes
-- this far into the ground, so no seam shows under it.
local ROCK = Color3.fromRGB(205, 175, 150)
local ROCK_ROOT = 0.5
-- The gates glow mint: a light that reads as "closed" without the red of a danger.
local GATE = Color3.fromRGB(120, 255, 200)
local GATE_TRANSPARENCY = 0.5

local Strips = {}

-- The ground of biome `name`, in its colour of Config/Biomes, the whole strip long and wide.
local function buildGround(name: string, model: Model)
	local strip = WorldLayout.biome(name)
	local center = { x = 0, z = -(strip.start + strip.length / 2) }
	local size = { x = strip.width, z = strip.length }
	local ground = Parts.slab("Ground", center, size, 0, Parts.GROUND_THICKNESS)
	ground.Color = Biomes[name].Color
	ground.Material = BiomeLooks[name].Ground
	ground.Parent = model
end

-- The ground `zone` a wild beast of biome `name` runs over, darker than the rest: a mark that nothing
-- bumps into, hits or touches.
local function buildLane(name: string, zone: WorldLayout.Zone, model: Model)
	local lane = Parts.slab("Lane", zone.center, zone.size, LANE_THICKNESS, LANE_THICKNESS)
	lane.Color = Biomes[name].Color:Lerp(Color3.new(), LANE_SHADE)
	lane.Material = BiomeLooks[name].Ground
	lane.CanCollide = false
	lane.CanQuery = false
	lane.CanTouch = false
	lane.Parent = model
end

-- The gate of biome `name`: from the ground up to EdgeHeight, in the gate group of the biome.
local function buildGate(name: string, model: Model)
	local zone = WorldLayout.gate(name)
	local top = Config.EdgeHeight - Parts.GROUND_THICKNESS
	local gate = Parts.slab("Gate", zone.center, zone.size, top, Config.EdgeHeight)
	gate.Material = Enum.Material.Neon
	gate.Color = GATE
	gate.Transparency = GATE_TRANSPARENCY
	gate.CanQuery = false
	gate.CanTouch = false
	gate.CollisionGroup = Characters.gateGroup(name)
	gate.Parent = model
end

-- A pothole of `zone`: a flat mark on its side, drawn as the oval of a cylinder. What trips a player
-- is the zone (Hazards), not this.
local function buildPothole(zone: WorldLayout.Zone, model: Model)
	local hole = Parts.flatMark("Pothole", zone, POTHOLE)
	hole.Size = Vector3.new(Parts.MARK_THICKNESS, zone.size.x, zone.size.z)
	local y = POTHOLE_TOP - Parts.MARK_THICKNESS / 2
	hole.CFrame = CFrame.new(zone.center.x, y, zone.center.z) * CFrame.Angles(0, 0, math.pi / 2)
	-- The mesh is as wide as the shorter side of the part: its scale stretches it to both.
	local least = math.min(zone.size.x, zone.size.z)
	local oval = Instance.new("SpecialMesh")
	oval.MeshType = Enum.MeshType.Cylinder
	oval.Scale =
		Vector3.new(1, POTHOLE_REACH.x * zone.size.x / least, POTHOLE_REACH.z * zone.size.z / least)
	oval.Parent = hole
	hole.Parent = model
end

-- A mud pool of `zone`: a slab of the Mud material on the ground that nothing bumps into, hits
-- or touches (decision D80); Hazards finds who stands in it from the same zone.
local function buildMud(zone: WorldLayout.Zone, model: Model)
	local pool = Parts.slab("Mud", zone.center, zone.size, MUD_THICKNESS, MUD_THICKNESS)
	pool.Material = Enum.Material.Mud
	pool.Color = MUD
	pool.CanCollide = false
	pool.CanQuery = false
	pool.CanTouch = false
	pool.Parent = model
end

-- A rock of `zone`, `height` studs over the ground: solid to the characters and to their carts
-- (decision D80); Hazards finds who walks into it from the same zone.
local function buildRock(zone: WorldLayout.Zone, height: number, model: Model)
	local rock = Parts.slab("Rock", zone.center, zone.size, height, height + ROCK_ROOT)
	rock.Material = Enum.Material.Rock
	rock.Color = ROCK
	rock.CanTouch = false
	rock.Parent = model
end

-- Adds to `steps` every biome of the map under `map`: its ground, its lanes, potholes, mud pools and
-- rocks for `seed` and, after the first, its gate. The Model of each biome is there at once; its parts,
-- one per step.
function Strips.plan(map: Instance, seed: number, steps: { () -> () })
	for index, name in WorldLayout.biomes() do
		local model = Instance.new("Model")
		model.Name = name
		-- Every client has the whole map: its parts are few, and the far ones are the horizon.
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		CollectionService:AddTag(model, BIOME_TAG)
		model.Parent = map
		table.insert(steps, function()
			buildGround(name, model)
		end)
		for _, zone in SpawnRules.lanes(seed, name) do
			table.insert(steps, function()
				buildLane(name, zone, model)
			end)
		end
		for _, zone in SpawnRules.potholes(seed, name) do
			table.insert(steps, function()
				buildPothole(zone, model)
			end)
		end
		for _, zone in SpawnRules.mud(seed, name) do
			table.insert(steps, function()
				buildMud(zone, model)
			end)
		end
		local rocks = Biomes[name].Rocks
		for _, zone in SpawnRules.rocks(seed, name) do
			table.insert(steps, function()
				buildRock(zone, if rocks then rocks.Height else 0, model)
			end)
		end
		if index > 1 then
			table.insert(steps, function()
				buildGate(name, model)
			end)
		end
		table.insert(steps, function()
			model:SetAttribute(BUILT, true)
		end)
	end
end

return Strips
