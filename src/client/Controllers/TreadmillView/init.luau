--!strict
-- TreadmillView: draws the treadmill of each plot the server tags `Plot`, while it is within
-- Config/World.PenViewDistance of the camera, as the beast of its level (Config/TreadmillModels) or, while
-- that has no model or it has not come, as blocks. The server's body, which holds the runner, is hidden
-- under it. The belt runs while somebody trains (`TrainingUserId`), and what moves on the beast moves
-- while the camera is near. The runner is moved by Controllers/Poses. Everything comes in by streaming:
-- what is not there yet is looked for again a few times per second.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Looks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Belt = require(script.Belt)
local Drawing = require(script.Drawing)
local Templates = require(script.Templates)

type ClientContext = ClientContext.ClientContext

-- One tagged plot and what this client draws for it while its treadmill is in reach.
type Plot = {
	model: Model,
	index: number,
	-- The server's body: its frame, found again when it streams in anew, and what of it is hidden.
	frame: BasePart?,
	hidden: { BasePart },
	drawing: Drawing.Drawing?,
	-- Whether the camera is near enough for its parts to move.
	near: boolean,
	-- How long its parts have moved, in seconds, and how far its belt has run, in studs.
	time: number,
	phase: number,
	runner: number?,
	-- The treadmill whose runner is followed, and what follows it.
	treadmill: Instance?,
	watch: Packages.Trove,
}

local SCOPE = "TreadmillView"
local TAG = "Plot"
local FOLDER_NAME = "TreadmillViews"

local TreadmillView = {}

TreadmillView.name = "TreadmillView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local plots: { [Model]: Plot } = {}
local folder: Folder? = nil
local sinceCheck = 0
-- Used again every frame.
local moves: Drawing.Moves = { parts = {}, frames = {} }

-- The frame of the server's treadmill of `plot`.
local function frameOf(plot: Plot): BasePart?
	local frame = plot.frame
	if frame and frame:IsDescendantOf(plot.model) then
		return frame
	end
	local treadmill = plot.model:FindFirstChild("Treadmill")
	local found = if treadmill then treadmill:FindFirstChild("Frame") else nil
	plot.frame = if found and found:IsA("BasePart") then found else nil
	return plot.frame
end

-- Shows again what was hidden of the server's body.
local function uncover(plot: Plot)
	for _, part in plot.hidden do
		part.LocalTransparencyModifier = 0
	end
	table.clear(plot.hidden)
end

-- Hides the parts of `treadmill`, the server's body, under the drawing: also one that came later.
local function cover(plot: Plot, treadmill: Instance)
	table.clear(plot.hidden)
	for _, part in treadmill:GetChildren() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = 1
			table.insert(plot.hidden, part)
		end
	end
end

local function drop(plot: Plot)
	uncover(plot)
	if plot.drawing then
		plot.drawing.instance:Destroy()
		plot.drawing = nil
	end
end

-- Draws the treadmill of `plot` in the level it has now, unless it already is.
local function draw(plot: Plot, treadmill: Instance, frame: BasePart, root: Folder)
	local value = treadmill:GetAttribute("Level")
	local level = if type(value) == "number" then value else 0
	local before = plot.drawing
	if before and Drawing.isCurrent(before, level) then
		return
	end
	local origin = frame.CFrame * CFrame.new(0, -frame.Size.Y / 2, 0)
	local drawing = Drawing.build(`Plot{plot.index}`, level, origin)
	Belt.show(drawing.belt, plot.phase)
	drawing.instance.Parent = root
	if before then
		before.instance:Destroy()
	end
	plot.drawing = drawing
end

-- Reads who runs on `treadmill`, that of `plot`.
local function readRunner(plot: Plot, treadmill: Instance)
	local value = treadmill:GetAttribute("TrainingUserId")
	plot.runner = if type(value) == "number" then value else nil
end

