--!strict
-- Map: builds the map of World under `deps.worldRoot`, a few parts per frame. The map comes
-- from Rules/WorldLayout: eight plots in a row, each a Model tagged `Plot` with its PlotIndex, its
-- pen, delivery zone, collect plate and sign, and the treadmill that World/TreadmillShow builds;
-- the plaza in front of them, with a spawn of last resort; the strips of the biomes with their
-- potholes and gates (World/Strips); what is solid of the pieces that each client draws on all of it
-- (World/Solids); and an invisible wall on every edge.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Config = require(ReplicatedStorage.Shared.Config.World)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Parts = require(script.Parent.Parts)
local Solids = require(script.Parent.Solids)
local Strips = require(script.Parent.Strips)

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
local GROUND_THICKNESS = Parts.GROUND_THICKNESS
local MARK_THICKNESS = Parts.MARK_THICKNESS
-- The sign is the writing on the board that hangs between the tusks of the pen (the piece PenTint),
-- over the heads: a sheet just in front of the board, `SIGN_BOTTOM` from the ground.
local SIGN_SIZE = Vector3.new(15.6, 2.9, 0.1)
local SIGN_BOTTOM = 11.05
local SIGN_PROUD = 1.1
local SIGN_PIXELS = 40
local SIGN_FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local SPAWN_SIZE = { x = 6, z = 6 }
local WALL_THICKNESS = 2
local GROUND = Color3.fromRGB(214, 200, 176)
-- As the floor of the pen that covers it.
local PLOT = Color3.fromRGB(217, 196, 154)
local MARK = Color3.fromRGB(110, 113, 122)
-- The collect plate is gold, the colour of the coins it collects, and of studs as the floor: of neon it
-- dazzled more than the beasts beside it. It shines when it pays (PenView/PlateFlash).
local PLATE = Color3.fromRGB(255, 200, 40)
local RATE_TEXT = Color3.fromRGB(255, 220, 110)
-- The share of the sign's height that the owner's name takes; the rate and the rebirths go under it,
-- side by side.
local NAME_SHARE = 0.56
local TEXT_EDGE = Color3.fromRGB(40, 30, 40)
local REBIRTHS_TEXT = Color3.fromRGB(200, 230, 255)

local Map = {}

local slab = Parts.slab
local flatMark = Parts.flatMark

-- A line of the sign in `color`, from `at` and as big as `size`, as shares of it.
local function signLine(
	name: string,
	at: UDim2,
	size: UDim2,
	color: Color3,
	gui: SurfaceGui
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = at
	label.Size = size
	label.BackgroundTransparency = 1
	label.FontFace = SIGN_FONT
	label.TextColor3 = color
	label.TextScaled = true
	label.Text = ""
	-- The boards are of eight colours: the edge keeps the text readable on all of them.
	local edge = Instance.new("UIStroke")
	edge.Color = TEXT_EDGE
	edge.Thickness = 3
	edge.Parent = label
	label.Parent = gui
	return label
end

local function buildSign(at: Point, parent: Instance): SignLabels
	local board = Instance.new("Part")
	board.Name = "Sign"
	board.Anchored = true
	board.CanCollide = false
	board.Size = SIGN_SIZE
	board.CanQuery = false
	board.CanTouch = false
	board.CastShadow = false
	board.Transparency = 1
	board.Position = Vector3.new(at.x, SIGN_BOTTOM + SIGN_SIZE.Y / 2, at.z - SIGN_PROUD)
	local gui = Instance.new("SurfaceGui")
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = SIGN_PIXELS
	-- The row faces the plaza, towards the smaller z.
	gui.Face = Enum.NormalId.Front
	-- The name goes first: it is the first label anyone looks for on the sign.
	local line, half = UDim2.fromScale(1, NAME_SHARE), UDim2.fromScale(0.5, 1 - NAME_SHARE)
	local name = signLine("Name", UDim2.new(), line, Color3.fromRGB(255, 255, 255), gui)
	local rate = signLine("Rate", UDim2.fromScale(0, NAME_SHARE), half, RATE_TEXT, gui)
	local rebirths =
		signLine("Rebirths", UDim2.fromScale(0.5, NAME_SHARE), half, REBIRTHS_TEXT, gui)
	gui.Parent = board
	board.Parent = parent
	return { name = name, rate = rate, rebirths = rebirths }
end

-- An invisible wall from the bottom of the ground up to EdgeHeight, around `center`.
local function wall(center: Point, size: Point): Part
	local part = slab("Wall", center, size, Config.EdgeHeight - GROUND_THICKNESS, Config.EdgeHeight)
	part.Transparency = 1
	part.CanQuery = false
	part.CanTouch = false
	return part
end

-- Adds to `steps` the walls that close the map (WorldLayout.walls).
local function planWalls(map: Instance, steps: { () -> () })
	for _, zone in WorldLayout.walls(WALL_THICKNESS) do
		table.insert(steps, function()
			wall(zone.center, zone.size).Parent = map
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
	-- The paw of the plaza is there to be seen instead.
	spawn.Transparency = 1
	-- A solid pad is a ledge that holds a cart; who spawns stands on the plaza under it.
	spawn.CanCollide = false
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
	local function mark(name: string, zone: WorldLayout.Zone)
		table.insert(steps, function()
			-- Only a place: the straw and the mat of the pen that each client draws show it.
			local place = flatMark(name, zone, MARK)
			place.Transparency = 1
			place.Parent = model
		end)
	end
	mark("Pen", { center = plot.pen, size = plot.penSize })
	mark("Delivery", plot.delivery)
	table.insert(steps, function()
		local plate = flatMark("Plate", plot.plate, PLATE)
		Parts.stud(plate)
		plate.Parent = model
	end)
	table.insert(steps, function()
		handlers.sign(index, buildSign(plot.sign, model))
	end)
end

-- Builds under `map` the ground of the row that no plot covers, in the colour of biome `first`:
-- between two plots and out to the `width` of the base. It is level with the plots and does not go
-- under them: one ground lower than the other is an edge that holds a cart, and two at the same
-- height flicker.
local function buildRow(map: Instance, first: string, width: number)
	local left = -width / 2
	for index = 1, Config.PlotCount + 1 do
		local plotLeft = if index <= Config.PlotCount
			then WorldLayout.plot(index).origin.x - Config.PlotWidth / 2
			else width / 2
		local center = { x = (left + plotLeft) / 2, z = Config.PlotDepth / 2 }
		local size = { x = plotLeft - left, z = Config.PlotDepth }
		local gap = slab("Row", center, size, 0, GROUND_THICKNESS)
		gap.Color = Biomes[first].Color
		Parts.stud(gap)
		gap.Parent = map
		left = plotLeft + Config.PlotWidth
	end
end

-- Builds the ground a player can be standing on at once, under `map`, and returns the steps that
-- build everything else.
local function plan(map: Instance, seed: number, handlers: Handlers): { () -> () }
	local steps: { () -> () } = {}
	local first = WorldLayout.biomes()[1]
	local width = WorldLayout.base().size.x
	local center = { x = 0, z = -Config.PlazaDepth / 2 }
	local plaza = slab("Plaza", center, { x = width, z = Config.PlazaDepth }, 0, GROUND_THICKNESS)
	plaza.Color = GROUND
	Parts.stud(plaza)
	plaza.Parent = map
	buildRow(map, first, width)
	buildSpawn(map)
	for index = 1, Config.PlotCount do
		planPlot(index, map, steps, handlers)
	end
	Strips.plan(map, seed, steps)
	Solids.plan(map, steps)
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
		debug.profilebegin("Map")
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
		debug.profileend()
	end)
end

return Map
