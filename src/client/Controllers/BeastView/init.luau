--!strict
-- BeastView: draws the beasts the server tags `Beast` in the world, a block model each where the
-- server's stand-in body is, and knows which one the local player can capture. A beast in
-- somebody's arms is Carry's to draw. The world streams in, so a tagged model may come without
-- its body: it is neither drawn nor capturable until the body arrives. Its submodules read the
-- models (Queries) and move the drawings that change every frame (Chase).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local BeastBlocks = require(script.BeastBlocks)
local Chase = require(script.Chase)
local Queries = require(script.Queries)

type ClientContext = ClientContext.ClientContext

local TAG = "Beast"
local FOLDER_NAME = "BeastViews"
-- The attributes whose change can redraw a beast.
local WATCHED = { "State", "Awake" }
table.freeze(WATCHED)

-- One tagged model and what this client draws for it.
type Entry = {
	model: Model,
	trove: Packages.Trove,
	drawing: Model?,
	zzz: BillboardGui?,
	-- Whether it was last seen in somebody's arms, so that getting loose awake is an escape.
	wasCarried: boolean,
}

local escaped: Packages.Signal<Model> = Signal.new()

local BeastView = {}

BeastView.name = "BeastView"

-- Fires with the model of a carried beast that got away awake, once its drawing is in the world.
BeastView.Escaped = escaped

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local entries: { [Model]: Entry } = {}
local folder: Folder? = nil
-- Seconds since the last look at which beasts snore.
local sinceCheck = 0

local function dropDrawing(entry: Entry)
	Chase.forget(entry.model)
	if entry.drawing then
		entry.drawing:Destroy()
		entry.drawing, entry.zzz = nil, nil
	end
end

-- Tells the peers when `entry` got away from somebody's arms awake. A beast lets go of its
-- carrier and wakes in two changes of the server, which may arrive one after the other.
local function watchEscape(entry: Entry, state: Beast.State?)
	local awake = entry.model:GetAttribute("Awake")
	if state == "Carried" then
		entry.wasCarried = true
	elseif state ~= "Loose" or awake == false then
		entry.wasCarried = false
	elseif awake == true and entry.wasCarried then
		entry.wasCarried = false
		escaped:Fire(entry.model)
	end
end

-- The text attribute `name` of `model`, or nil when it has none.
local function textAttribute(model: Model, name: string): string?
	local value = model:GetAttribute(name)
	return if type(value) == "string" then value else nil
end

-- Draws or drops the blocks of `entry` after what the server shows of it now.
local function refresh(entry: Entry)
	local model = entry.model
	local body, state = Queries.bodyOf(model), Queries.stateOf(model)
	if body then
		-- The grey stand-in is the server's; this client shows its own blocks instead.
		body.LocalTransparencyModifier = 1
	end
	local root = folder
	if body and root and Queries.lies(state) then
		if entry.drawing == nil then
			local drawing, zzz = BeastBlocks.build(
				model.Name,
				Queries.speciesOf(model),
				textAttribute(model, "Mutation")
			)
			drawing:PivotTo(body.CFrame)
			drawing.Parent = root
			entry.drawing, entry.zzz = drawing, zzz
		end
		Chase.run(model, state == "Loose" and model:GetAttribute("Awake") == true)
	else
		dropDrawing(entry)
	end
	watchEscape(entry, state)
end

local function track(instance: Instance)
	if not instance:IsA("Model") or entries[instance] then
		return
	end
	local entry: Entry = { model = instance, trove = Trove.new(), wasCarried = false }
	entries[instance] = entry
	local function onChange()
		refresh(entry)
	end
	for _, name in WATCHED do
		entry.trove:Connect(instance:GetAttributeChangedSignal(name), onChange)
	end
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

-- Follows each drawing that Chase does not move to its body, which the server moves when it
-- puts a beast down, and shows the Zzz over the sleeping beasts near the camera.
local function look(camera: Vector3?)
	for model, entry in entries do
		local body, drawing, zzz = Queries.bodyOf(model), entry.drawing, entry.zzz
		if body and drawing and zzz then
			if not Chase.owns(model) and drawing:GetPivot() ~= body.CFrame then
				drawing:PivotTo(body.CFrame)
			end
			local near = camera ~= nil
				and (camera - body.Position).Magnitude <= BeastLook.ZzzDistance
			zzz.Enabled = near and Queries.stateOf(model) == "Sleeping"
		end
	end
end

-- The one loop of the module: the running and shaking beasts every frame, the rest a few times
-- per second.
local function step(seconds: number)
	debug.profilebegin("BeastView")
	Chase.step(seconds, BeastView.drawingOf)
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

-- The id of the nearest beast the local player can capture: Sleeping, or Loose and not lost by
-- them, with its body streamed in, within Config/Trip.CaptureDistance of the local character on
-- the ground. nil when none is.
function BeastView.nearestCapturable(): string?
	local ownPosition = ctx.deps.ownPosition
	local here = if ownPosition then ownPosition() else nil
	return if here then Queries.nearestCapturable(entries, here, ctx.deps.userId) else nil
end

-- The state of the beast with that id as the server last showed it, or nil when unknown.
function BeastView.stateOf(beastId: string): Beast.State?
	return Queries.stateById(entries, beastId)
end

-- Every model of a Carried beast with a carrier, and that carrier's UserId.
function BeastView.carried(): { [Model]: number }
	return Queries.carried(entries)
end

-- The Sleeping beasts with their body streamed in and a species, within `radius` studs of the
-- camera: the ones whose Zzz can show. Empty while there is no camera.
function BeastView.sleepingNear(radius: number): { ClientContext.NearBeast }
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	return if camera then Queries.sleepingNear(entries, camera, radius) else {}
end

-- Every Loose beast the local player may catch, with its body: not the ones they lost.
function BeastView.catchable(): { [Model]: BasePart }
	return Queries.catchable(entries, ctx.deps.userId)
end

-- The drawing of a beast that lies in the world, or nil while it has none.
function BeastView.drawingOf(model: Model): Model?
	local entry = entries[model]
	return if entry then entry.drawing else nil
end

-- Shakes the drawing of `model` for `seconds`, as a beast in a tantrum.
function BeastView.shake(model: Model, seconds: number)
	if BeastView.drawingOf(model) then
		Chase.shake(model, seconds)
	end
end

-- A new block drawing of a beast of `species` with `mutation`, named `name` and without a parent:
-- the caller owns it. Carry draws the carried beasts with it.
function BeastView.buildDrawing(name: string, species: string?, mutation: string?): Model
	local drawing = BeastBlocks.build(name, species, mutation)
	return drawing
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.BeastViewController = BeastView

return controller
