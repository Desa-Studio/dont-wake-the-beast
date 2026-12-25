--!strict
-- GuardView: draws each mother the server tags `Guard` (Services/Guards) running after who took her beast:
-- the species they carry, bigger, with the dark of her shadow ahead of her and the dust of her steps.
-- Who she runs after also feels each step: `Stepped` tells it to the sounds and `behind` says how close she
-- is to the dark at the foot of the screen (UI/Hud/GuardBehind).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local Guards = require(ReplicatedStorage.Shared.Config.Guards)
local Look = require(ReplicatedStorage.Shared.Config.GuardLook)
local Tantrums = require(ReplicatedStorage.Shared.Config.Tantrums)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext

-- One guard and what this client draws for her. `at` is where she is drawn, on the ground, and `way` where
-- she looks; `walked` is how far she went since her last step.
type Entry = {
	read model: Model,
	read body: BasePart,
	read prey: number,
	read drawing: Model,
	read shadow: Part,
	read dust: ParticleEmitter,
	read scale: number,
	read tall: number,
	read long: number,
	state: string,
	since: number,
	at: Vector3,
	way: Vector3,
	walked: number,
	-- How see-through she is now, and what was last written of it.
	faded: number,
	written: number,
}

local TAG = "Guard"
local FOLDER_NAME = "GuardViews"
-- What she plays in each state; asleep until she gets up.
local CLIPS: { [string]: string } = { Rise = "Awake", Run = "Run", Sit = "Idle", Leave = "Sleep" }
table.freeze(CLIPS)
local FLAT = Vector3.new(1, 0, 1)
local DUST = Tantrums.Dust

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

