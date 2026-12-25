--!strict
-- GuardView: draws each mother the server tags `Guard` (Services/Guards) running after who took her beast:
-- the species they carry, bigger and furious, beside them at the end, over what she does to the ground
-- (GuardView/Ground). While she wakes up the camera of who she runs after looks back at her for a moment. Who she runs after also feels each step: `Stepped` tells it to the sounds and `behind` says how close she
-- is to the dark at the foot of the screen (UI/Hud/GuardBehind).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local Guards = require(ReplicatedStorage.Shared.Config.Guards)
local Look = require(ReplicatedStorage.Shared.Config.GuardLook)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local GuardPoseRules = require(ReplicatedStorage.Shared.Rules.GuardPoseRules)
local BeastViewTypes = require(ReplicatedStorage.Shared.Types.BeastView)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Ground = require(script.Ground)
local Place = require(script.Place)

type ClientContext = ClientContext.ClientContext

-- One guard and what this client draws for her: `size` is how wide, tall and long she stands.
type Entry = {
	read model: Model,
	read body: BasePart,
	read prey: number,
	read species: string,
	drawing: Model,
	-- Whether that is blocks, because her meshes had not arrived.
	blocks: boolean,
	read ground: Ground.Ground,
	scale: number,
	size: Vector3,
	read place: Place.Place,
	-- What her place and her drawing are moved with, filled again in every frame.
	read frame: Place.Frame,
	read drawings: { Model },
	read pivots: { CFrame },
	state: string,
	since: number,
	-- How she is while she wakes up, and whether the camera is looking back at her.
	waking: GuardPoseRules.Waking?,
	glances: boolean,
	-- How see-through she is now, and what was last written of it.
	faded: number,
	written: number,
}

local TAG = "Guard"
local FOLDER_NAME = "GuardViews"
-- What she plays in each state; asleep until she gets up, which `wake` shows.
local CLIPS: { [string]: string } = { Run = "Run", Sit = "Idle", Leave = "Sleep" }
table.freeze(CLIPS)
local FLAT = Vector3.new(1, 0, 1)

local stepped: Packages.Signal<number> = Signal.new()

local GuardView = {}

GuardView.name = "GuardView"

-- Fires with each step of the guard after the local player and how close she is, from 0 to 1.
GuardView.Stepped = stepped

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local entries: { [Model]: Entry } = {}
local folder: Folder? = nil
local detail: Creature.Detail = "High"
local closeness = 0

-- A drawing of `species` that plays `clip`, as big as Look says, with its scale and its size.
local function build(species: string, clip: string): (Model, number, Vector3)
	local drawing = ctx.BeastView.buildDrawing({ name = TAG, species = species, clip = clip })
	local size = drawing:GetExtentsSize()
	local box = ctx.BeastView.standingBox(drawing)
	if box then
		size = box.high - box.low
	end
	local scale = GuardPoseRules.timesFor(size)
	drawing:ScaleTo(drawing:GetScale() * scale)
	return drawing, scale, size * scale
end

-- Where who `entry` runs after is, on the ground, or nil while they are not in the world.
local function preyOf(entry: Entry): Vector3?
	local rootOf = ctx.deps.rootOf
	local root = if rootOf then rootOf(entry.prey) else nil
	return if root then root.Position * FLAT else nil
end

local function puff(entry: Entry, count: number)
	if detail ~= "Low" then
		entry.ground.dust:Emit(count)
	end
end

-- Draws `instance` from now on, once its body came.
local function track(instance: Instance)
	local root = folder
	local body = if instance:IsA("Model") then instance.PrimaryPart else nil
	local species, prey = instance:GetAttribute("Species"), instance:GetAttribute("Prey")
	if root == nil or body == nil or type(species) ~= "string" or type(prey) ~= "number" then
		return
	end
	local model = instance :: Model
	if entries[model] then
		return
	end
	local blocks = not ctx.BeastView.isCreature(species)
	local drawing, scale, size = build(species, "Sleep")
	local at = body.Position * FLAT
	local entry: Entry = {
		model = model,
		body = body,
		prey = prey,
		species = species,
		drawing = drawing,
		blocks = blocks,
		ground = Ground.build(species),
		scale = scale,
		size = size,
		place = Place.new(at),
		frame = { size = size, target = at, prey = nil, runs = false, turns = true, seconds = 0 },
		drawings = { drawing },
		pivots = {},
		state = "",
		since = 0,
		waking = nil,
		glances = false,
		faded = 0,
		written = 0,
	}
	entries[model] = entry
	Ground.show(entry.ground, root)
	drawing.Parent = root
