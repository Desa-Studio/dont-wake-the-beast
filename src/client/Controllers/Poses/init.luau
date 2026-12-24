--!strict
-- Poses: has the body of every player do what they do (spec 005, decision D10): run on their treadmill,
-- faster, lower and more tired as they train, and pull their cart with both hands on its handle. Each
-- client works the pose out by itself from what the server already shows: `TrainingUserId` on each
-- treadmill, the owner and the mode of each cart, and the Speed of each player. It is only a drawing:
-- it moves joints, never the character, and goes as soon as they stop, die or change their avatar.
-- The pose is made once per frame and written in every step of the simulation, after the animation.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Trove = require(ReplicatedStorage.Packages.Trove)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local Config = require(ReplicatedStorage.Shared.Config.Poses)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local PoseRules = require(ReplicatedStorage.Shared.Rules.PoseRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Pose = require(ReplicatedStorage.Shared.Types.Pose)
local Blur = require(script.Blur)
local Rig = require(script.Rig)

type ClientContext = ClientContext.ClientContext

-- What a player does that has a pose.
type Act = "train" | "pull"

-- One player in a pose.
type Body = {
	act: Act,
	read root: BasePart,
	read humanoid: Humanoid,
	read rig: Rig.Rig,
	read blur: Blur.Blur,
	read pose: Pose.Pose,
	-- How much of the pose shows, from 0 to 1.
	weight: number,
	phase: number,
	-- How long they have been at it.
	seconds: number,
	-- How much they walk and how much their load weighs, from 0 to 1, as they are drawn now.
	moving: number,
	load: number,
	air: number,
}

local PLOT_TAG, CART_TAG = "Plot", "Cart"

local Poses = {}

Poses.name = "Poses"

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local bodies: { [number]: Body } = {}
-- The treadmills and the carts of the world, looked for a few times per second.
local treadmills: { Instance } = {}
local carts: { Instance } = {}
-- What each player with a cart out carries in it, in the weight that slows them down.
local cargo: { [number]: number } = {}
-- What every player does this frame.
local acts: { [number]: Act } = {}
local sinceCheck = math.huge

local function speedOf(userId: number): number
	local find = ctx.deps.speedOf
	return math.max(if find then find(userId) or 0 else 0, 0)
end

-- `value` nearer to `goal` by what `seconds` do of a change that takes `span`.
local function toward(value: number, goal: number, seconds: number, span: number): number
	return value + (goal - value) * (1 - math.exp(-3 * seconds / span))
end

local function drop(userId: number)
	local body = bodies[userId]
	if body then
		bodies[userId] = nil
		Rig.release(body.rig)
		Blur.release(body.blur)
	end
end

-- Whether the character `root` belongs to is alive and near enough for its pose to be seen.
local function isSeen(root: BasePart, humanoid: Humanoid): boolean
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	return humanoid.Health > 0
		and (camera == nil or (camera - root.Position).Magnitude < Config.MaxDistance)
end

-- Takes the body of `userId` for `act`, once their character is all here.
local function take(userId: number, act: Act)
	local rootOf = ctx.deps.rootOf
	local root = if rootOf then rootOf(userId) else nil
	local character = if root then root.Parent else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if root == nil or character == nil or humanoid == nil or not isSeen(root, humanoid) then
		return
	end
	local rig = Rig.take(character)
	if rig then
		bodies[userId] = {
			act = act,
			root = root,
			humanoid = humanoid,
			rig = rig,
			blur = Blur.take(character),
			pose = PoseRules.straight(),
			weight = 0,
			phase = 0,
			seconds = 0,
			moving = 0,
			load = 0,
			air = 0,
		}
	end
end

-- Whether the body taken of `userId` still is theirs, and is seen.
local function isValid(userId: number, body: Body): boolean
	local rootOf = ctx.deps.rootOf
	local root = if rootOf then rootOf(userId) else nil
	local character = if root then root.Parent else nil
	return root == body.root
		and character ~= nil
		and Rig.isOf(body.rig, character)
		and isSeen(body.root, body.humanoid)
end

-- Adds up what every cart carries, from the beasts on their slots.
local function weigh()
	table.clear(cargo)
	for model, carrier in ctx.BeastView.carried() do
		local species = model:GetAttribute("Species")
		if type(species) ~= "string" or not BeastRegistry.has(species) then
			continue
		end
		local size = model:GetAttribute(CreatureView.SizeAttribute)
		local weight =
			SizeRules.weight(species, SizeRules.read(if type(size) == "string" then size else nil))
		cargo[carrier] = (cargo[carrier] or 0) + weight
	end
end

-- Looks again at what there is in the world, and lets go of the bodies that changed.
local function check()
	table.clear(treadmills)
	for _, plot in CollectionService:GetTagged(PLOT_TAG) do
		local treadmill = plot:FindFirstChild("Treadmill")
		if treadmill then
			table.insert(treadmills, treadmill)
		end
	end
	carts = CollectionService:GetTagged(CART_TAG)
	weigh()
	for userId, body in bodies do
		if not isValid(userId, body) then
			drop(userId)
		end
	end
end

-- Reads what every player does now.
local function readActs()
	table.clear(acts)
	for _, cart in carts do
		local owner = cart:GetAttribute("OwnerUserId")
		if type(owner) == "number" and cart:GetAttribute("Mode") == "out" then
			acts[owner] = "pull"
		end
	end
	for _, treadmill in treadmills do
		local runner = treadmill:GetAttribute("TrainingUserId")
		if type(runner) == "number" then
			acts[runner] = "train"
		end
	end
end

local function train(userId: number, body: Body, seconds: number)
	local effort = PoseRules.effort(speedOf(userId))
	local tired = PoseRules.tired(body.seconds)
	body.phase = PoseRules.advance(body.phase, PoseRules.runCadence(effort, tired), seconds)
	PoseRules.run(body.pose, {
		phase = body.phase,
		effort = effort,
		tired = tired,
		legs = body.rig.legs,
	})
	Blur.show(body.blur, effort)
end

local function pull(userId: number, body: Body, seconds: number)
	local velocity = body.root.AssemblyLinearVelocity
	local pace = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local load = PoseRules.load(speedOf(userId), CartRules.loadWeight(cargo[userId] or 0))
	local isWalking = pace > Config.Pull.MovingSpeed
	local ease = Config.EaseSeconds
	body.moving = toward(body.moving, if isWalking then 1 else 0, seconds, ease)
	body.load = toward(body.load, load, seconds, ease)
	body.air =
		toward(body.air, if math.abs(velocity.Y) > Config.AirSpeed then 1 else 0, seconds, ease)
	if isWalking then
		body.phase = PoseRules.advance(body.phase, PoseRules.pullCadence(pace, body.load), seconds)
	end
	PoseRules.pull(body.pose, {
		phase = body.phase,
		breath = 2 * math.pi * Config.Pull.BreathsPerSecond * body.seconds,
		moving = body.moving,
		load = body.load,
		legs = body.rig.legs,
	})
	body.pose.legs = 1 - body.air
	Blur.show(body.blur, 0)
end

local ACTS: { [Act]: (userId: number, body: Body, seconds: number) -> () } = {
	train = train,
	pull = pull,
}

-- Moves one body on by `seconds`: its pose comes while its player is at it, and goes once they are not.
local function step(userId: number, body: Body, seconds: number)
	local on = acts[userId] == body.act
	local span = if on then Config.BlendIn else -Config.BlendOut
	body.weight = math.clamp(body.weight + seconds / span, 0, 1)
	if body.weight <= 0 or body.humanoid.Health <= 0 then
		drop(userId)
		return
	end
	body.seconds += seconds
	ACTS[body.act](userId, body, seconds)
end

local function onFrame(seconds: number)
	debug.profilebegin("Poses")
	sinceCheck += seconds
	if sinceCheck >= Config.CheckSeconds then
		sinceCheck = 0
		check()
	end
	readActs()
	for userId, act in acts do
		if bodies[userId] == nil then
			take(userId, act)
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
		Rig.write(body.rig, body.pose, body.weight)
	end
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function Poses.init(context: ClientContext)
	ctx = context
end

-- Starts the loop that makes the poses and the one that writes them.
function Poses.start()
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

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.ClientModule = Poses

return controller
