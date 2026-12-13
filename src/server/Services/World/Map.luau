--!strict
-- Map: builds the grey map of World under `deps.worldRoot`, a few parts per frame. The map comes
-- from Rules/WorldLayout: eight plots in a row, each a Model tagged `Plot` with its PlotIndex, its
-- pen, delivery zone, collect plate and sign, and the treadmill that World/TreadmillShow builds;
-- the plaza in front of them, with a spawn of last resort; the strip of Meadow with its potholes
-- (Rules/SpawnRules); and an invisible wall on every edge.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.World)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type Point = WorldLayout.Point
type Trove = Packages.Trove

-- The three lines of a plot's sign: its owner's name, what the owner's pen makes and how many
-- times the owner was reborn.
export type SignLabels = { read name: TextLabel, read rate: TextLabel, read rebirths: TextLabel }

-- What World hears of the map as it gets built: each plot's model as soon as it exists, and the
-- labels of each plot's sign once the sign exists.
export type Handlers = {
	read plot: (index: number, model: Model) -> (),
	read sign: (index: number, labels: SignLabels) -> (),
}

local MAP_NAME = "World"
-- The tag every client follows the plots by, and the attribute with each plot's number.
local PLOT_TAG = "Plot"
local PLOT_INDEX = "PlotIndex"
-- How long one frame may spend building the map.
local BUILD_SLICE_SECONDS = 0.003
local GROUND_THICKNESS = 1
local MARK_THICKNESS = 0.2
-- The ground between the plots lies this far below theirs, so the two do not flicker.
local ROW_DROP = 0.05
local SIGN_SIZE = Vector3.new(6, 4, 0.5)
local SPAWN_SIZE = { x = 6, z = 6 }
local WALL_THICKNESS = 2
local GROUND = Color3.fromRGB(163, 166, 175)
local PLOT = Color3.fromRGB(140, 143, 152)
local MARK = Color3.fromRGB(110, 113, 122)
local MEADOW = Color3.fromRGB(150, 160, 150)
local POTHOLE = Color3.fromRGB(105, 90, 75)
-- The collect plate shines gold, the colour of the coins it collects.
local PLATE = Color3.fromRGB(255, 200, 40)
local RATE_TEXT = Color3.fromRGB(255, 220, 110)
-- The share of the sign's height that the owner's name takes; the rate and the rebirths share the
-- rest.
local NAME_SHARE = 0.5
local RATE_SHARE = 0.25
local REBIRTHS_TEXT = Color3.fromRGB(200, 230, 255)

local Map = {}

