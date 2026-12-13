--!strict
-- BeastView: draws the beasts the server tags `Beast` in the world, a block model each where the
-- server's stand-in body is, and knows which one the local player can capture. A beast in
-- somebody's arms is Carry's to draw. The world streams in, so a tagged model may come without
-- its body: it is neither drawn nor capturable until the body arrives.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local BeastBlocks = require(script.BeastBlocks)

type ClientContext = ClientContext.ClientContext

local TAG = "Beast"
local BODY_NAME = "Body"
local FOLDER_NAME = "BeastViews"
-- The states in which a beast lies in the world, where it is drawn and can be captured.
local LYING: { [string]: boolean } = { Sleeping = true, Loose = true }
local STATES: { [string]: Beast.State } = {
	Sleeping = "Sleeping",
	Carried = "Carried",
	Loose = "Loose",
	Penned = "Penned",
	Gone = "Gone",
}

-- One tagged model and what this client draws for it.
type Entry = {
	model: Model,
	trove: Packages.Trove,
	drawing: Model?,
	zzz: BillboardGui?,
}

local BeastView = {}

BeastView.name = "BeastView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local entries: { [Model]: Entry } = {}
-- The drawn beasts that run loose and awake: their drawings follow their bodies every frame.
local running: { [Model]: Entry } = {}
local folder: Folder? = nil
-- Seconds since the last look at which beasts snore.
local sinceCheck = 0

local function bodyOf(model: Model): BasePart?
	local body = model:FindFirstChild(BODY_NAME)
	return if body and body:IsA("BasePart") then body else nil
end

local function stateOfModel(model: Model): Beast.State?
	local state = model:GetAttribute("State")
	return if type(state) == "string" then STATES[state] else nil
end

local function speciesOf(model: Model): string?
	local species = model:GetAttribute("Species")
	return if type(species) == "string" then species else nil
end

local function dropDrawing(entry: Entry)
	running[entry.model] = nil
	if entry.drawing then
		entry.drawing:Destroy()
		entry.drawing, entry.zzz = nil, nil
	end
end

-- Draws or drops the blocks of `entry` after what the server shows of it now.
local function refresh(entry: Entry)
	local body = bodyOf(entry.model)
	local state = stateOfModel(entry.model)
	if body then
		-- The grey stand-in is the server's; this client shows its own blocks instead.
		body.LocalTransparencyModifier = 1
	end
	local root = folder
	if not (body and root and state and LYING[state]) then
		dropDrawing(entry)
		return
	end
	if entry.drawing == nil then
		local drawing, zzz = BeastBlocks.build(entry.model.Name, speciesOf(entry.model))
		drawing:PivotTo(body.CFrame)
		drawing.Parent = root
		entry.drawing, entry.zzz = drawing, zzz
	end
	local runs = state == "Loose" and entry.model:GetAttribute("Awake") == true
	running[entry.model] = if runs then entry else nil
end

local function track(instance: Instance)
	if not instance:IsA("Model") or entries[instance] then
		return
	end
	local entry: Entry = { model = instance, trove = Trove.new() }
	entries[instance] = entry
	local function onChange()
		refresh(entry)
	end
	entry.trove:Connect(instance:GetAttributeChangedSignal("State"), onChange)
	entry.trove:Connect(instance:GetAttributeChangedSignal("Awake"), onChange)
	entry.trove:Connect(instance.ChildAdded, onChange)
	entry.trove:Connect(instance.ChildRemoved, onChange)
	refresh(entry)
end

local function untrack(instance: Instance)
	if not instance:IsA("Model") then
		return
	end
	local entry = entries[instance]
	if entry then
		entries[instance] = nil
		dropDrawing(entry)
		entry.trove:Destroy()
	end
end

-- Follows each drawing to its body, which the server moves when it puts a beast down, and shows
-- the Zzz over the sleeping beasts near the camera.
local function look(camera: Vector3?)
	for model, entry in entries do
		local body, drawing, zzz = bodyOf(model), entry.drawing, entry.zzz
		if body and drawing and zzz then
			if drawing:GetPivot() ~= body.CFrame then
				drawing:PivotTo(body.CFrame)
			end
			local near = camera ~= nil
				and (camera - body.Position).Magnitude <= BeastLook.ZzzDistance
			zzz.Enabled = near and stateOfModel(model) == "Sleeping"
		end
	end
