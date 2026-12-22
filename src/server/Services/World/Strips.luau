--!strict
-- Strips: the biomes of the map, one strip after the other in the order of Rules/WorldLayout
-- (decision D78). Each biome is a Model named after it with its ground, in the colour of
-- Config/Biomes, its potholes, its mud pools and its rocks (Rules/SpawnRules); each biome after the
-- first also has its gate: a translucent neon wall from side to side that only the characters of the
-- players who opened the biome walk through (World/Characters).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Config = require(ReplicatedStorage.Shared.Config.World)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Characters = require(script.Parent.Characters)
local Parts = require(script.Parent.Parts)

local POTHOLE = Color3.fromRGB(105, 90, 75)
-- Mud reads darker and wetter than a pothole; its top stays under the potholes' marks, so where
-- a pool and a pothole overlap the pothole shows and nothing flickers.
local MUD = Color3.fromRGB(70, 55, 40)
local MUD_THICKNESS = Parts.MARK_THICKNESS / 2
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
	ground.Parent = model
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

-- Adds to `steps` every biome of the map under `map`: its ground, its potholes, mud pools and rocks
-- for `seed` and, after the first, its gate. The Model of each biome is there at once; its parts,
-- one per step.
function Strips.plan(map: Instance, seed: number, steps: { () -> () })
	for index, name in WorldLayout.biomes() do
		local model = Instance.new("Model")
		model.Name = name
		model.Parent = map
		table.insert(steps, function()
			buildGround(name, model)
		end)
		for _, zone in SpawnRules.potholes(seed, name) do
			table.insert(steps, function()
				Parts.flatMark("Pothole", zone, POTHOLE).Parent = model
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
	end
end

return Strips
