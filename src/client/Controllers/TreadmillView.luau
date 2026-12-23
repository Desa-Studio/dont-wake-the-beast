--!strict
-- TreadmillView: on each plot the server tags `Plot` whose treadmill is within
-- Config/World.PenViewDistance of the camera, draws marks on the belt and runs them while somebody
-- trains on it (`TrainingUserId`), and makes that runner run in place with the run animation of
-- their own Animate, on every client (conflict C12 of plan-s4.md). A runner without Animate or
-- without Animator gets only the belt. Everything comes in by streaming: what is not there yet is
-- looked for again a few times per second, and who trains is followed as it changes.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Looks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

-- The run animation playing on a runner's character.
type Run = { userId: number, character: Instance, track: AnimationTrack }

-- One tagged plot and what this client draws for it while its treadmill is in reach.
type Plot = {
	model: Model,
	index: number,
	belt: BasePart?,
	-- The folder of the marks, while they are drawn.
	view: Folder?,
	marks: { BasePart },
	-- How far the marks have run along the belt, from 0 up to the belt's length.
	phase: number,
	runner: number?,
	run: Run?,
	-- The treadmill whose runner is followed, and how.
	treadmill: Instance?,
	watch: RBXScriptConnection?,
}

local TAG = "Plot"
local FOLDER_NAME = "TreadmillViews"
-- The marks of a belt: how many, and the size of each across and along it.
local MARK_COUNT = 6
local MARK_THICKNESS = 0.05
local MARK_DEPTH = 0.3
local MARK_COLOR = Color3.fromRGB(80, 80, 90)

local TreadmillView = {}

TreadmillView.name = "TreadmillView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local plots: { [Model]: Plot } = {}
local folder: Folder? = nil
local sinceCheck = 0

-- The belt of the treadmill of `plot`, found again when the server built new pieces.
local function beltOf(plot: Plot): BasePart?
	local belt = plot.belt
	if belt and belt.Parent then
		return belt
	end
	local treadmill = plot.model:FindFirstChild("Treadmill")
	local found = if treadmill then treadmill:FindFirstChild("Belt") else nil
	plot.belt = if found and found:IsA("BasePart") then found else nil
	return plot.belt
end

-- Puts the marks of `plot` on `belt`, `phase` studs along it, each one coming round to the front
-- once it runs off the back.
local function placeMarks(plot: Plot, belt: BasePart)
	local length = belt.Size.Z
	local gap = length / MARK_COUNT
	local lift = belt.Size.Y / 2 + MARK_THICKNESS / 2
	local base = belt.CFrame
	for at, mark in plot.marks do
		local along = (gap * (at - 0.5) + plot.phase) % length - length / 2
		mark.CFrame = base * CFrame.new(0, lift, along)
	end
end

local function draw(plot: Plot, belt: BasePart, root: Folder)
	local view = Instance.new("Folder")
	view.Name = `Plot{plot.index}`
	for at = 1, MARK_COUNT do
		local mark = Instance.new("Part")
		mark.Name = `Mark{at}`
		mark.Anchored = true
		mark.CanCollide = false
		mark.CanQuery = false
		mark.CanTouch = false
		mark.Material = Enum.Material.SmoothPlastic
		mark.Color = MARK_COLOR
		mark.Size = Vector3.new(belt.Size.X, MARK_THICKNESS, MARK_DEPTH)
		mark.Parent = view
		table.insert(plot.marks, mark)
	end
	placeMarks(plot, belt)
	view.Parent = root
	plot.view = view
end

local function unwatch(plot: Plot)
	if plot.watch then
		plot.watch:Disconnect()
	end
	plot.treadmill, plot.watch = nil, nil
end

local function stopRun(plot: Plot)
	local run = plot.run
	if run then
		run.track:Stop()
		run.track:Destroy()
		plot.run = nil
	end
end

local function drop(plot: Plot)
	stopRun(plot)
	table.clear(plot.marks)
	if plot.view then
		plot.view:Destroy()
		plot.view = nil
	end
