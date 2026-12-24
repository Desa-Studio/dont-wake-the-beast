--!strict
-- Poses: has the body of every player do what they do (spec 005, decision D10): run on their treadmill,
-- pull their cart with both hands on its handle, hold a beast by its weight, catch it, rock it, put it
-- down, jump when it wakes up, and go on tiptoe by one that sleeps (spec 007, A1). Each client works it out by itself from what the server shows:
-- `TrainingUserId` on each treadmill, the owner and the mode of each cart, the Speed and the `Act` of
-- each player, and the beasts Carry draws. It is only a drawing: it moves joints, never the character, and
-- goes as soon as they stop, die or change their avatar. The pose is made once per frame and written in
-- every step of the simulation, after the animation.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Poses)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local Leaderstats = require(ReplicatedStorage.Shared.Infra.Leaderstats)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local PoseRules = require(ReplicatedStorage.Shared.Rules.PoseRules)
local SneakRules = require(ReplicatedStorage.Shared.Rules.SneakRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Pose = require(ReplicatedStorage.Shared.Types.Pose)
local PosesTypes = require(ReplicatedStorage.Shared.Types.Poses)
local Acts = require(script.Acts)
local Blur = require(script.Blur)
local Finger = require(script.Finger)
local Loads = require(script.Loads)
local Rig = require(script.Rig)
local Sneaks = require(script.Sneaks)

type ClientContext = ClientContext.ClientContext
type Act = Acts.Act
type Body = Acts.Body

-- A beast in somebody's arms: where their hands are, what it weighs and for how long they have it.
type Held = { hands: Pose.Hands, read model: Instance, read weight: number, seconds: number }

local REST = CFrame.identity
local PLOT_TAG, CART_TAG = "Plot", "Cart"
-- The attribute of a Player with what they do, for the others: Services/Trip writes it.
local ACT_ATTRIBUTE = "Act"
-- Whether they calm the giant that wakes up (Services/Giant/Helpers).
local GIANT_ATTRIBUTE = "CalmsGiant"
-- How long each act that takes a moment lasts.
local MOMENTS: { [Act]: number } = {
	putDown = Config.Moments.DropSeconds,
	fright = Config.Moments.FrightSeconds,
}
table.freeze(MOMENTS)

local Poses = {}

Poses.name = "Poses"

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local bodies: { [number]: Body } = {}
-- The players, the treadmills and the carts of the world, looked for a few times per second.
local players: { [number]: Instance } = {}
local treadmills: { Instance } = {}
local carts: { Instance } = {}
local held: { [number]: Held } = {}
-- How long each player has been on their treadmill, and what each one does for how many seconds more.
local trained: { [number]: number } = {}
local moments: { [number]: { act: Act, left: number } } = {}
-- What every player does this frame, and who calms what they carry.
local acts: { [number]: Act } = {}
local calms: { [number]: boolean } = {}
-- Who has no body that can be posed, until the next look.
local missed: { [number]: boolean } = {}
local sinceCheck = math.huge
-- Whether the player asked Roblox for less motion.
local lessMotion = false

local function rootOf(userId: number): BasePart?
	local find = ctx.deps.rootOf
	return if find then find(userId) else nil
end

local function speedOf(userId: number): number
	local player = players[userId]
	return math.max(if player then Leaderstats.speedOf(player) or 0 else 0, 0)
end

local function drop(userId: number)
	local body = bodies[userId]
	if body then
		bodies[userId] = nil
		Rig.release(body.rig)
		Blur.release(body.blur)
		Finger.release(body.finger)
	end
end

-- How far `root` is from the camera.
local function distanceTo(root: BasePart): number
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	return if camera then (camera - root.Position).Magnitude else 0
end

-- Whether the character `root` belongs to is alive and near enough for its pose to be seen.
local function isSeen(root: BasePart, humanoid: Humanoid): boolean
	return humanoid.Health > 0 and distanceTo(root) < Config.MaxDistance
end

-- The body of `userId`, about to do `act`, or nil while their character is not all here.
local function bodyOf(userId: number, act: Act): Body?
	local root = rootOf(userId)
	local character = if root then root.Parent else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if root == nil or character == nil or humanoid == nil or not isSeen(root, humanoid) then
		return nil
	end
	local rig = Rig.take(character)
	if rig == nil then
		return nil
	end
	return {
		act = act,
		root = root,
		humanoid = humanoid,
		rig = rig,
		blur = Blur.take(character),
		finger = Finger.take(character, ctx.deps.worldRoot),
		pose = PoseRules.straight(),
		weight = 0,
		phase = 0,
		seconds = 0,
		moving = 0,
		load = 0,
		air = 0,
		calm = 0,
		hands = Config.Carry.EmptyHands,
		sway = CFrame.identity,
		start = { hands = Config.Carry.EmptyHands, sway = CFrame.identity },
		owed = 0,
		isFar = false,
	}
end

-- Whether the body taken of `userId` still is theirs, and is seen.
local function isValid(userId: number, body: Body): boolean
	local root = rootOf(userId)
	local character = if root then root.Parent else nil
	return root == body.root
		and character ~= nil
		and Rig.isOf(body.rig, character)
		and isSeen(body.root, body.humanoid)
end

-- Looks again at what there is in the world, and lets go of the bodies that changed.
local function check()
	table.clear(missed)
	local listed = ctx.deps.players
	players = if listed then listed() else {}
	table.clear(treadmills)
	for _, plot in CollectionService:GetTagged(PLOT_TAG) do
		local treadmill = plot:FindFirstChild("Treadmill")
		if treadmill then
			table.insert(treadmills, treadmill)
		end
	end
	carts = CollectionService:GetTagged(CART_TAG)
	Loads.weigh(ctx.BeastView.carried())
	Sneaks.look(ctx.BeastView.sleepingNear(Config.Sneak.SeenStuds), players, rootOf)
	lessMotion = CameraShot.isStill()
	for userId, body in bodies do
		if isValid(userId, body) then
			body.isFar = distanceTo(body.root) > Config.FarDistance
		else
			drop(userId)
		end
	end
end

-- Reads what `userId` does with their hands: `kind` is what the server or their own controls say.
local function readHands(userId: number, kind: unknown)
	if kind == "capture" then
		acts[userId] = "catch"
	elseif kind == "calm" then
		calms[userId] = true
		-- Whoever helps another player has nothing in the arms, and rocks them all the same.
		acts[userId] = acts[userId] or "carry"
	end
end

-- Whether `userId` is known to sprint: only the local player is, by their own controls.
local function runs(userId: number): boolean
	return userId == ctx.deps.userId and ctx.TripControls.sprinting()
end

-- How fast `userId` walks with nothing to carry.
local function walkOf(userId: number): number
	return MovementRules.walkSpeed(speedOf(userId))
end

-- Reads what every player does now: what comes later here goes before what came first.
local function readActs(seconds: number)
	table.clear(acts)
	table.clear(calms)
	for _, cart in carts do
		local owner = cart:GetAttribute("OwnerUserId")
		if type(owner) == "number" and cart:GetAttribute("Mode") == "out" then
			acts[owner] = "pull"
		end
	end
	for userId, entry in held do
		entry.seconds += seconds
		acts[userId] = "carry"
	end
	for userId, player in players do
		readHands(userId, player:GetAttribute(ACT_ATTRIBUTE))
		if player:GetAttribute(GIANT_ATTRIBUTE) then
			readHands(userId, "calm")
		end
	end
	-- Their own controls know it before the server says so.
	local own = ctx.deps.userId
	if own and ctx.Carry.isCapturing() then
		readHands(own, "capture")
	elseif own and ctx.TripControls.calm() then
		readHands(own, "calm")
	end
	for _, treadmill in treadmills do
		local runner = treadmill:GetAttribute("TrainingUserId")
		if type(runner) == "number" then
			acts[runner] = "train"
			trained[runner] = (trained[runner] or 0) + seconds
		end
	end
	for userId in trained do
		if acts[userId] ~= "train" then
			trained[userId] = nil
		end
	end
	for userId, moment in moments do
		moment.left -= seconds
		if moment.left > 0 then
			acts[userId] = moment.act
		else
			moments[userId] = nil
		end
	end
	Sneaks.read(acts, seconds, runs, walkOf)
end

-- What `userId` carries weighs, in the arms or in the cart.
local function loadOf(userId: number): number
	local entry = held[userId]
	return if entry then entry.weight else Loads.ofCart(userId)
end

-- Moves one body on by `seconds`: its pose comes while its player does something, turns into another
-- one when they do, and goes once they do nothing.
local function step(userId: number, body: Body, seconds: number)
	local act = acts[userId]
	if act and act ~= body.act then
		Acts.turnTo(body, act)
	end
	local blend = if act then Config.BlendIn else -Config.BlendOut
	body.weight = math.clamp(body.weight + seconds / blend, 0, 1)
	if body.weight <= 0 or body.humanoid.Health <= 0 then
		drop(userId)
		return
	end
	-- Far away, a pose is made half as often: nobody can tell.
	body.owed += seconds
	if body.isFar and body.owed < Config.FarSeconds then
		return
	end
	local span, entry = body.owed, held[userId]
	body.owed = 0
	Acts.step(body, {
		speed = speedOf(userId),
		weight = loadOf(userId),
		calms = calms[userId] == true,
		trained = trained[userId] or 0,
		held = if entry then entry.seconds else math.huge,
		hands = if entry then entry.hands else nil,
	}, span)
end

local function onFrame(seconds: number)
	debug.profilebegin("Poses")
	sinceCheck += seconds
	if sinceCheck >= Config.CheckSeconds then
		sinceCheck = 0
		check()
	end
	readActs(seconds)
	for userId, act in acts do
		if bodies[userId] == nil and not missed[userId] then
			local body = bodyOf(userId, act)
			bodies[userId] = body
			missed[userId] = body == nil
		end
	end
	for userId, body in bodies do
		step(userId, body, seconds)
	end
	debug.profileend()
end

local function write()
	debug.profilebegin("PosesWrite")
	for _, body in bodies do
		-- A finger halfway to the lips says nothing, and it is as still as standing.
		local isHalf = lessMotion and body.act == "sneak"
		Rig.write(body.rig, body.pose, SneakRules.shown(body.weight, isHalf))
	end
	debug.profileend()
end

-- Has `userId` do `act` for as long as it takes.
local function begin(userId: number, act: Act)
	moments[userId] = { act = act, left = MOMENTS[act] or 0 }
	local body = bodies[userId]
	if body and body.act == act then
		Acts.turnTo(body, act)
	end
end

-- The beast of `model` got away awake: whoever lost it jumps.
local function onEscaped(model: Model)
	local loser = model:GetAttribute("LostBy")
	if type(loser) == "number" then
		begin(loser, "fright")
	end
end

-- Stores dependencies and creates state. Must not yield.
function Poses.init(context: ClientContext)
	ctx = context
end

-- Starts the loop that makes the poses and the one that writes them.
function Poses.start()
	connections:Connect(ctx.BeastView.Escaped, onEscaped)
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, onFrame)
	end
	-- Under Server Authority animations run in the fixed step, after PreSimulation (R001-T113).
	if Workspace.AuthorityMode == Enum.AuthorityMode.Server then
		connections:Add(RunService:BindToSimulation(write))
	else
		connections:Connect(RunService.PreSimulation, write)
	end
	connections:Add(function()
		for userId in bodies do
			drop(userId)
		end
	end)
end

-- Has the player `userId` hold the beast of `model` with their hands at `hands`, from the root. One that
-- takes the place of another is up already.
function Poses.hold(userId: number, hands: Pose.Hands, model: Instance)
	local entry = held[userId]
	if entry and entry.model == model then
		entry.hands = hands
		return
	end
	held[userId] = {
		hands = hands,
		model = model,
		weight = Loads.weightOf(model),
		seconds = if entry then entry.seconds else 0,
	}
	moments[userId] = nil
end

-- Frees the hands of `userId` from the beast of `model`, if that is the one they hold; with `down`, they
-- have just put it on the ground.
function Poses.letGo(userId: number, model: Instance, down: boolean)
	local entry = held[userId]
	if entry == nil or entry.model ~= model then
		return
	end
	held[userId] = nil
	if down then
		begin(userId, "putDown")
	end
end

-- Where what `userId` holds is now, from where they were told to hold it.
function Poses.swayOf(userId: number): CFrame
	local body = bodies[userId]
	return if body then REST:Lerp(body.sway, body.weight) else REST
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.ClientModule & PosesTypes.PosesApi = Poses

return controller
