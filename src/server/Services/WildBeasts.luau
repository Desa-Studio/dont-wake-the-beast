--!strict
-- WildBeasts: the wild beasts that pace across the strip of a biome with `Wild` (Canyon and those
-- after it) and ram whoever carries a load (decision D80). Where each one is comes from Rules/PatrolRules and the
-- shared clock, so the server never moves them: it publishes each patrol once, on a model tagged
-- `WildBeast` that Controllers/WildBeastView draws, and a few times per second looks at who is in
-- reach. A ram goes through Hazards.bump, which owns Bumped (conflict C9).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local PatrolRules = require(ReplicatedStorage.Shared.Rules.PatrolRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext
type Session = Context.Session

-- One wild beast: its patrol, and how far ahead of the clock it is.
type Patrol = { center: WorldLayout.Point, config: Biomes.WildConfig, phase: number }

local SCOPE = "WildBeasts"
local TAG = "WildBeast"
local FOLDER_NAME = "WildBeasts"
-- The part that places a wild beast in the world for streaming; nobody sees it.
local BODY_SIZE = Vector3.new(4, 4, 4)

local WildBeasts = {}

WildBeasts.name = "WildBeasts"

local ctx: ServerContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local patrols: { Patrol } = {}
-- Every open session and when a wild beast may ram its player again. No other module writes it.
local ramAgainAt: { [Session]: number } = {}
-- The sessions whose check threw and were warned about, so the warning is given once.
local failing: { [Session]: true } = {}
local lastCheck = 0
-- Reused by every check, so the loop allocates no point of its own for the player.
local here = { x = 0, z = 0 }

-- The model of `patrol`, named `name`: what a client needs to draw it, on an anchored part that
-- nothing bumps into, hits or touches. It streams in and out whole.
local function buildModel(patrol: Patrol, name: string, parent: Instance)
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.CanCollide = false
	body.CanTouch = false
	body.CanQuery = false
	body.Transparency = 1
	body.Size = BODY_SIZE
	body.Position = Vector3.new(patrol.center.x, BODY_SIZE.Y / 2, patrol.center.z)
	body.Parent = model
	model.PrimaryPart = body
	model:SetAttribute("Species", patrol.config.Species)
	model:SetAttribute("CenterX", patrol.center.x)
	model:SetAttribute("CenterZ", patrol.center.z)
	model:SetAttribute("Length", patrol.config.Length)
	model:SetAttribute("Seconds", patrol.config.Seconds)
	model:SetAttribute("Phase", patrol.phase)
	CollectionService:AddTag(model, TAG)
	model.Parent = parent
end

-- The time the clients place the wild beasts by (decision D53).
local function sharedNow(): number
	local serverTime = ctx.deps.serverTime
	return if serverTime then serverTime() else ctx.deps.clock()
end

-- Whether any wild beast reaches `position` at `at`, in shared time.
local function isInReach(position: Vector3, at: number): boolean
	here.x, here.z = position.X, position.Z
	for _, patrol in patrols do
		local config = patrol.config
		-- They only move along x: far from a patrol along z, there is nothing to work out.
		if math.abs(patrol.center.z - here.z) > TripConfig.RamReach then
			continue
		end
		local beast =
			PatrolRules.positionAt(patrol.center, config.Length, config.Seconds, patrol.phase, at)
		if PatrolRules.inReach(beast, here, TripConfig.RamReach) then
			return true
		end
	end
	return false
end

-- Rams the player of `session` when they carry a load within reach and none rammed them in the
-- last RamCooldownSeconds.
local function checkOne(session: Session, now: number)
	if now < ramAgainAt[session] or ctx.Trip.countOf(session) == 0 then
		return
	end
	local position = ctx.Movement.positionOf(session)
	if position and isInReach(position, sharedNow()) then
		ramAgainAt[session] = now + TripConfig.RamCooldownSeconds
		ctx.Hazards.bump(session, "ram")
	end
end

-- Counts a session whose check threw, and warns about it once per session.
local function checkFailed(session: Session, failure: unknown)
	Log.count(SCOPE, "check_failed")
	if failing[session] then
		return
	end
	failing[session] = true
	Log.warn(SCOPE, `the check of user {session.userId} failed: {tostring(failure)}`)
end

-- The one loop of the module, every CheckSeconds. A session that throws is counted and the
-- others go on.
local function check()
	local now = ctx.deps.clock()
	if now - lastCheck < MovementConfig.CheckSeconds then
		return
	end
	lastCheck = now
	debug.profilebegin(SCOPE)
	for session in ramAgainAt do
		local ok, problem = pcall(checkOne, session, now)
		if not ok then
			checkFailed(session, problem)
		end
	end
	debug.profileend()
end

-- Follows `session` until it closes.
local function follow(session: Session)
	ramAgainAt[session] = 0
	session.trove:Add(function()
		ramAgainAt[session] = nil
		failing[session] = nil
	end)
end

-- Stores dependencies and works out the patrols of every biome from the seed. Must not yield.
function WildBeasts.init(context: ServerContext)
	ctx = context
	patrols = {}
	local seed = SpawnRules.seedOf(ctx.deps)
	for _, biome in WorldLayout.biomes() do
		local config = Biomes[biome].Wild
		if config == nil then
			continue
		end
		for index, center in SpawnRules.patrols(seed, biome) do
			-- Spread over the way there and back, so they do not run side by side.
			local phase = (index - 1) / config.Count
			table.insert(patrols, { center = center, config = config, phase = phase })
		end
	end
end

-- Publishes the patrols and starts the loop. In a world without wild beasts there is neither.
function WildBeasts.start()
	if #patrols == 0 then
		return
	end
	local root = ctx.deps.worldRoot
	if root then
		local folder: Folder = connections:Add(Instance.new("Folder"))
		folder.Name = FOLDER_NAME
		folder.Parent = root
		for index, patrol in patrols do
			buildModel(patrol, `WildBeast{index}`, folder)
		end
	end
	lastCheck = ctx.deps.clock()
	connections:Add(ctx.PlayerSession.observe(follow))
	connections:Connect(ctx.deps.frame, check)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.WildBeastsService = WildBeasts

return service