-- Follows who runs on `treadmill`, that of `plot`, from now on: the belt starts with the runner and does
-- not wait for the next look.
local function watch(plot: Plot, treadmill: Instance)
	if plot.treadmill ~= treadmill then
		plot.watch:Clean()
		plot.treadmill = treadmill
		plot.watch:Connect(treadmill:GetAttributeChangedSignal("TrainingUserId"), function()
			readRunner(plot, treadmill)
		end)
	end
	readRunner(plot, treadmill)
end

-- Looks at `plot` from the camera: draws its treadmill in reach and drops it out of it. One already
-- drawn stays drawn until PenViewMargin past the reach.
local function look(plot: Plot, camera: Vector3?, root: Folder)
	local frame = frameOf(plot)
	local treadmill = if frame then frame.Parent else nil
	local offset = if frame and camera then frame.Position - camera else nil
	local studs = if offset then Vector3.new(offset.X, 0, offset.Z).Magnitude else math.huge
	local margin = if plot.drawing then WorldConfig.PenViewMargin else 0
	if frame and treadmill and studs < WorldConfig.PenViewDistance + margin then
		plot.near = studs < Looks.MotionStuds
		draw(plot, treadmill, frame, root)
		cover(plot, treadmill)
		watch(plot, treadmill)
	elseif plot.drawing then
		plot.runner = nil
		drop(plot)
	end
end

-- Runs the belt of `plot`, if somebody trains on it, and moves the beast on.
local function advance(plot: Plot, seconds: number)
	local drawing = plot.drawing
	if drawing == nil then
		return
	end
	if plot.runner then
		plot.phase += Looks.BeltSpeed * seconds
		Belt.show(drawing.belt, plot.phase)
	end
	if plot.near then
		plot.time += seconds * if plot.runner then Looks.RunningPace else 1
		Drawing.pose(drawing, plot.time, moves)
	end
end

-- The one loop of the module: what is in reach a few times per second, what moves every frame.
local function step(seconds: number)
	debug.profilebegin(SCOPE)
	sinceCheck += seconds
	local root = folder
	if root and sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		local cameraPosition = ctx.deps.cameraPosition
		local camera = if cameraPosition then cameraPosition() else nil
		for _, plot in plots do
			look(plot, camera, root)
		end
	end
	for _, plot in plots do
		advance(plot, seconds)
	end
	if #moves.parts > 0 then
		Workspace:BulkMoveTo(moves.parts, moves.frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moves.parts)
		table.clear(moves.frames)
	end
	debug.profileend()
end

local function track(instance: Instance)
	local index = instance:GetAttribute("PlotIndex")
	if not instance:IsA("Model") or plots[instance] or type(index) ~= "number" then
		return
	end
	plots[instance] = {
		model = instance,
		index = index,
		frame = nil,
		hidden = {},
		drawing = nil,
		near = false,
		time = 0,
		phase = 0,
		runner = nil,
		treadmill = nil,
		watch = connections:Extend(),
	}
end

local function untrack(instance: Instance)
	local plot = if instance:IsA("Model") then plots[instance] else nil
	if plot then
		plots[plot.model] = nil
		connections:Remove(plot.watch)
		drop(plot)
	end
end

-- Stores dependencies and creates state. Must not yield.
function TreadmillView.init(context: ClientContext)
	ctx = context
	Templates.configure({
		models = context.deps.treadmillModels,
		createMeshPart = context.deps.createMeshPart,
		warn = function(message: string)
			Log.warn(SCOPE, message)
		end,
	})
end

-- Makes the folder of the drawings, follows the tagged plots and starts the loop.
function TreadmillView.start()
	local worldRoot = ctx.deps.worldRoot
	if worldRoot then
		local views: Folder = connections:Add(Instance.new("Folder"))
		views.Name = FOLDER_NAME
		views.Parent = worldRoot
		folder = views
	end
	connections:Connect(CollectionService:GetInstanceAddedSignal(TAG), track)
	connections:Connect(CollectionService:GetInstanceRemovedSignal(TAG), untrack)
	for _, instance in CollectionService:GetTagged(TAG) do
		track(instance)
	end
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.TreadmillViewController = TreadmillView

return controller
