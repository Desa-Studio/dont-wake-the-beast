--!strict
-- World: builds the grey map and owns who has which plot. The map comes from Rules/WorldLayout:
-- eight plots in a row, each with its pen, delivery zone, treadmill spot and sign; the plaza in
-- front of them; and the strip of Meadow.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Point = WorldLayout.Point

local MAP_NAME = "World"
local FREE_SIGN = "Free plot"
-- How long one frame may spend building the map.
local BUILD_SLICE_SECONDS = 0.003
local GROUND_THICKNESS = 1
local MARK_THICKNESS = 0.2
-- The ground between the plots lies this far below theirs, so the two do not flicker.
local ROW_DROP = 0.05
-- How high above the ground a character is put, so it lands on its feet.
local SPAWN_HEIGHT = 4
local SIGN_SIZE = Vector3.new(6, 4, 0.5)
local GROUND = Color3.fromRGB(163, 166, 175)
local PLOT = Color3.fromRGB(140, 143, 152)
local MARK = Color3.fromRGB(110, 113, 122)
local MEADOW = Color3.fromRGB(150, 160, 150)

local World = {}

World.name = "World"

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- Who has each plot, and the plot of each session. No other module writes them.
local owners: { [number]: Session } = {}
local plotOfSession: { [Session]: number } = {}
-- The text of each plot's sign, once that part of the map exists.
local signs: { [number]: TextLabel } = {}
-- The map is built one step at a time, a few per frame.
local steps: { () -> () } = {}
local nextStep = 1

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

local function writeSign(index: number)
	local label = signs[index]
	if label then
		local owner = owners[index]
		label.Text = if owner then owner.player.Name else FREE_SIGN
	end
end

local function buildSign(index: number, at: Point, parent: Instance)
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
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = board
	board.Parent = parent
	signs[index] = label
	writeSign(index)
end

-- Builds the ground of plot `index` under `map` at once, so nobody is put on a plot that is not
-- there yet, and adds the steps for the rest of the plot: one part per step.
local function planPlot(index: number, map: Instance)
	local plot = WorldLayout.plot(index)
	local model = Instance.new("Model")
	model.Name = `Plot{index}`
	local size = { x = Config.PlotWidth, z = Config.PlotDepth }
	local base = slab("Ground", plot.origin, size, 0, GROUND_THICKNESS)
	base.Color = PLOT
	base.Parent = model
	model.Parent = map
	local function mark(name: string, center: Point, markSize: Point)
		table.insert(steps, function()
			local part = slab(name, center, markSize, MARK_THICKNESS, MARK_THICKNESS)
			part.Color = MARK
			part.Parent = model
		end)
	end
	mark("Pen", plot.pen, plot.penSize)
	mark("Delivery", plot.delivery.center, plot.delivery.size)
	mark("Treadmill", plot.treadmill, plot.treadmillSize)
	table.insert(steps, function()
		buildSign(index, plot.sign, model)
	end)
end

-- Builds the ground a player can be standing on at once, under `map`, and lists the steps that
-- build everything else.
local function plan(map: Instance)
	local rowWidth = Config.PlotCount * (Config.PlotWidth + Config.PlotGap)
	local width = math.max(rowWidth, Config.StripWidth)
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
	for index = 1, Config.PlotCount do
		planPlot(index, map)
	end
	table.insert(steps, function()
		local meadow = WorldLayout.biome("Meadow")
		local meadowCenter = { x = 0, z = -(meadow.start + meadow.length / 2) }
		local size = { x = meadow.width, z = meadow.length }
		local strip = slab("Meadow", meadowCenter, size, 0, GROUND_THICKNESS)
		strip.Color = MEADOW
		strip.Parent = map
	end)
end

-- Runs build steps until the slice of this frame is spent or none is left. A frame always runs
-- one step, however late it already is, so the map gets done.
local function buildSlice()
	if nextStep > #steps then
		return
	end
	local deadline = ctx.deps.clock() + BUILD_SLICE_SECONDS
	repeat
		steps[nextStep]()
		nextStep += 1
	until nextStep > #steps or ctx.deps.clock() >= deadline
	if nextStep > #steps then
		-- Done: let go of the steps and of what they hold.
		table.clear(steps)
		nextStep = 1
	end
end

-- Puts `character` on the spawn of plot `index`.
local function place(index: number, character: Model)
	local spawn = WorldLayout.plot(index).spawn
	character:PivotTo(CFrame.new(spawn.x, SPAWN_HEIGHT, spawn.z))
end

-- Gives `session` the first free plot, if any, until the session closes. A session that has a
-- plot, or that is no longer the open session of its player, is left as it is.
local function assign(session: Session)
	if plotOfSession[session] or ctx.PlayerSession.get(session.player) ~= session then
		return
	end
	for index = 1, Config.PlotCount do
		if owners[index] == nil then
			owners[index] = session
			plotOfSession[session] = index
			writeSign(index)
			session.trove:Add(function()
				owners[index] = nil
				plotOfSession[session] = nil
				writeSign(index)
			end)
			session.trove:Connect(session.player.CharacterAdded, function(character: Model)
				place(index, character)
			end)
			local character = session.player.Character
			if character then
				place(index, character)
			end
			return
		end
	end
end

-- Stores dependencies and creates state. Must not yield.
function World.init(context: ServerContext)
	ctx = context
end

-- Starts building the map, where the server has a root for it, and hands out the plots.
function World.start()
	local root = ctx.deps.worldRoot
	if root then
		local map = Instance.new("Model")
		map.Name = MAP_NAME
		map.Parent = root
		connections:Add(map)
		plan(map)
		-- Once the last step has run, a frame costs this module one comparison.
		connections:Connect(ctx.deps.frame, buildSlice)
	end
	connections:Add(ctx.PlayerSession.observe(assign))
end

-- The plot of `session`, from 1 to PlotCount, or nil when the row was full or the session has
-- closed. A session gets its plot here if it has none yet: a module that hears of a session
-- before this one does can already ask.
function World.plotOf(session: Session): number?
	assign(session)
	return plotOfSession[session]
end

-- Whether `position` is inside the delivery zone of the plot of `session`. The zone of another
-- player's plot does not count. Only the place on the ground matters, not the height.
function World.isInDeliveryZone(session: Session, position: Vector3): boolean
	local index = World.plotOf(session)
	if index == nil then
		return false
	end
	local zone = WorldLayout.plot(index).delivery
	return WorldLayout.inRectangle({ x = position.X, z = position.Z }, zone.center, zone.size)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.WorldService = World

return service
