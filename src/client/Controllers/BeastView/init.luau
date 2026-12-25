--!strict
-- BeastView: draws the beasts the server tags `Beast` in the world, each where the server's stand-in
-- body is, and knows which one the local player can capture. A beast in
-- somebody's arms is Carry's to draw. The world streams in, so a tagged model may come without
-- its body: it is neither drawn nor capturable until the body arrives. Its submodules read the
-- models (Queries), build the drawings (CreatureDrawings, BeastBlocks) and move them (Chase, the
-- same CreatureDrawings and BlockSleeper).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ColossusRules = require(ReplicatedStorage.Shared.Rules.ColossusRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local BeastBlocks = require(script.BeastBlocks)
local BlockSleeper = require(script.BlockSleeper)
local Chase = require(script.Chase)
local CreatureDrawings = require(script.CreatureDrawings)
local CreatureLevels = require(script.CreatureLevels)
local CreaturePose = require(script.CreaturePose)
local DrawingBox = require(script.DrawingBox)
local OnePiece = require(script.OnePiece)
local Queries = require(script.Queries)
local Sleepers = require(script.Sleepers)
local Unrest = require(script.Unrest)

type ClientContext = ClientContext.ClientContext
type DrawingSpec = ClientContext.DrawingSpec

local TAG = "Beast"
local FOLDER_NAME = "BeastViews"
-- The attributes whose change can redraw a beast.
local WATCHED = { "State", "Awake" }
table.freeze(WATCHED)
-- A second, in looks of ViewCheckSeconds.
local GROWN_LOOKS = 4

-- One tagged model and what this client draws for it.
type Entry = {
	model: Model,
	trove: Packages.Trove,
	drawing: Model?,
	-- How far over the middle of its body the drawing reaches; 0 while there is none.
	top: number,
	-- How many times its size it is drawn, or was before somebody took it (Rules/ColossusRules).
	grown: number,
	-- The scale of its drawing then, and how far over the middle of its body its pivot goes.
	scale: number,
	lift: number,
	-- At how many looks it was not drawn: after GROWN_LOOKS nobody sees it shrink any more.
	looks: number,
	-- Whether it was last seen in somebody's arms, so that getting loose awake is an escape.
	wasCarried: boolean,
}

local escaped: Packages.Signal<Model> = Signal.new()
local dressed: Packages.Signal<Model> = Signal.new()

local BeastView = {}

BeastView.name = "BeastView"

-- Fires with the model of a carried beast that got away awake, once its drawing is in the world.
BeastView.Escaped = escaped
-- Fires with a drawing, of whoever owns it, that has just changed into its mutation.
BeastView.Dressed = dressed
-- Shows as much as a Detail says of every drawing, of those there are and of the new ones.
BeastView.setDetail = CreatureLevels.setDetail

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local entries: { [Model]: Entry } = {}
local folder: Folder? = nil
-- Seconds since the last look at where the bodies are.
local sinceCheck = 0

local function dropDrawing(entry: Entry)
	Sleepers.forget()
	Chase.forget(entry.model)
	if entry.drawing then
		CreatureDrawings.release(entry.drawing)
		BlockSleeper.release(entry.drawing)
		entry.drawing:Destroy()
		entry.drawing, entry.top = nil, 0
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

-- Whether a beast of `species` is drawn as its creature now, with or without a mutation: when that has
-- a model of its own whose meshes are there.
BeastView.isCreature = CreatureDrawings.has

-- A drawing of the beast `spec` says: as the creature of its species, in its mutation, or as its
-- blocks. Over a `body` it stands on that body's ground.
local function build(spec: DrawingSpec, body: BasePart?): Model
	local creature = CreatureDrawings.build(spec, if body then body.Size.Y else nil)
	return creature or BeastBlocks.build(spec)
end

-- How a carried beast that sleeps badly is off the place it is held at, frame by frame.
BeastView.unrest = Unrest.of
BeastView.hasHeard = Unrest.hasHeard

-- Where the drawing of `entry` lies over its `body`.
local function placeOf(entry: Entry, body: BasePart): CFrame
	return if entry.grown == 1 then body.CFrame else body.CFrame * CFrame.new(0, entry.lift, 0)
end

-- Measures how far over its body the drawing of `entry` reaches, upright as it was built.
local function measure(entry: Entry, drawing: Model)
	Sleepers.forget()
	local middle, size = drawing:GetBoundingBox()
	entry.top = middle.Y + size.Y / 2 - drawing:GetPivot().Y + entry.lift
end

-- Has the new `drawing` of `entry`, in `state`, be a colossus if it sleeps and its species is one.
local function grow(entry: Entry, drawing: Model, state: Beast.State?)
	local species = Queries.speciesOf(entry.model)
	entry.grown, entry.lift = 1, 0
	if state == "Sleeping" and species and BeastRegistry.has(species) then
		local box = DrawingBox.of(drawing)
		entry.grown = ColossusRules.scale(BeastRegistry.get(species).rarity, box.high - box.low)
		entry.scale = drawing:GetScale() * entry.grown
		drawing:ScaleTo(entry.scale)
		-- It grows from the ground up.
		entry.lift = -box.low.Y * (entry.grown - 1)
	end
end

-- A new drawing of the beast `spec` says, without a parent: the caller owns it and destroys it.
-- Carry and PenView draw theirs with it. Without a clip it sleeps and does not move.
function BeastView.buildDrawing(spec: DrawingSpec): Model
	return build(spec, nil)
end

-- Has a drawing built with a clip play `clip`: only one of the two has it, and moves it.
function BeastView.playDrawing(drawing: Model, clip: string)
	CreatureDrawings.play(drawing, clip)
	BlockSleeper.play(drawing, clip)
end

-- How fast the clips of `drawing` go; one of blocks has none.
BeastView.paceDrawing = CreatureDrawings.pace
-- The box of what shows of `drawing` as it is now.
BeastView.boxOf = DrawingBox.of
-- The box of `drawing` standing, or nil for one that never stands: of blocks, or without a clip.
BeastView.standingBox = CreatureDrawings.standingBox
BeastView.placeDrawings = OnePiece.place
BeastView.faceDrawing = CreatureDrawings.face

-- Draws or drops the drawing of `entry` after what the server shows of it now.
local function refresh(entry: Entry)
	Sleepers.forget()
	local model = entry.model
	local body, state = Queries.bodyOf(model), Queries.stateOf(model)
	if body then
		-- The grey stand-in is the server's; this client shows its own blocks instead.
		body.LocalTransparencyModifier = 1
	end
	local root = folder
	if body and root and Queries.lies(state) then
		local awake = state == "Loose" and model:GetAttribute("Awake") == true
		if entry.drawing == nil then
			-- It comes asleep: one that is awake already wakes up first.
			local made = build(Queries.specOf(model, "Sleep"), body)
			grow(entry, made, state)
			measure(entry, made)
			made:PivotTo(placeOf(entry, body))
			made.Parent = root
			entry.drawing = made
		end
		BeastView.playDrawing(entry.drawing :: Model, CreaturePose.clipFor(state, awake))
		Chase.run(model, awake)
	else
		dropDrawing(entry)
	end
	watchEscape(entry, state)
end

local function track(instance: Instance)
	if not instance:IsA("Model") or entries[instance] then
		return
	end
	local entry: Entry = {
		model = instance,
		trove = Trove.new(),
		top = 0,
		grown = 1,
		scale = 1,
		lift = 0,
		looks = 0,
		wasCarried = false,
	}
	entries[instance] = entry
	local function onChange()
		refresh(entry)
	end
	for _, name in WATCHED do
		entry.trove:Connect(instance:GetAttributeChangedSignal(name), onChange)
	end
	-- A star falls on it: it is another drawing from then on (spec 007, J4).
	entry.trove:Connect(instance:GetAttributeChangedSignal("Mutation"), function()
		dropDrawing(entry)
		refresh(entry)
	end)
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
-- puts a beast down.
local function look()
	for model, entry in entries do
		local body, drawing = Queries.bodyOf(model), entry.drawing
		entry.looks = if drawing then 0 else entry.looks + 1
		entry.grown = if entry.looks > GROWN_LOOKS then 1 else entry.grown
		local still = body and drawing and not Chase.owns(model)
		local place = if body and still then placeOf(entry, body) else nil
		if drawing and place and drawing:GetPivot() ~= place then
			drawing:PivotTo(place)
		end
	end
end

-- The one loop of the module: the running and shaking beasts every frame, the rest a few times
-- per second.
local function step(seconds: number)
	debug.profilebegin("BeastView")
	Sleepers.forget()
	Chase.step(seconds, BeastView.drawingOf)
	sinceCheck += seconds
	if sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		look()
	end
	Unrest.step(seconds)
	-- The drawings move their parts last; while there is none, this costs nothing.
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	if CreatureDrawings.any() then
		CreatureDrawings.step(seconds, camera)
	end
	if BlockSleeper.any() then
		BlockSleeper.step(seconds, camera)
	end
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function BeastView.init(context: ClientContext)
	ctx = context
	Unrest.follow(context)
	CreatureDrawings.configure({
		creatures = ctx.deps.creatures,
		faces = ctx.deps.faces,
		createMeshPart = ctx.deps.createMeshPart,
		bringMesh = ctx.deps.bringMesh,
		warn = function(message: string)
			Log.warn("BeastView", message)
		end,
	})
end

-- Draws again the beasts of `species`, whose creature can be drawn from now on.
local function redraw(species: string)
	for model, entry in entries do
		if Queries.speciesOf(model) == species then
			dropDrawing(entry)
			refresh(entry)
		end
	end
end

-- Measures again the beast whose `drawing` has just changed into its mutation.
local function onDressed(drawing: Model)
	for _, entry in entries do
		if entry.drawing == drawing then
			measure(entry, drawing)
		end
	end
	dressed:Fire(drawing)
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
	-- Making the parts of a creature takes a moment: its species wears blocks until then.
	CreatureDrawings.load(redraw, onDressed)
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
-- camera. Empty while there is no camera.
function BeastView.sleepingNear(radius: number): { ClientContext.NearBeast }
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	local function topOf(entry: Entry): number
		return entry.top
	end
	return if camera then Sleepers.near(entries, camera, radius, topOf) else {}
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

-- The scale the beast of `model` was drawn at when somebody took it, told once: nil but for a colossus
-- (Rules/ColossusRules).
function BeastView.takeColossus(model: Model): number?
	local entry = entries[model]
	if entry == nil or entry.grown == 1 then
		return nil
	end
	entry.grown = 1
	return entry.scale
end

-- Shakes the drawing of `model` for `seconds`, as a beast in a tantrum.
function BeastView.shake(model: Model, seconds: number)
	if BeastView.drawingOf(model) then
		Chase.shake(model, seconds)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.BeastViewController = BeastView

return controller
