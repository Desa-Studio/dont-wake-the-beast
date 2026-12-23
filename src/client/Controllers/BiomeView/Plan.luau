--!strict
-- Plan: the parts BiomeView makes for a biome, worked out from what the server laid in it and its look,
-- in steps that BiomeView spreads over the frames. Everything is drawn from one generator per biome
-- with a fixed seed: the same world gets the same decoration on every client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BlockKit = require(ReplicatedStorage.Shared.Config.BlockKit)
local DecorRules = require(ReplicatedStorage.Shared.Rules.DecorRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local BlockTypes = require(ReplicatedStorage.Shared.Types.Block)
local Decor = require(ReplicatedStorage.Shared.Types.Decor)
local Clearing = require(script.Parent.Clearing)
local Dressing = require(script.Parent.Dressing)

type Block = BlockTypes.Block
type Zone = WorldLayout.Zone

-- One part to make: its block, where the origin of its whole is and how big that is drawn, the part
-- of the server it covers and the thing planted in the strip it belongs to.
export type Job = {
	block: Block,
	at: CFrame,
	scale: number,
	covers: BasePart?,
	thing: Clearing.Thing?,
}

-- Everything to make for a biome and the things of it that a beast can lie on: each of `steps`, run
-- once and in order, adds to both.
export type Made = { jobs: { Job }, things: { Clearing.Thing }, steps: { () -> () } }

-- What the plan of a biome is worked out from, and the jobs it has so far.
type Draft = {
	name: string,
	look: Decor.BiomeLook,
	rng: Random,
	parts: { [string]: { BasePart } },
	-- The ground of everything a decoration may not stand on.
	taken: { Zone },
	jobs: { Job },
	things: { Clearing.Thing },
}

-- The seed of the first biome; each one after adds one.
local SEED = 69
-- How thick the invisible walls of the map are: what marks them fills them.
local WALL = 2
-- The ground past the walls: how far it goes, and how far the hills of a side go past an end.
local SKIRT = 110
local GROUND_THICKNESS = 1
-- The tops of the discs of a blob of tone: each its own, so they do not flicker where they overlap,
-- and all of them under the mud and the potholes.
local PATCH_TOPS = { 0.03, 0.05, 0.07 }
-- What the server lays that a decoration keeps off.
local HAZARDS = { "Rock", "Mud", "Pothole", "Lane" }

local Plan = {}

local function add(draft: Draft, blocks: { Block }, at: CFrame, scale: number)
	for _, block in blocks do
		table.insert(draft.jobs, { block = block, at = at, scale = scale })
	end
end

-- The parts of `model` by name, in an order that does not depend on how they arrived.
local function partsOf(model: Model): { [string]: { BasePart } }
	local parts: { [string]: { BasePart } } = {}
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			local named = parts[child.Name] or {}
			parts[child.Name] = named
			table.insert(named, child)
		end
	end
	for _, named in parts do
		table.sort(named, function(a: BasePart, b: BasePart): boolean
			local p, q = a.Position, b.Position
			return if p.Z == q.Z then p.X < q.X else p.Z < q.Z
		end)
	end
	return parts
end

-- The skins of the rocks and of the mud, and the torn ground under the potholes.
local function dressHazards(draft: Draft)
	for _, rock in draft.parts.Rock or {} do
		local at = CFrame.new(rock.Position.X, 0, rock.Position.Z)
		add(draft, Dressing.rock(rock, draft.look, draft.rng), at, 1)
		draft.jobs[#draft.jobs].covers = rock
	end
	for _, pool in draft.parts.Mud or {} do
		local at = CFrame.new(pool.Position.X, 0, pool.Position.Z)
		add(draft, Dressing.mud(pool, draft.rng), at, 1)
	end
	local holes: { Zone } = {}
	for _, hole in draft.parts.Pothole or {} do
		table.insert(holes, Dressing.zoneOf(hole))
	end
	if #holes > 0 then
		local strip = DecorRules.field(draft.name)
		local ground, blocks = Dressing.rough(holes, draft.look, strip, draft.rng)
		add(draft, blocks, CFrame.identity, 1)
		table.insert(draft.taken, ground)
	end
end

-- Plants `scatter` in the strip: things a beast may come to lie on.
local function plantField(draft: Draft, scatter: Decor.Scatter)
	for _, spot in DecorRules.spots(draft.rng, scatter, DecorRules.field(draft.name), draft.taken) do
		local room = spot.prefab.Room * spot.scale
		local thing = { x = spot.x, z = spot.z, room = room, parts = {}, beasts = 0 }
		table.insert(draft.things, thing)
		local first = #draft.jobs + 1
		local at = CFrame.new(spot.x, 0, spot.z) * CFrame.Angles(0, math.rad(spot.yaw), 0)
		add(draft, spot.prefab.Blocks, at, spot.scale)
		for index = first, #draft.jobs do
			draft.jobs[index].thing = thing
		end
	end
end

-- The ground from `from` to `to` studs past the walls beside `name`, all along them.
local function beside(name: string, from: number, to: number): { Zone }
	local zones = DecorRules.sides(name, from, to)
	for _, zone in DecorRules.shoulders(name, from, to) do
		table.insert(zones, zone)
	end
	return zones
end

-- The pieces that mark the wall along `line`, end to end and as long as it takes to end with it.
local function layEdge(draft: Draft, line: Zone)
	local edge = draft.look.Edge
	local turn = if line.size.z >= line.size.x then 0 else math.pi / 2
	local points, spacing = DecorRules.along(line, edge.Length)
	for index, point in points do
		local prefab = edge.Prefabs[index % #edge.Prefabs + 1]
		local blocks: { Block } = {}
		for _, block in prefab.Blocks do
			table.insert(blocks, BlockKit.stretched(block, spacing / edge.Length))
		end
		add(draft, blocks, CFrame.new(point.x, 0, point.z) * CFrame.Angles(0, turn, 0), 1)
	end
end

-- The things of `scatter` in `area`, each turned from `facing` degrees.
local function scatterIn(draft: Draft, scatter: Decor.Scatter, area: Zone, facing: number)
	for _, spot in DecorRules.spots(draft.rng, scatter, area, draft.taken) do
		local at = CFrame.new(spot.x, 0, spot.z) * CFrame.Angles(0, math.rad(facing + spot.yaw), 0)
		add(draft, spot.prefab.Blocks, at, spot.scale)
	end
end

-- One blob of `patch` on the ground of the strip, clear of the ones before it.
local function layPatch(draft: Draft, patch: Decor.Patch, clear: { Zone })
	local blob: Decor.Prefab = { Room = patch.Size * 0.8, Blocks = {} }
	local scatter: Decor.Scatter = {
		Prefabs = { blob },
		Count = 1,
		Clump = 1,
		Spread = 0,
		Scale = { 0.7, 1 },
		Turn = 180,
	}
	local spots = DecorRules.spots(draft.rng, scatter, DecorRules.field(draft.name), clear)
	for _, spot in spots do
		local size = patch.Size * spot.scale
		for index, top in PATCH_TOPS do
			local away = CFrame.Angles(0, math.rad(spot.yaw + index * 100), 0)
			local across = size / index
			local out = if index == 1 then 0 else size * 0.45
			local at = CFrame.new(spot.x, 0, spot.z) * away * CFrame.new(0, 0, out)
			local disc = BlockKit.disc("Patch", across, top, patch.Color)
			add(draft, { BlockKit.of(disc, patch.Material) }, at, 1)
			if patch.Floats then
				add(draft, patch.Floats.Blocks, at, draft.rng:NextNumber(0.9, 1.3))
			end
		end
		local side = size * 1.6
		table.insert(clear, { center = { x = spot.x, z = spot.z }, size = { x = side, z = side } })
	end
end

-- The ground past the walls in the colour of the strip, and what marks the walls.
local function layGround(draft: Draft, ground: BasePart)
	local name = draft.name
	local function skirt(zone: Zone?)
		if zone then
			local size = Vector3.new(zone.size.x, GROUND_THICKNESS, zone.size.z)
			local block = BlockKit.block(
				"Skirt",
				size,
				Vector3.new(0, -GROUND_THICKNESS / 2, 0),
				ground.Color
			)
			local at = CFrame.new(zone.center.x, 0, zone.center.z)
			add(draft, { BlockKit.of(block, draft.look.Ground) }, at, 1)
		end
	end
	for _, zone in beside(name, 0, SKIRT) do
		skirt(zone)
	end
	skirt(DecorRules.ending(name, 0, SKIRT, SKIRT))
	for _, line in beside(name, 0, WALL) do
		layEdge(draft, line)
	end
	local ending = DecorRules.ending(name, 0, WALL, WALL)
	if ending then
		layEdge(draft, ending)
	end
end

-- `scatter` with `count` spots.
local function withCount(scatter: Decor.Scatter, count: number): Decor.Scatter
	return {
		Prefabs = scatter.Prefabs,
		Count = count,
		Clump = scatter.Clump,
		Spread = scatter.Spread,
		Scale = scatter.Scale,
		Turn = scatter.Turn,
	}
end

-- Adds to `steps` what stands past the walls, one line of it at a time.
local function planBorder(draft: Draft, steps: { () -> () })
	local function line(scatter: Decor.Scatter, zone: Zone, facing: number)
		table.insert(steps, function()
			scatterIn(draft, scatter, zone, facing)
		end)
	end
	local whole = WorldLayout.biome(draft.name).length
	for _, border in draft.look.Border do
		for _, zone in beside(draft.name, border.From, border.To) do
			-- As many as its Count for a line as long as the strip, and fewer for a shorter one.
			local share = math.max(zone.size.x, zone.size.z) / whole
			local count = math.max(1, math.round(border.Scatter.Count * share))
			local facing = if zone.size.z >= zone.size.x then 0 else 90
			line(withCount(border.Scatter, count), zone, facing)
		end
	end
	for _, border in draft.look.BorderEnd do
		local zone = DecorRules.ending(draft.name, border.From, border.To, SKIRT * 0.7)
		if zone then
			line(border.Scatter, zone, 90)
		end
	end
end

-- Adds to `steps` what is inside the strip: its blobs of tone, one by one, and what grows there.
local function planField(draft: Draft, steps: { () -> () })
	-- What a blob may not lie on: the blobs before it are added as they are laid.
	local clear: { Zone } = {}
	table.insert(steps, function()
		table.move(draft.taken, 1, #draft.taken, 1, clear)
	end)
	for _, patch in draft.look.Patches do
		for _ = 1, patch.Count do
			table.insert(steps, function()
				layPatch(draft, patch, clear)
			end)
		end
	end
	for _, scatter in draft.look.Field do
		table.insert(steps, function()
			plantField(draft, scatter)
		end)
	end
end

-- Returns what to make for the biome `model`, whose ground, rocks, mud, potholes and lanes the
-- server has laid, in the look `look`.
function Plan.of(model: Model, look: Decor.BiomeLook): Made
	local name = model.Name
	local order = table.find(WorldLayout.biomes(), name) or 1
	local draft: Draft = {
		name = name,
		look = look,
		rng = Random.new(SEED + order),
		parts = partsOf(model),
		taken = {},
		jobs = {},
		things = {},
	}
	for _, hazard in HAZARDS do
		for _, part in draft.parts[hazard] or {} do
			table.insert(draft.taken, Dressing.zoneOf(part))
		end
	end
	local steps: { () -> () } = {
		function()
			dressHazards(draft)
		end,
	}
	local grounds = draft.parts.Ground
	if grounds then
		table.insert(steps, function()
			layGround(draft, grounds[1])
		end)
		planBorder(draft, steps)
	end
	planField(draft, steps)
	return { jobs = draft.jobs, things = draft.things, steps = steps }
end

return Plan
