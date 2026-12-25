--!strict
-- Hazards: finds out, from where the server has each player, when someone carrying a beast runs
-- into a hazard of the map, and publishes it as Bumped or, for mud, as Waded. Every frame, the step each player took
-- since the last one goes through Rules/ZoneRules against the potholes of every biome and its
-- rocks, each RockMargin wider and counted once every RockRepeatSeconds (decision D80); a jump is
-- what `deps.humanoidEvents` reports of the character's Humanoid. A step longer than the fastest
-- player walks in that frame plus Config/World.StepSlackStuds (decision D80), or the first one of
-- a new character, is a teleport, a push or a respawn and counts nothing, and so does the jump of
-- a player Movement's watch puts back (PutBack). Whether a player stands in mud is asked by
-- Movement at each of its checks, not every frame: inMud works it out from where they are then.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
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
-- each character and while it has no root. `rockAgainAt` is when each rock they walked into counts
-- again. `warned` once a scan of the session threw.
type Track = {
	lastX: number?,
	lastZ: number?,
	rockAgainAt: { [WorldLayout.Zone]: number },
	warned: boolean,
}

local SCOPE = "Hazards"

-- How long a new character may take to get its Humanoid before its jumps are left unwatched.
local HUMANOID_WAIT_SECONDS = 5
-- How fast the fastest player walks, in studs per second (decision D80).
local TOP_SPEED = MovementConfig.BaseWalkSpeed * MovementConfig.MaxFactor

local bumped: Signal<Session, TripTypes.Hazard> = Signal.new()
local waded: Signal<Session> = Signal.new()

local Hazards = {}

Hazards.name = "Hazards"

-- Fires when a player carrying a beast runs into a hazard, with the session and the hazard.
Hazards.Bumped = bumped
-- Fires when a player carrying a beast walks into a pool of mud: it takes nothing, so it is no bump.
Hazards.Waded = waded

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- The potholes (or the mud, or the rocks) of each biome and the z range they take, from `near` (the
-- plaza side) to `far`: a step or a spot wholly on one side of that range meets none of them, so
-- the beast bands between the potholes of two biomes cost no zone check.
type Corridor = { zones: { WorldLayout.Zone }, near: number, far: number }
-- What a step may walk into in each biome: its potholes, its rocks and its mud.
type StepCorridor = { kind: TripTypes.Obstacle, corridor: Corridor }
local corridors: { StepCorridor } = {}
-- The mud pools of each biome that has them (decision D80), as corridors.
local mudCorridors: { Corridor } = {}
-- Reused by inMud, so a check allocates nothing.
local probe = { x = 0, z = 0 }
-- Reused by every step, so the frame loop allocates nothing.
local stepFrom = { x = 0, z = 0 }
local stepTo = { x = 0, z = 0 }
local hits: { number } = {}
-- Every open session and where it was. No other module writes it.
local tracks: { [Session]: Track } = {}

local function isCarrying(session: Session): boolean
	return ctx.Trip.countOf(session) > 0
end

-- Whether what the player of `session` bumps into counts: they carry a beast, and no mother has their
-- camera looking back at her (spec 009, L).
local function minds(session: Session): boolean
	local guards: Context.GuardsService? = ctx.Guards -- A spec may boot without the mothers.
	return isCarrying(session) and not (guards ~= nil and guards.blinds(session))
end

-- Fires a jump for every jump of `character`'s Humanoid while `session` carries a beast.
local function watchJumps(session: Session, character: Model, trove: Packages.Trove)
	local humanoid = character:WaitForChild("Humanoid", HUMANOID_WAIT_SECONDS)
	if not (humanoid and humanoid:IsA("Humanoid")) then
		return
	end
	local stop = ctx.deps.humanoidEvents.onJumped(humanoid, function()
		if minds(session) then
			bumped:Fire(session, "jump")
		end
	end)
	trove:Add(function()
		stop()
	end)
end

-- Follows `session` until it closes: where it is, and the jumps of each of its characters.
local function follow(session: Session)
	local track: Track = { lastX = nil, lastZ = nil, rockAgainAt = {}, warned = false }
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

-- The longest step on the ground that counts as walking in a frame of `dt` seconds (D80).
local function longestStep(dt: number): number
	return TOP_SPEED * dt + WorldConfig.StepSlackStuds
end

-- Whether the step from (fromX, fromZ) to (toX, toZ), taken in a frame of `dt` seconds, is a walk:
-- not longer than longestStep(dt).
local function isWalk(fromX: number, fromZ: number, toX: number, toZ: number, dt: number): boolean
	return (toX - fromX) ^ 2 + (toZ - fromZ) ^ 2 <= longestStep(dt) ^ 2
end

-- Whether a step from `fromZ` to `toZ` is not wholly on one side of `corridor`.
local function meetsCorridor(corridor: Corridor, fromZ: number, toZ: number): boolean
	local nearSide = fromZ > corridor.near and toZ > corridor.near
	local farSide = fromZ < corridor.far and toZ < corridor.far
	return not (nearSide or farSide)
end

-- Whether walking into `rock` counts now for the player of `track`; if so, it does not again for
-- RockRepeatSeconds.
local function countsRock(track: Track, rock: WorldLayout.Zone): boolean
	local now = ctx.deps.clock()
	if now < (track.rockAgainAt[rock] or 0) then
		return false
	end
	track.rockAgainAt[rock] = now + TripConfig.RockRepeatSeconds
	return true
