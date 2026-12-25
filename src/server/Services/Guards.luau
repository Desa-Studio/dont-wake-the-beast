--!strict
-- Guards: the mother of a Rare or better may wake up behind who takes it and run after them, and after
-- nobody else, to a gate (spec 009, L); who she never catches is paid. Rules/GuardRules says how. The server moves a
-- part nobody sees, tagged `Guard`, which Controllers/GuardView draws; a bite goes through Hazards.bump and
-- takes sleep, never the beast. Off unless Config/Guards, or `deps.guards`, says so.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Guards)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local GuardRules = require(ReplicatedStorage.Shared.Rules.GuardRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type ServerContext = Context.ServerContext
type Session = Context.Session

-- One guard after a player: where the rules have her, and the part that says it to the clients.
-- `goneAt` is when she disappears, once she went back to sleep, and `coins` what getting away clean pays.
type Chase = {
	read guard: GuardRules.Guard,
	read model: Model,
	read body: BasePart,
	read coins: number,
	goneAt: number?,
}

local SCOPE = "Guards"
local TAG = "Guard"
local BODY_SIZE = Vector3.new(4, 4, 4)

local Guards = {}

Guards.name = "Guards"

local ctx: ServerContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local chases: { [Session]: Chase } = {}
local folder: Folder? = nil
local lastCheck = 0
-- How often a mother comes, and the beasts of the world whose mother came or did not already: to drop one
-- and take it again wakes nobody.
local chance = 0
local rng = Random.new()
local asked: { [string]: true } = {}

local function tell(session: Session, event: TripTypes.GuardEvent, coins: number?)
	local notice: TripTypes.Notice = { kind = "guard", event = event, coins = coins }
	ctx.deps.net.sendNotice(session.player, notice)
end

local function place(chase: Chase)
	local at = chase.guard.at
	chase.body.Position = Vector3.new(at.x, BODY_SIZE.Y / 2, at.z)
	chase.model:SetAttribute("State", chase.guard.state)
end

-- The model of a guard of `species` that runs after the player with `userId`.
local function buildModel(species: string, userId: number): (Model, BasePart)
	local model, body = Instance.new("Model"), Instance.new("Part")
	model.Name = TAG
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	body.Name = "Body"
	body.Anchored = true
	body.CanCollide = false
	body.CanTouch = false
	body.CanQuery = false
	body.Transparency = 1
	body.Size = BODY_SIZE
	body.Parent = model
	model.PrimaryPart = body
	model:SetAttribute("Species", species)
	model:SetAttribute("Prey", userId)
	return model, body
end

local function forget(session: Session)
	local chase = chases[session]
	if chase then
		chases[session] = nil
		chase.model:Destroy()
	end
end

-- Whether it is night: the beasts sleep deep, and their mothers too.
local function isNight(): boolean
	local night: Context.NightService? = ctx.Night
	return night ~= nil and night.isAsleep()
end

-- The Speed of the player of `session`.
local function speedOf(session: Session): number
	local treadmill: Context.TreadmillService? = ctx.Treadmill
	return if treadmill then treadmill.speedOf(session) else 0
end

-- Whether the mother of `beastId` comes. It is asked once for each beast.
local function comes(beastId: string): boolean
	for id in asked do
		if ctx.Beasts.get(id) == nil then
			asked[id] = nil
		end
	end
	if asked[beastId] then
		return false
	end
	asked[beastId] = true
	return rng:NextNumber() < chance
end

-- Has the mother of `beast` get up in `biome` behind the player of `session`, who is at `player`.
local function wake(session: Session, beast: Beast.Record, biome: string, player: WorldLayout.Point)
	local model, body = buildModel(beast.species, session.userId)
	local pace = MovementRules.walkFactor({
		speed = speedOf(session),
		weight = ctx.Trip.loadOf(session).weight,
		sprinting = false,
		restless = false,
	}) * MovementConfig.BaseWalkSpeed
	local coins = GuardRules.coins({
		species = beast.species,
		mutation = beast.mutation,
		size = beast.size,
	})
	local chase: Chase = {
		guard = GuardRules.wake(player, biome, ctx.deps.clock(), pace),
		model = model,
		body = body,
		coins = coins,
		goneAt = nil,
	}
	-- The last one may still be going back to sleep.
	forget(session)
	chases[session] = chase
	place(chase)
	CollectionService:AddTag(model, TAG)
	model.Parent = folder
	tell(session, "woke")
end

-- Whether a mother may get up now behind the player of `session`: nobody is after them already, it is not
-- night and they did the tutorial, which asks for a Rare itself.
local function mayWake(session: Session): boolean
	local profile, chase = session.profile, chases[session]
	return (chase == nil or chase.goneAt ~= nil)
		and not isNight()
		and profile ~= nil
		and profile.tutorialStep >= TutorialRules.STEPS
end

-- Whether the player of `session`, who is at `player`, has an easy way home with that `species`.
local function hasRoom(session: Session, species: Beast.Species, player: WorldLayout.Point): boolean
	local plot = ctx.World.plotOf(session)
	if plot == nil then
		return false
	end
	local home = WorldLayout.plot(plot).delivery.center
	return GuardRules.hasRoom({
		speed = speedOf(session),
		weight = ctx.Trip.loadOf(session).weight,
		drain = SleepRules.rateFor(species.sleepDrain, ctx.Upgrades.effect(session, "SoftGrip")),
		distance = math.sqrt((player.x - home.x) ^ 2 + (player.z - home.z) ^ 2),
	})
end

-- The player of `session` took `beastId`: its mother may get up, if it is one that has her and the way home
-- is easy.
local function onLoaded(session: Session, beastId: string)
	local beast, position = ctx.Beasts.get(beastId), ctx.Movement.positionOf(session)
	if beast == nil or position == nil or not mayWake(session) then
		return
	end
	local biome: string? = WorldLayout.biomeAt(position.Z)
	local species, player = BeastRegistry.get(beast.species), { x = position.X, z = position.Z }
	local minds = GuardRules.wakes(species.rarity) and hasRoom(session, species, player)
	if biome and minds and comes(beastId) then
		wake(session, beast, biome, player)
	end
end

-- The pace of the guard after the player of `session` with what they carry now.
local function paceOf(session: Session): number
	return GuardRules.speedFor(speedOf(session), ctx.Trip.loadOf(session).weight)
end

-- Pays the player of `session`, who got away clean from `chase`, and tells them.
local function reward(session: Session, chase: Chase)
	local paid = ctx.Wallet.change(session, chase.coins, "mother")
	tell(session, "outran", if paid.ok then chase.coins else 0)
end

-- Moves the guard after the player of `session` on by `seconds`, up to `now`.
local function checkOne(session: Session, chase: Chase, now: number, seconds: number)
	local guard = chase.guard
	if chase.goneAt then
		if now >= chase.goneAt then
			forget(session)
		end
		return
	elseif ctx.Trip.isEscaping(session) then
		-- She waits: a bite would take nothing and would be one less.
		return
	end
	local position = ctx.Movement.positionOf(session)
	if position == nil or isNight() or ctx.Trip.countOf(session) == 0 then
		guard.state = "Leave"
	else
		local here = { x = position.X, z = position.Z }
		if GuardRules.step(guard, here, paceOf(session), now, seconds) == "bite" then
			ctx.Hazards.bump(session, "guard")
		elseif guard.state == "Leave" and GuardRules.isClean(guard) then
			reward(session, chase)
		end
	end
	if guard.state == "Leave" then
		chase.goneAt = now + Config.LeaveSeconds
	end
	place(chase)
end

-- The one loop of the module, every CheckSeconds. A guard whose check throws goes away, and the others
-- go on.
local function check()
	local now = ctx.deps.clock()
	local seconds = now - lastCheck
	if seconds < Config.CheckSeconds then
		return
	end
	lastCheck = now
	debug.profilebegin(SCOPE)
	for session, chase in chases do
		local ok, problem = pcall(checkOne, session, chase, now, seconds)
		if not ok then
			Log.count(SCOPE, "check_failed")
			Log.warn(SCOPE, `the guard of user {session.userId} failed: {tostring(problem)}`)
			forget(session)
		end
	end
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function Guards.init(context: ServerContext)
	ctx = context
end

-- Follows what the players take, where guards are on.
function Guards.start()
	local root, wanted = ctx.deps.worldRoot, ctx.deps.guards
	chance = wanted or (if Config.Enabled then Config.Chance else 0)
	if root == nil or chance <= 0 then
		return
	end
	rng = Random.new(SpawnRules.seedOf(ctx.deps))
	local made: Folder = connections:Add(Instance.new("Folder"))
	made.Name = SCOPE
	made.Parent = root
	folder = made
	lastCheck = ctx.deps.clock()
	connections:Add(ctx.PlayerSession.observe(function(session: Session)
		session.trove:Add(function()
			forget(session)
		end)
	end))
	connections:Connect(ctx.Trip.BeastLoaded, onLoaded)
	connections:Connect(ctx.deps.frame, check)
end

-- Whether a mother runs after the player of `session` now, or is getting up to.
function Guards.isAfter(session: Session): boolean
	local chase = chases[session]
	return chase ~= nil and chase.goneAt == nil
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.GuardsService = Guards

return service
