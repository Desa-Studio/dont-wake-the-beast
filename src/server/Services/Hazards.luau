--!strict
-- Hazards: finds out, from where the server has each player, when someone carrying a beast runs
-- into a hazard of the map, and publishes it as Bumped. Every frame, the step each player took
-- since the last one goes through Rules/ZoneRules against the potholes of Meadow; a jump is a
-- Humanoid entering the Jumping state. A step longer than Config/World.MaxStepStuds, or the
-- first one of a new character, is a teleport or a respawn and counts nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

-- Where a followed player was on the last frame, on the ground; nil before the first frame of
-- each character and while it has no root.
type Track = { lastX: number?, lastZ: number? }

-- How long a new character may take to get its Humanoid before its jumps are left unwatched.
local HUMANOID_WAIT_SECONDS = 5

local bumped: Signal<Session, TripTypes.Hazard> = Signal.new()

local Hazards = {}

Hazards.name = "Hazards"

-- Fires when a player carrying a beast runs into a hazard, with the session and the hazard.
Hazards.Bumped = bumped

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local potholes: { WorldLayout.Zone } = {}
-- The z range the potholes take: a step wholly on one side of it meets none.
local corridorNear, corridorFar = 0, 0
-- Reused by every step, so the frame loop allocates nothing.
local stepFrom = { x = 0, z = 0 }
local stepTo = { x = 0, z = 0 }
local hits: { number } = {}
-- Every open session and where it was. No other module writes it.
local tracks: { [Session]: Track } = {}

local function isCarrying(session: Session): boolean
	return #ctx.Trip.cargoOf(session) > 0
end

-- Fires a jump for every Jumping state of `character`'s Humanoid while `session` carries a beast.
local function watchJumps(session: Session, character: Model, trove: Packages.Trove)
	local humanoid = character:WaitForChild("Humanoid", HUMANOID_WAIT_SECONDS)
	if not (humanoid and humanoid:IsA("Humanoid")) then
		return
	end
	trove:Connect(
		humanoid.StateChanged,
		function(_old: Enum.HumanoidStateType, new: Enum.HumanoidStateType)
			if new == Enum.HumanoidStateType.Jumping and isCarrying(session) then
				bumped:Fire(session, "jump")
			end
		end
	)
end

-- Follows `session` until it closes: where it is, and the jumps of each of its characters.
local function follow(session: Session)
	local track: Track = { lastX = nil, lastZ = nil }
	tracks[session] = track
	session.trove:Add(function()
		tracks[session] = nil
	end)
	-- What watches the current character; cleaned when the next one comes.
	local current = session.trove:Extend()
	local function adopt(character: Model)
		current:Clean()
		-- A new character appears wherever it spawns: that is no step.
		track.lastX, track.lastZ = nil, nil
		-- A character can arrive before its Humanoid does: the wait gets its own thread.
		current:Add(task.spawn(watchJumps, session, character, current))
	end
	session.trove:Connect(session.player.CharacterAdded, adopt)
	local character = session.player.Character
	if character then
		adopt(character)
	end
end

-- Whether the step from (fromX, fromZ) to (toX, toZ) is a walk that could meet a pothole: not
-- longer than MaxStepStuds and not wholly on one side of the corridor.
local function mayMeetPothole(fromX: number, fromZ: number, toX: number, toZ: number): boolean
	if (toX - fromX) ^ 2 + (toZ - fromZ) ^ 2 > WorldConfig.MaxStepStuds ^ 2 then
		return false
	end
	local nearSide = fromZ > corridorNear and toZ > corridorNear
	local farSide = fromZ < corridorFar and toZ < corridorFar
	return not (nearSide or farSide)
end

-- Fires a pothole for every pothole the step of `session` walked into this frame.
local function checkStep(session: Session, track: Track, position: Vector3)
	local fromX, fromZ = track.lastX, track.lastZ
	track.lastX, track.lastZ = position.X, position.Z
	if not (fromX and fromZ) or not mayMeetPothole(fromX, fromZ, position.X, position.Z) then
		return
	end
	if not isCarrying(session) then
		return
	end
	stepFrom.x, stepFrom.z, stepTo.x, stepTo.z = fromX, fromZ, position.X, position.Z
	for _ in ZoneRules.entered(stepFrom, stepTo, potholes, hits) do
		bumped:Fire(session, "pothole")
	end
end

-- Checks the step of every followed player once per frame.
local function scan()
	debug.profilebegin("Hazards")
	for session, track in tracks do
		local position = ctx.Movement.positionOf(session)
		if position then
			checkStep(session, track, position)
		else
			track.lastX, track.lastZ = nil, nil
		end
	end
	debug.profileend()
end

-- Stores dependencies and works out where the potholes are. Must not yield.
function Hazards.init(context: ServerContext)
	ctx = context
	potholes = SpawnRules.potholes(SpawnRules.seedOf(ctx.deps), "Meadow")
	corridorNear, corridorFar = -math.huge, math.huge
	for _, zone in potholes do
		corridorNear = math.max(corridorNear, zone.center.z + zone.size.z / 2)
		corridorFar = math.min(corridorFar, zone.center.z - zone.size.z / 2)
	end
end

-- Follows every session and checks their steps once per frame.
function Hazards.start()
	connections:Add(ctx.PlayerSession.observe(follow))
	connections:Connect(ctx.deps.frame, scan)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.HazardsService = Hazards

return service