end

-- Keeps the drawing of each beast that runs loose on its body, which the server moves.
local function chase()
	for model, entry in running do
		local body, drawing = bodyOf(model), entry.drawing
		if body and drawing then
			drawing:PivotTo(body.CFrame)
		end
	end
end

-- The one loop of the module: the running beasts every frame, the rest a few times per second.
local function step(seconds: number)
	debug.profilebegin("BeastView")
	chase()
	sinceCheck += seconds
	if sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		local cameraPosition = ctx.deps.cameraPosition
		look(if cameraPosition then cameraPosition() else nil)
	end
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function BeastView.init(context: ClientContext)
	ctx = context
end

-- Makes the folder of the drawings, follows the tagged models and starts the view loop.
function BeastView.start()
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

-- Whether the local player may capture `model`, wherever it is: it lies in the world and it is
-- not a loose beast they lost themselves, which the server refuses with lost_it.
local function mayCapture(model: Model): boolean
	local state = stateOfModel(model)
	local me = ctx.deps.userId
	local lostByMe = me ~= nil and model:GetAttribute("LostBy") == me
	return state ~= nil and LYING[state] == true and not (state == "Loose" and lostByMe)
end

-- How far apart two points are on the ground, as the server measures reach.
local function groundDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- The id of the nearest beast the local player can capture: Sleeping, or Loose and not lost by
-- them, with its body streamed in, within Config/Trip.CaptureDistance of the local character on
-- the ground. nil when none is.
function BeastView.nearestCapturable(): string?
	local ownPosition = ctx.deps.ownPosition
	local here = if ownPosition then ownPosition() else nil
	if here == nil then
		return nil
	end
	local nearest: string? = nil
	local best = TripConfig.CaptureDistance
	for model in entries do
		local body, id = bodyOf(model), model:GetAttribute("BeastId")
		local distance = if body then groundDistance(body.Position, here) else math.huge
		if type(id) == "string" and distance <= best and mayCapture(model) then
			nearest, best = id, distance
		end
	end
	return nearest
end

-- The state of the beast with that id as the server last showed it, or nil when unknown.
function BeastView.stateOf(beastId: string): Beast.State?
	for model in entries do
		if model:GetAttribute("BeastId") == beastId then
			return stateOfModel(model)
		end
	end
	return nil
end

-- Every model of a Carried beast with a carrier, and that carrier's UserId.
function BeastView.carried(): { [Model]: number }
	local found: { [Model]: number } = {}
	for model in entries do
		local carrier = model:GetAttribute("Carrier")
		if stateOfModel(model) == "Carried" and type(carrier) == "number" then
			found[model] = carrier
		end
	end
	return found
end

-- The Sleeping beasts with their body streamed in and a species, within `radius` studs of the
-- camera: the ones whose Zzz can show. Empty while there is no camera.
function BeastView.sleepingNear(radius: number): { ClientContext.NearBeast }
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	local found: { ClientContext.NearBeast } = {}
	if camera == nil then
		return found
	end
	for model in entries do
		local body, species = bodyOf(model), model:GetAttribute("Species")
		local id = model:GetAttribute("BeastId")
		local isNear = body ~= nil and (body.Position - camera).Magnitude <= radius
		local isSleeping = isNear and stateOfModel(model) == "Sleeping"
		if body and isSleeping and type(id) == "string" and type(species) == "string" then
			table.insert(
				found,
				{ id = id, species = species, position = body.Position, body = body }
			)
		end
	end
	return found
end

-- A new block drawing of a beast of `species`, named `name` and without a parent: the caller owns
-- it. Carry draws the carried beasts with it.
function BeastView.buildDrawing(name: string, species: string?): Model
	local drawing = BeastBlocks.build(name, species)
	return drawing
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.BeastViewController = BeastView

return controller