-- A flat anchored part of `size` around `center`, with its top at `top`.
local function slab(name: string, center: Point, size: Point, top: number, thickness: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = Vector3.new(size.x, thickness, size.z)
	part.Position = Vector3.new(center.x, top - thickness / 2, center.z)
	return part
end

-- A line of the sign, `share` of its height from `top` down.
local function signLine(
	name: string,
	top: number,
	share: number,
	color: Color3,
	gui: SurfaceGui
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = UDim2.fromScale(0, top)
	label.Size = UDim2.fromScale(1, share)
	label.BackgroundTransparency = 1
	label.TextColor3 = color
	label.TextScaled = true
	label.Text = ""
	label.Parent = gui
	return label
end

local function buildSign(at: Point, parent: Instance): SignLabels
	local board = Instance.new("Part")
	board.Name = "Sign"
	board.Anchored = true
	board.Size = SIGN_SIZE
	-- The board stands on the ground.
	board.Position = Vector3.new(at.x, SIGN_SIZE.Y / 2, at.z)
	board.Color = MARK
	local gui = Instance.new("SurfaceGui")
	-- The row faces the plaza, towards the smaller z.
	gui.Face = Enum.NormalId.Front
	-- The name goes first: it is the first label anyone looks for on the sign.
	local name = signLine("Name", 0, NAME_SHARE, Color3.fromRGB(255, 255, 255), gui)
	local rate = signLine("Rate", NAME_SHARE, RATE_SHARE, RATE_TEXT, gui)
	local rebirthsTop = NAME_SHARE + RATE_SHARE
	local rebirths = signLine("Rebirths", rebirthsTop, 1 - rebirthsTop, REBIRTHS_TEXT, gui)
	gui.Parent = board
	board.Parent = parent
	return { name = name, rate = rate, rebirths = rebirths }
end

-- A flat mark on the ground that nothing bumps into, hits or touches.
local function flatMark(name: string, zone: WorldLayout.Zone, color: Color3): Part
	local part = slab(name, zone.center, zone.size, MARK_THICKNESS, MARK_THICKNESS)
	part.Color = color
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	return part
end

-- An invisible wall from the bottom of the ground up to EdgeHeight, around `center`.
local function wall(center: Point, size: Point): Part
	local part = slab("Wall", center, size, Config.EdgeHeight - GROUND_THICKNESS, Config.EdgeHeight)
	part.Transparency = 1
	part.CanQuery = false
	part.CanTouch = false
	return part
end

-- Adds to `steps` the four walls just outside the edges of WorldLayout.bounds.
local function planWalls(map: Instance, steps: { () -> () })
	local bounds = WorldLayout.bounds()
	local x, z = bounds.size.x / 2 + WALL_THICKNESS / 2, bounds.size.z / 2 + WALL_THICKNESS / 2
	local across = { x = bounds.size.x + 2 * WALL_THICKNESS, z = WALL_THICKNESS }
	local along = { x = WALL_THICKNESS, z = bounds.size.z }
	local sides = {
		{ { x = 0, z = -z }, across },
		{ { x = 0, z = z }, across },
		{ { x = -x, z = 0 }, along },
		{ { x = x, z = 0 }, along },
	}
	for _, side in sides do
		local center = { x = bounds.center.x + side[1].x, z = bounds.center.z + side[1].z }
		table.insert(steps, function()
			wall(center, side[2]).Parent = map
		end)
	end
end

-- Adds to `steps` the potholes of Meadow for `seed`, under a folder of `map`.
local function planPotholes(map: Instance, steps: { () -> () }, seed: number)
	local folder = Instance.new("Folder")
	folder.Name = "Potholes"
	folder.Parent = map
	for _, zone in SpawnRules.potholes(seed, "Meadow") do
		table.insert(steps, function()
			flatMark("Pothole", zone, POTHOLE).Parent = folder
		end)
	end
end

-- A neutral spawn in the middle of the plaza, for a character World could not place.
local function buildSpawn(map: Instance)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.Anchored = true
	spawn.Neutral = true
	-- No force field: the plaza is safe.
	spawn.Duration = 0
	spawn.Size = Vector3.new(SPAWN_SIZE.x, MARK_THICKNESS, SPAWN_SIZE.z)
	spawn.Position = Vector3.new(0, MARK_THICKNESS / 2, -Config.PlazaDepth / 2)
	spawn.Color = MARK
	spawn.Parent = map
end

-- Builds the ground of plot `index` under `map` at once, so nobody is put on a plot that is not
-- there yet, and adds to `steps` the rest of the plot: one part per step.
local function planPlot(index: number, map: Instance, steps: { () -> () }, handlers: Handlers)
	local plot = WorldLayout.plot(index)
	local model = Instance.new("Model")
	model.Name = `Plot{index}`
	model:SetAttribute(PLOT_INDEX, index)
	CollectionService:AddTag(model, PLOT_TAG)
	local size = { x = Config.PlotWidth, z = Config.PlotDepth }
	local base = slab("Ground", plot.origin, size, 0, GROUND_THICKNESS)
	base.Color = PLOT
	base.Parent = model
	model.Parent = map
	handlers.plot(index, model)
	local function mark(name: string, center: Point, markSize: Point)
		table.insert(steps, function()
			local part = slab(name, center, markSize, MARK_THICKNESS, MARK_THICKNESS)
			part.Color = MARK
			part.Parent = model
		end)
	end
	mark("Pen", plot.pen, plot.penSize)
	mark("Delivery", plot.delivery.center, plot.delivery.size)
	table.insert(steps, function()
		local plate = flatMark("Plate", plot.plate, PLATE)
		plate.Material = Enum.Material.Neon
		plate.Parent = model
	end)
	table.insert(steps, function()
		handlers.sign(index, buildSign(plot.sign, model))
	end)
end

-- Builds the ground a player can be standing on at once, under `map`, and returns the steps that
-- build everything else.
local function plan(map: Instance, seed: number, handlers: Handlers): { () -> () }
	local steps: { () -> () } = {}
	local width = WorldLayout.biome("Meadow").width
	local center = { x = 0, z = -Config.PlazaDepth / 2 }
	local plaza = slab("Plaza", center, { x = width, z = Config.PlazaDepth }, 0, GROUND_THICKNESS)
	plaza.Color = GROUND
	plaza.Parent = map
	-- The ground of the whole row, just under the plots: the gaps between them are not pits.
	local rowCenter = { x = 0, z = Config.PlotDepth / 2 }
	local rowSize = { x = width, z = Config.PlotDepth }
	local row = slab("Row", rowCenter, rowSize, -ROW_DROP, GROUND_THICKNESS)
	row.Color = GROUND
	row.Parent = map
	buildSpawn(map)
	for index = 1, Config.PlotCount do
		planPlot(index, map, steps, handlers)
	end
	table.insert(steps, function()
		local meadow = WorldLayout.biome("Meadow")
		local meadowCenter = { x = 0, z = -(meadow.start + meadow.length / 2) }
		local size = { x = meadow.width, z = meadow.length }
		local strip = slab("Meadow", meadowCenter, size, 0, GROUND_THICKNESS)
		strip.Color = MEADOW
		strip.Parent = map
	end)
	planPotholes(map, steps, seed)
	planWalls(map, steps)
	return steps
end

-- Starts building the map under `deps.worldRoot`: the ground at once, the rest a slice of each
-- frame. A frame always runs one step, however late it already is, so the map gets done; once
-- the last one has run, the frame connection goes. `trove` owns the map and the connection.
-- `handlers` hear of each plot and of each sign.
function Map.build(deps: Context.ServerDeps, trove: Trove, handlers: Handlers)
	local root = deps.worldRoot
	if not root then
		return
	end
	local map = Instance.new("Model")
	map.Name = MAP_NAME
	map.Parent = root
	trove:Add(map)
	local steps = plan(map, SpawnRules.seedOf(deps), handlers)
	local nextStep = 1
	local connection
	connection = trove:Connect(deps.frame, function()
		local deadline = deps.clock() + BUILD_SLICE_SECONDS
		repeat
			steps[nextStep]()
			nextStep += 1
		until nextStep > #steps or deps.clock() >= deadline
		if nextStep > #steps then
			-- Done: let go of the steps, of what they hold and of the frame.
			table.clear(steps)
			if connection then
				trove:Remove(connection)
			end
		end
	end)
end

return Map
