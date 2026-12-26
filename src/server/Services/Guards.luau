--!strict
-- Guards: the mother of a Rare or better may wake up behind who takes it and run after them, and after
-- nobody else, to a gate (spec 009, L); who she never catches is paid. Rules/GuardRules says how. The server moves a
-- part nobody sees, tagged `Guard`, which Controllers/GuardView draws; a bite goes through Hazards.bump and
-- takes sleep, never the beast. Off unless Config/Guards, or `deps.guards`, says so; and the team may turn her off,
-- or have her come less, with the game running (Switches).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Guards)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local GuardRules = require(ReplicatedStorage.Shared.Rules.GuardRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local PatrolRules = require(ReplicatedStorage.Shared.Rules.PatrolRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type ServerContext = Context.ServerContext
type Session = Context.Session

-- One guard after a player, for the beast with that id: where the rules have her, and the part that says it to the clients.
-- `goneAt` is when she disappears, once she went back to sleep, and `coins` what getting away clean pays.
type Chase = {
	read beastId: string,
	read guard: GuardRules.Guard,
	read model: Model,
	read body: BasePart,
	read biome: string,
	read coins: number,
	-- Whether she is the first one the player meets, and whether she takes nothing, as that one.
	read isFirst: boolean,
	read isKind: boolean,
	read mother: Beast.Mother?, -- What the goal that sent the player to her says of her.
	-- Where the player took her beast, and for how long she still waits there for them.
	read from: WorldLayout.Point,
	patience: number,
	goneAt: number?,
}

local SCOPE = "Guards"
local TAG = "Guard"
local BODY_SIZE = Vector3.new(4, 4, 4)

local ended: Packages.Signal<Session, TripTypes.GuardEnd, string, boolean> = Signal.new()

local Guards = {}

Guards.name = "Guards"

-- Fires when a chase ends with its player still there, with how it went.
Guards.Ended = ended

local ctx: ServerContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local chases: { [Session]: Chase } = {}
local folder: Folder? = nil
local lastCheck = 0
-- What is solid in each biome, worked out the first time a mother gets up there.
local solids: { [string]: { WorldLayout.Zone } } = {}
-- How often a mother comes, as the game does.
local chance = 0
local rng = Random.new()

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

-- Whether it is night for `mother`: the beasts sleep deep, and their mothers too, but for the one that a goal promises.
local function isNight(mother: Beast.Mother?): boolean
	local night: Context.NightService? = ctx.Night
	return mother ~= "Real" and night ~= nil and night.isAsleep()
end

-- How often a mother comes now, 0 for never.
local function chanceNow(): number
	local switches: Context.SwitchesService? = ctx.Switches
	local values = if switches then switches.values() else nil
	if values == nil then
		return chance
	end
	return if values.mother then values.motherChance or chance else 0
end

-- The Speed of the player of `session`.
local function speedOf(session: Session): number
	local treadmill: Context.TreadmillService? = ctx.Treadmill
	return if treadmill then treadmill.speedOf(session) else 0
end

-- Whether a mother ran after the player of `session` already.
local function hasMet(session: Session): boolean
	local profile = session.profile
	return profile ~= nil and profile.metMom == true
end

-- What nobody walks through in `biome`.
local function solidsOf(biome: string): { WorldLayout.Zone }
	local known = solids[biome] or SpawnRules.solids(SpawnRules.seedOf(ctx.deps), biome)
	solids[biome] = known
	return known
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
	local isFirst = not hasMet(session)
	local isKind = isFirst or beast.mother == "Kind"
	local entry = { species = beast.species, mutation = beast.mutation, size = beast.size }
	local chase: Chase = {
		beastId = beast.id,
		guard = GuardRules.wake(player, biome, ctx.deps.clock(), pace, isKind, solidsOf(biome)),
		model = model,
		body = body,
		biome = biome,
		coins = GuardRules.coins(entry),
		isFirst = isFirst,
		isKind = isKind,
		mother = beast.mother,
		from = player,
		patience = if isKind or beast.mother then Config.WaitSeconds else 0,
		goneAt = nil,
	}
	-- The last one may still be going back to sleep.
	forget(session)
	chases[session] = chase
	place(chase)
	CollectionService:AddTag(model, TAG)
	model.Parent = folder
	tell(session, if isKind then "first" else "woke")
end

-- Whether a mother may get up now behind the player of `session`: they come these days, nobody is after them
-- already, it is not night and they did the tutorial, which asks for a Rare itself.
local function mayWake(session: Session, mother: Beast.Mother?): boolean
	local profile, chase = session.profile, chases[session]
	return chanceNow() > 0
		and (chase == nil or chase.goneAt ~= nil)
		and not isNight(mother)
		and profile ~= nil
		and profile.tutorialStep >= TutorialRules.STEPS
end

-- Whether the player of `session`, who is at `player`, has an easy way home with every beast they carry, as
-- asleep as each one is now.
local function hasRoom(session: Session, player: WorldLayout.Point): boolean
	local plot = ctx.World.plotOf(session)
	if plot == nil then
		return false
	end
	local home = WorldLayout.plot(plot).delivery.center
	local distance = math.sqrt((player.x - home.x) ^ 2 + (player.z - home.z) ^ 2)
	local speed, weight = speedOf(session), ctx.Trip.loadOf(session).weight
	local serverTime, softGrip = ctx.deps.serverTime, ctx.Upgrades.effect(session, "SoftGrip")
	-- The bars go by the clock the clients share.
	local now = if serverTime then serverTime() else ctx.deps.clock()
	for _, bar in ctx.Trip.metersOf(session) do
		local way: GuardRules.Way = {
			speed = speed,
			sleep = SleepRules.meterAt(bar, now),
			weight = weight,
			drain = SleepRules.rateFor(BeastRegistry.get(bar.species).sleepDrain, softGrip),
			distance = distance,
		}
		if not GuardRules.hasRoom(way) then
			return false
		end
	end
	return true
end

-- The player of `session` took `beastId`: its mother may get up, if it is one that has her and the way home
-- is easy with all they carry. Of one laid for them, only if it says so, and then always: the first trip where a beast
-- may wake up is hard enough.
local function onLoaded(session: Session, beastId: string)
	local beast, position = ctx.Beasts.get(beastId), ctx.Movement.positionOf(session)
	local isLeft = beast ~= nil and beast.laidFor ~= nil and beast.mother == nil
	if beast == nil or isLeft or position == nil or not mayWake(session, beast.mother) then
		return
	end
	local biome: string? = WorldLayout.biomeAt(position.Z)
	local species, player = BeastRegistry.get(beast.species), { x = position.X, z = position.Z }
	local minds = GuardRules.wakes(species.rarity) and hasRoom(session, player)
	if
		biome
		and minds
		and (
			beast.mother ~= nil
			or GuardRules.comes(biome, hasMet(session), rng:NextNumber(), chanceNow())
		)
	then
		wake(session, beast, biome, player)
	end
end

-- The pace of the guard after the player of `session` with what they carry now.
local function paceOf(session: Session, chase: Chase): number
	return GuardRules.speedFor(speedOf(session), ctx.Trip.loadOf(session).weight, chase.isKind)
end

-- Pays the player of `session`, who got away clean from `chase`, and tells them.
local function reward(session: Session, chase: Chase)
	local paid = ctx.Wallet.change(session, chase.coins, "mother")
	tell(session, "outran", if paid.ok then chase.coins else 0)
end

-- Whether the player of `session` still has `beastId`.
local function isCarried(session: Session, beastId: string): boolean
	return table.find(ctx.Trip.cargoOf(session), beastId) ~= nil
end

-- She catches the player of `session`. A kind one takes nothing: they feel it and learn.
local function bite(session: Session, chase: Chase)
	if chase.isKind then
		local notice: TripTypes.Notice = { kind = "bump", hazard = "guard" }
		ctx.deps.net.sendNotice(session.player, notice)
	else
		ctx.Hazards.bump(session, "guard")
	end
end

-- Remembers that the player of `session` met a mother, if `guard` got to run after them.
local function meet(session: Session, guard: GuardRules.Guard)
	local profile = session.profile
	if profile and guard.ran > 0 then
		profile.metMom = true
	end
end

-- Whether the guard of `chase`, who is up, waits `seconds` more for a player who stands at `here` since they took it.
local function waits(chase: Chase, here: WorldLayout.Point, now: number, seconds: number): boolean
	local guard = chase.guard
	if chase.patience <= 0 or guard.state ~= "Rise" then
		return false
	elseif not PatrolRules.inReach(chase.from, here, Config.WaitStuds) then
		chase.patience = 0
		return false
	end
	local isUp = now >= guard.stateEndsAt
	if isUp then
		chase.patience -= seconds
		GuardRules.hold(guard, seconds)
	end
	return isUp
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
		GuardRules.hold(guard, seconds)
		return
	end
	local position, isClean = ctx.Movement.positionOf(session), false
	local isOver = isNight(chase.mother) or chanceNow() <= 0
	if position == nil or isOver or not isCarried(session, chase.beastId) then
		guard.state = "Leave"
	else
		local here = { x = position.X, z = position.Z }
		if waits(chase, here, now, seconds) then
			return
		elseif GuardRules.step(guard, here, paceOf(session, chase), now, seconds) == "bite" then
			bite(session, chase)
		elseif guard.state == "Leave" and GuardRules.isClean(guard, chase.mother ~= nil) then
			isClean = true
			reward(session, chase)
		end
	end
	if guard.state == "Leave" then
		chase.goneAt = now + Config.LeaveSeconds
		meet(session, guard)
		local how: TripTypes.GuardEnd = if guard.bites > 0
			then "Caught"
			elseif isClean then "Outran"
			else "Gone"
		ended:Fire(session, how, chase.biome, chase.isFirst)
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

-- Whether the camera of the player of `session` looks back at a mother who gets up, or did until now.
function Guards.blinds(session: Session): boolean
	local chase = chases[session]
	return chase ~= nil and chase.goneAt == nil and chase.guard.ran < Config.BlindSeconds
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.GuardsService = Guards

return service