local function seenOnly(name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

-- The dark on the ground: a ball flattened to nothing, which may be longer than wide.
local function buildShadow(): Part
	local part = seenOnly("GuardShadow")
	part.Color = Look.Dark.Color
	part.Material = Enum.Material.SmoothPlastic
	part.Transparency = Look.Shadow.Through
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

local function buildDust(shadow: Part): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "StepDust"
	emitter.Enabled = false
	emitter.Texture = DUST.Texture
	emitter.Lifetime = DUST.Lifetime
	emitter.Speed = DUST.Speed
	emitter.SpreadAngle = Vector2.new(DUST.Spread, DUST.Spread)
	emitter.Size = DUST.Size
	emitter.Color = DUST.Color
	emitter.Drag = DUST.Drag
	emitter.Acceleration = DUST.Acceleration
	emitter.LightEmission = 0
	emitter.Parent = shadow
	return emitter
end

-- Makes `drawing` as big as Look says, and returns its scale, how tall it is and how long.
local function enlarge(drawing: Model): (number, number, number)
	local size = drawing:GetExtentsSize()
	local box = ctx.BeastView.standingBox(drawing)
	if box then
		size = box.high - box.low
	end
	local scale = math.max(Look.LeastTimes, math.min(Look.Times, Look.MostTall / size.Y))
	drawing:ScaleTo(drawing:GetScale() * scale)
	return scale, size.Y * scale, size.Z * scale
end

-- Where who `entry` runs after is, on the ground, or nil while they are not in the world.
local function preyOf(entry: Entry): Vector3?
	local rootOf = ctx.deps.rootOf
	local root = if rootOf then rootOf(entry.prey) else nil
	return if root then root.Position * FLAT else nil
end

local function puff(entry: Entry, count: number)
	if detail ~= "Low" then
		entry.dust:Emit(count)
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
	local drawing = ctx.BeastView.buildDrawing({ name = TAG, species = species, clip = "Sleep" })
	local scale, tall, long = enlarge(drawing)
	local shadow = buildShadow()
	local entry: Entry = {
		model = model,
		body = body,
		prey = prey,
		drawing = drawing,
		shadow = shadow,
		dust = buildDust(shadow),
		scale = scale,
		tall = tall,
		long = long,
		state = "",
		since = 0,
		at = body.Position * FLAT,
		way = Vector3.zAxis,
		walked = 0,
		faded = 0,
		written = 0,
	}
	entries[model] = entry
	shadow.Parent, drawing.Parent = root, root
end

local function untrack(instance: Instance)
	local entry = if instance:IsA("Model") then entries[instance] else nil
	if entry then
		entries[instance :: Model] = nil
		entry.drawing:Destroy()
		entry.shadow:Destroy()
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
	local clip = CLIPS[state]
	if clip then
		ctx.BeastView.playDrawing(entry.drawing, clip)
	end
	if state == "Rise" then
		puff(entry, Look.RiseDust)
	end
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

-- `at`, or the nearest place to it from which one `long` studs long does not cover `prey`.
local function keepClear(at: Vector3, prey: Vector3?, long: number): Vector3
	local away = if prey then at - prey else Vector3.zero
	local least = long * Look.ClearShare + 1
	if prey == nil or away.Magnitude >= least or away.Magnitude < 0.01 then
		return at
	end
	return prey + away.Unit * least
end

-- Whether one at `at`, `long` studs long, stands between a camera at `camera` and `prey`.
local function isBetween(at: Vector3, prey: Vector3, camera: Vector3, long: number): boolean
	local way = prey - camera * FLAT
	local square = way:Dot(way)
	local share = if square > 0 then math.clamp((at - camera * FLAT):Dot(way) / square, 0, 1) else 0
	return (camera * FLAT + way * share - at).Magnitude < long / 2
end

-- Lets who `entry` runs after see through her while she covers them, and nobody else.
local function fade(entry: Entry, prey: Vector3?, isMine: boolean, seconds: number)
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	local covers = isMine and prey and camera and isBetween(entry.at, prey, camera, entry.long)
	local wanted = if covers then Look.Between else 0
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
	local target = entry.body.Position * FLAT
	local before = entry.at
	entry.at =
		keepClear(before:Lerp(target, 1 - math.exp(-Look.Follow * seconds)), prey, entry.long)
	entry.walked += (entry.at - before).Magnitude
	local ahead = if entry.state == "Run"
		then target - before
		elseif prey then prey - before
		else Vector3.zero
	if ahead.Magnitude > 0.05 and entry.state ~= "Leave" then
		local turned = entry.way:Lerp(ahead.Unit, 1 - math.exp(-Look.Turn * seconds))
		if turned.Magnitude > 0.05 then
			entry.way = turned.Unit
		end
	end
end

local function draw(entry: Entry)
	local shown, isRunning = shownOf(entry), entry.state == "Run"
	local bounce = if isRunning
		then math.sin(math.pi * math.min(1, entry.walked / Look.StepStuds)) * Look.BounceStuds
		else 0
	local height = CreatureView.BodyHeight / 2 * entry.scale + bounce - entry.tall * (1 - shown)
	local place = CFrame.lookAlong(entry.at + Vector3.new(0, height, 0), entry.way)
	ctx.BeastView.placeDrawings({ entry.drawing }, { place })
	-- It reaches out ahead of her while she runs.
	local ahead = if isRunning then Look.Shadow.Ahead else 0
	local size = Vector3.new(entry.long * Look.Shadow.Wide, 0.1, entry.long + ahead) * shown
	entry.shadow.Size = size:Max(Vector3.one * 0.1)
	entry.shadow.CFrame = CFrame.lookAlong(
		entry.at + entry.way * (ahead / 2) + Vector3.new(0, Look.Shadow.Up, 0),
		entry.way
	)
end

-- How close `entry` is to `prey`, from 0 to 1; nothing once she went back to sleep.
local function closenessOf(entry: Entry, prey: Vector3?): number
	if prey == nil or entry.state == "Leave" or entry.state == "" then
		return 0
	end
	local gap = (prey - entry.at).Magnitude - Guards.ReachStuds
	return math.clamp(1 - gap / Look.DreadStuds, 0, 1)
end

-- A foot of `entry` hits the ground, `close` to the local player when it is them she runs after.
local function stomp(entry: Entry, close: number, isMine: boolean)
	entry.walked = 0
	puff(entry, Look.StepDust)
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
		react(entry, seconds)
		move(entry, prey, seconds)
		local close = closenessOf(entry, prey)
		if isMine then
			closeness = close
		end
		if entry.state == "Run" and entry.walked >= Look.StepStuds then
			stomp(entry, close, isMine)
		end
		draw(entry)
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