end

-- Gives the camera back, if it was looking at `entry`.
local function stopGlance(entry: Entry)
	local look = ctx.deps.glance
	if entry.glances and look then
		entry.glances = false
		look(nil, 0)
	end
end

local function untrack(instance: Instance)
	local entry = if instance:IsA("Model") then entries[instance] else nil
	if entry then
		entries[instance :: Model] = nil
		entry.drawing:Destroy()
		Ground.destroy(entry.ground)
		stopGlance(entry)
	end
end

local function face(entry: Entry, name: BeastViewTypes.Face)
	ctx.BeastView.faceDrawing(entry.drawing, name)
end

-- Has `entry` look and move as she is now: lying, with an eye open or up while she gets up, and as the
-- server says after.
local function pose(entry: Entry)
	local state = entry.state
	if state == "Rise" and entry.waking == "Peek" then
		face(entry, "Peek")
	elseif state == "Rise" and entry.waking == "Up" then
		face(entry, "Furious")
		ctx.BeastView.playDrawing(entry.drawing, "Awake")
	elseif state ~= "Rise" and state ~= "" then
		face(entry, if state == "Leave" then "Plain" else "Furious")
		local clip = CLIPS[state]
		if clip then
			ctx.BeastView.playDrawing(entry.drawing, clip)
		end
	end
end

-- Draws `entry`, who wears blocks, again once her meshes are there.
local function redraw(entry: Entry)
	if not entry.blocks or not ctx.BeastView.isCreature(entry.species) then
		return
	end
	entry.blocks = false
	entry.drawing:Destroy()
	-- From asleep she would get up again before she runs.
	local clip = CLIPS[entry.state] or "Sleep"
	entry.drawing, entry.scale, entry.size = build(entry.species, clip)
	entry.drawings[1] = entry.drawing
	-- Nothing of the new one is see-through yet.
	entry.written = 0
	pose(entry)
	entry.drawing.Parent = folder
end

-- Wakes `entry` up, step by step: she opens an eye, and then she stands up furious.
local function wake(entry: Entry)
	local waking = GuardPoseRules.waking(entry.since)
	if waking == entry.waking then
		return
	end
	entry.waking = waking
	pose(entry)
	if waking == "Up" then
		puff(entry, Look.RiseDust)
	end
end

-- Has `entry` do what the server says she does now.
local function react(entry: Entry, seconds: number)
	entry.since += seconds
	local state = entry.model:GetAttribute("State")
	if type(state) ~= "string" or state == entry.state then
		return
	end
	entry.state, entry.since = state, 0
	pose(entry)
end

-- How much of `entry` is out of the ground, from 0 to 1.
local function shownOf(entry: Entry): number
	if entry.state == "Rise" then
		return math.min(1, entry.since / Look.PopSeconds)
	elseif entry.state == "Leave" then
		return math.clamp((Guards.LeaveSeconds - entry.since) / Look.PopSeconds, 0, 1)
	end
	return 1
end

-- Lets who `entry` runs after see through her while she covers them, and nobody else.
local function fade(entry: Entry, prey: Vector3?, isMine: boolean, seconds: number)
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	local wanted = if isMine
			and prey
			and camera
		then GuardPoseRules.coverOf(entry.place.at, entry.place.way, entry.size, prey, camera)
		else 0
	local most = Look.Fade * seconds
	entry.faded += math.clamp(wanted - entry.faded, -most, most)
	if math.abs(entry.faded - entry.written) < 0.02 and entry.faded ~= wanted then
		return
	elseif entry.faded == entry.written then
		return
	end
	entry.written = entry.faded
	for _, part in entry.drawing:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = entry.faded
		end
	end
end

-- Moves `entry` on by `seconds` to where the server has her and turns her that way.
local function move(entry: Entry, prey: Vector3?, seconds: number)
	local frame = entry.frame
	frame.size, frame.target, frame.prey = entry.size, entry.body.Position * FLAT, prey
	frame.runs, frame.turns = entry.state == "Run", entry.state ~= "Leave"
	frame.seconds = seconds
	Place.move(entry.place, frame)
end