end

-- The run animation of the character of `userId`, from its own Animate, playing in a loop above
-- its walk and idle. Nil while it has no character, no Animate or no Animator.
local function startRun(userId: number): Run?
	local rootOf = ctx.deps.rootOf
	local root = if rootOf then rootOf(userId) else nil
	local character = if root then root.Parent else nil
	if character == nil then
		return nil
	end
	local animate = character:FindFirstChild("Animate")
	local run = if animate then animate:FindFirstChild("run") else nil
	local animation = if run then run:FindFirstChild("RunAnim") else nil
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = if humanoid then humanoid:FindFirstChildOfClass("Animator") else nil
	if animator == nil or animation == nil or not animation:IsA("Animation") then
		return nil
	end
	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = true
	track:Play()
	return { userId = userId, character = character, track = track }
end

-- Plays the run of the runner of `plot`, and stops one that is not theirs any more: they stepped
-- off, somebody else trains, or their character is a new one.
local function followRunner(plot: Plot, treadmill: Instance)
	local value = treadmill:GetAttribute("TrainingUserId")
	plot.runner = if type(value) == "number" then value else nil
	local run, runner = plot.run, plot.runner
	if run and (run.userId ~= runner or run.character.Parent == nil) then
		stopRun(plot)
	end
	if runner and plot.run == nil then
		plot.run = startRun(runner)
	end
end

-- Follows who runs on `treadmill`, that of `plot`, from now on: the belt starts with the runner and does
-- not wait for the next look.
local function watch(plot: Plot, treadmill: Instance)
	if plot.treadmill ~= treadmill then
		unwatch(plot)
		plot.treadmill = treadmill
		plot.watch = treadmill:GetAttributeChangedSignal("TrainingUserId"):Connect(function()
			if plot.view then
				followRunner(plot, treadmill)
			end
		end)
	end
end

-- Whether the treadmill of `plot`, whose belt is `belt`, is drawn now. One already drawn stays
-- drawn until PenViewMargin past the reach.
local function inReach(plot: Plot, belt: BasePart, camera: Vector3?): boolean
	local reach = WorldConfig.PenViewDistance + if plot.view then WorldConfig.PenViewMargin else 0
	local offset = if camera then belt.Position - camera else nil
	return offset ~= nil and Vector3.new(offset.X, 0, offset.Z).Magnitude < reach
end

-- Draws the treadmills in reach, drops the rest and follows who runs on each one.
local function check(root: Folder)
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	for _, plot in plots do
		local belt = beltOf(plot)
		local treadmill = if belt then belt.Parent else nil
		if belt and treadmill and inReach(plot, belt, camera) then
			if plot.view == nil then
				draw(plot, belt, root)
			end
			watch(plot, treadmill)
			followRunner(plot, treadmill)
		elseif plot.view then
			plot.runner = nil
			drop(plot)
		end
	end
end

-- The one loop of the module: what is in reach a few times per second, the belts with a runner
-- every frame.
local function step(seconds: number)
	debug.profilebegin("TreadmillView")
	sinceCheck += seconds
	local root = folder
	if root and sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		check(root)
	end
	for _, plot in plots do
		local belt = plot.belt
		if plot.runner and plot.view and belt and belt.Parent then
			plot.phase = (plot.phase + Looks.BeltSpeed * seconds) % belt.Size.Z
			placeMarks(plot, belt)
		end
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
		belt = nil,
		view = nil,
		marks = {},
		phase = 0,
		runner = nil,
		run = nil,
		treadmill = nil,
		watch = nil,
	}
end

local function untrack(instance: Instance)
	local plot = if instance:IsA("Model") then plots[instance] else nil
	if plot then
		plots[plot.model] = nil
		unwatch(plot)
		drop(plot)
	end
end

-- Stores dependencies and creates state. Must not yield.
function TreadmillView.init(context: ClientContext)
	ctx = context
end

-- Makes the folder of the marks, follows the tagged plots and starts the loop.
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