end

-- Fires what the step of `session` walked into this frame of `dt` seconds: each pothole, each rock and mud. Whether it counts is asked only once the step meets those of some biome.
local function checkStep(session: Session, track: Track, position: Vector3, dt: number)
	local fromX, fromZ = track.lastX, track.lastZ
	track.lastX, track.lastZ = position.X, position.Z
	if not (fromX and fromZ) or not isWalk(fromX, fromZ, position.X, position.Z, dt) then
		return
	end
	stepFrom.x, stepFrom.z, stepTo.x, stepTo.z = fromX, fromZ, position.X, position.Z
	local counts: boolean? = nil
	for _, entry in corridors do
		local kind, corridor = entry.kind, entry.corridor
		if not meetsCorridor(corridor, fromZ, position.Z) then
			continue
		end
		counts = if counts == nil then minds(session) else counts
		if not counts then
			return
		end
		for _, index in ZoneRules.entered(stepFrom, stepTo, corridor.zones, hits) do
			if kind == "mud" then
				waded:Fire(session)
			elseif kind == "pothole" or countsRock(track, corridor.zones[index]) then
				bumped:Fire(session, kind)
			end
		end
	end
end

-- Checks the step of the player of `session` this frame of `dt` seconds.
local function scanSession(session: Session, track: Track, dt: number)
	local position = ctx.Movement.positionOf(session)
	if position then
		checkStep(session, track, position, dt)
	else
		track.lastX, track.lastZ = nil, nil
	end
end

-- Counts a session whose scan threw, and warns about it once per session.
local function scanFailed(session: Session, track: Track, failure: unknown)
	Log.count(SCOPE, "scan_failed")
	if track.warned then
		return
	end
	track.warned = true
	Log.warn(SCOPE, `the scan of user {session.userId} failed: {tostring(failure)}`)
end

-- Checks the step of every followed player once per frame of `dt` seconds. A session that throws
-- is skipped and counted; the others are still scanned.
local function scan(dt: number)
	debug.profilebegin(SCOPE)
	for session, track in tracks do
		local ok, failure = pcall(scanSession, session, track, dt)
		if not ok then
			scanFailed(session, track, failure)
		end
	end
	debug.profileend()
end

-- Movement's watch put the player of `session` back: where they are now starts their next step,
-- so the jump back, which may cross potholes, is no step.
local function putBack(session: Session)
	local track = tracks[session]
	if track == nil then
		return
	end
	local position = ctx.Movement.positionOf(session)
	track.lastX = if position then position.X else nil
	track.lastZ = if position then position.Z else nil
end

-- The corridor of `zones`: they and the z range from the nearest edge to the farthest.
local function corridorOf(zones: { WorldLayout.Zone }): Corridor
	local corridor: Corridor = { zones = zones, near = -math.huge, far = math.huge }
	for _, zone in zones do
		corridor.near = math.max(corridor.near, zone.center.z + zone.size.z / 2)
		corridor.far = math.min(corridor.far, zone.center.z - zone.size.z / 2)
	end
	return corridor
end

-- Stores dependencies and works out where the potholes, the rocks and the mud of every biome are.
-- Must not yield.
function Hazards.init(context: ServerContext)
	ctx = context
	local seed = SpawnRules.seedOf(ctx.deps)
	corridors, mudCorridors = {}, {}
	for _, biome in WorldLayout.biomes() do
		local potholes = corridorOf(SpawnRules.potholes(seed, biome))
		table.insert(corridors, { kind = "pothole" :: "pothole", corridor = potholes })
		-- The character bumps before its middle gets to the rock.
		local rocks = ZoneRules.grown(SpawnRules.rocks(seed, biome), TripConfig.RockMargin)
		if #rocks > 0 then
			table.insert(corridors, { kind = "rock" :: "rock", corridor = corridorOf(rocks) })
		end
		local pools = SpawnRules.mud(seed, biome)
		if #pools > 0 then
			local mud = corridorOf(pools)
			table.insert(mudCorridors, mud)
			table.insert(corridors, { kind = "mud" :: "mud", corridor = mud })
		end
	end
end

-- Follows every session and checks their steps once per frame.
function Hazards.start()
	connections:Add(ctx.PlayerSession.observe(follow))
	connections:Add(ctx.Movement.PutBack:Connect(putBack))
	connections:Connect(ctx.deps.frame, scan)
end

-- Whether the player of `session` stands in a mud pool now, edges included (D80): false while
-- they have no character.
function Hazards.inMud(session: Session): boolean
	local position = ctx.Movement.positionOf(session)
	if position == nil then
		return false
	end
	probe.x, probe.z = position.X, position.Z
	for _, corridor in mudCorridors do
		if probe.z > corridor.near or probe.z < corridor.far then
			continue
		end
		for _, pool in corridor.zones do
			if WorldLayout.inRectangle(probe, pool.center, pool.size) then
				return true
			end
		end
	end
	return false
end

-- A hazard another module saw, such as the ram of a wild beast (conflict C9): fires Bumped for
-- `session` while it counts, as the hazards this module sees itself. The bite of a mother always does.
function Hazards.bump(session: Session, kind: TripTypes.Hazard)
	local counts = if kind == "guard" then isCarrying(session) else minds(session)
	if counts then
		bumped:Fire(session, kind)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.HazardsService = Hazards

return service