-- Has the camera of the player at `prey` look back at `entry` while she wakes up.
local function glance(entry: Entry, prey: Vector3?, isMine: boolean)
	local look = ctx.deps.glance
	local share = if isMine and entry.state == "Rise" then GuardPoseRules.glance(entry.since) else 0
	if look == nil or prey == nil or share <= 0 or CameraShot.isStill() then
		stopGlance(entry)
		return
	end
	local shot = Look.Glance
	local away = prey - entry.place.at
	local side = if away.Magnitude > 0.1 then away.Unit else entry.place.way
	local far = GuardPoseRules.glanceFrom(entry.size.Y, entry.size.Z)
	local from = entry.place.at + side * far + Vector3.new(0, shot.Up, 0)
	local at = entry.place.at + Vector3.new(0, entry.size.Y * shot.At, 0)
	entry.glances = true
	look(CFrame.lookAt(from, at), share)
end

local function draw(entry: Entry, prey: Vector3?)
	local shown, isRunning = shownOf(entry), entry.state == "Run"
	local bounce = if isRunning
		then math.sin(math.pi * math.min(1, entry.place.walked / Look.StepStuds)) * Look.BounceStuds
		else 0
	local height = CreatureView.BodyHeight / 2 * entry.scale + bounce - entry.size.Y * (1 - shown)
	entry.pivots[1] = CFrame.lookAlong(entry.place.at + Vector3.new(0, height, 0), entry.place.way)
	ctx.BeastView.placeDrawings(entry.drawings, entry.pivots)
	local towards = if isRunning then prey else nil
	Ground.lay(entry.ground, entry.place.at, entry.place.way, entry.size, shown, towards)
end

-- How close `entry` is to `prey`, from 0 to 1; nothing once she went back to sleep.
local function closenessOf(entry: Entry, prey: Vector3?): number
	if prey == nil or entry.state == "Leave" or entry.state == "" then
		return 0
	end
	local gap = (prey - entry.place.at).Magnitude - Guards.ReachStuds
	return math.clamp(1 - gap / Look.DreadStuds, 0, 1)
end

-- A foot of `entry` hits the ground, `close` to the local player when it is them she runs after.
local function stomp(entry: Entry, prey: Vector3?, close: number, isMine: boolean)
	entry.place.walked = 0
	puff(entry, Look.StepDust)
	if prey and isMine and detail ~= "Low" then
		Ground.quake(entry.ground, prey, entry.place.way, close)
	end
	if not isMine then
		return
	end
	stepped:Fire(close)
	if detail ~= "Low" and not CameraShot.isStill() and close > 0 then
		local shake = Look.StepShake
		ctx.Effects.shake({ Seconds = shake.Seconds, Studs = shake.Studs * close })
	end
end

-- The one loop of the module.
local function step(seconds: number)
	closeness = 0
	if next(entries) == nil then
		return
	end
	debug.profilebegin("GuardView")
	for _, entry in entries do
		local prey, isMine = preyOf(entry), entry.prey == ctx.deps.userId
		redraw(entry)
		react(entry, seconds)
		if entry.state == "Rise" then
			wake(entry)
		end
		move(entry, prey, seconds)
		local close = closenessOf(entry, prey)
		if isMine then
			closeness = close
		end
		if entry.state == "Run" and entry.place.walked >= Look.StepStuds then
			stomp(entry, prey, close, isMine)
		end
		draw(entry, prey)
		glance(entry, prey, isMine)
		fade(entry, prey, isMine, seconds)
	end
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function GuardView.init(context: ClientContext)
	ctx = context
end

-- Makes the folder of the drawings, follows the tagged models and starts the loop.
function GuardView.start()
	local worldRoot, frame = ctx.deps.worldRoot, ctx.deps.frame
	if worldRoot == nil or frame == nil then
		return
	end
	local views: Folder = connections:Add(Instance.new("Folder"))
	views.Name = FOLDER_NAME
	views.Parent = worldRoot
	folder = views
	connections:Connect(CollectionService:GetInstanceAddedSignal(TAG), track)
	connections:Connect(CollectionService:GetInstanceRemovedSignal(TAG), untrack)
	for _, instance in CollectionService:GetTagged(TAG) do
		track(instance)
	end
	connections:Connect(frame, step)
end

-- How close the guard after the local player is, from 0, far or none, to 1, on their heels.
function GuardView.behind(): number
	return closeness
end

-- With "Low" her steps raise no dust and shake nothing (decision D98).
function GuardView.setDetail(wanted: Creature.Detail)
	detail = wanted
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.GuardViewController = GuardView

return controller
