--!strict
-- Movement: knows where each player is and owns how fast each player may walk. Under Server
-- Authority (trial D40) the server sets the speed on the character and every client predicts
-- with it; a speed a client writes for itself never reaches the server. Every CheckSeconds the
-- speed follows Rules/MovementRules from the player's Speed, what they carry and whether they
-- sprint, and whether they stand in mud (Hazards, D80); a player who trains stands still on the
-- belt (D71). Watch looks for a move no walk explains (decision D57).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Movement)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Watch = require(script.Watch)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "Movement"
local ROOT_NAME = "HumanoidRootPart"
-- The factor of a player who trains: they run on the spot (D71). No rule gives it, since the rules
-- never go below MinFactor, so the first check after getting off always writes the rules' factor.
local STANDING = 0
-- The Speed of a new player, for a context without Treadmill or a Speed that is not a number.
local NEW_PLAYER_SPEED = 0

local putBack: Signal<Session> = Signal.new()
local teleported: Signal<Session> = Signal.new()

local Movement = {}

Movement.name = "Movement"

-- Fires when the watch puts a player back where the server last saw them: that jump is no step
-- of theirs (Hazards starts their next step there).
Movement.PutBack = putBack

-- Fires after `teleport` moved the character of a session: a cart follows it there (D77).
Movement.Teleported = teleported

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- The factor each session's base speed is multiplied by. No other module writes it.
local factors: { [Session]: number } = {}
-- The sessions whose player asked to sprint. No other module writes it.
local sprinting: { [Session]: true } = {}
-- The sessions whose check threw and were warned about, so the warning is given once.
local failing: { [Session]: true } = {}
local lastCheck = 0
-- Reused by every check, so the loop allocates no pace of its own.
local pace = {
	speed = NEW_PLAYER_SPEED,
	weight = 0,
	sprinting = false,
	restless = false,
	mud = false,
}

-- Writes the speed of `session` on the character it has now, if it has one.
local function apply(session: Session)
	local character = session.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Config.BaseWalkSpeed * (factors[session] or 1)
	end
end

-- The Speed of the player of `session` from Treadmill: that of a new player without Treadmill in
-- the context, and for a Speed that is not a finite number of 0 or more (NaN compares false).
local function speedOf(session: Session, treadmill: Context.TreadmillService?): number
	local speed = if treadmill then treadmill.speedOf(session) else NEW_PLAYER_SPEED
	return if speed >= 0 and speed < math.huge then speed else NEW_PLAYER_SPEED
end

-- The walk factor the rules give the player of `session` now, who carries `load`: mud slows
-- anyone, carrying or not. Without Hazards in the context there is no mud.
local function factorOf(session: Session, load: TripTypes.Load, speed: number): number
	local hazards: Context.HazardsService? = ctx.Hazards
	pace.speed, pace.weight, pace.restless = speed, load.weight, load.restless
	pace.sprinting = sprinting[session] == true
	pace.mud = hazards ~= nil and hazards.inMud(session)
	return MovementRules.walkFactor(pace)
end

-- Gives `character` the speed of `session` now, or as soon as its Humanoid arrives, however late.
-- A new character is off the treadmill (Treadmill hears CharacterAdded after this module, D47), so
-- it walks at the factor of the rules instead of the belt's 0.
local function adopt(session: Session, character: Model, trove: Packages.Trove)
	trove:Clean()
	Watch.respawned(session, ctx.deps.clock())
	if factors[session] == STANDING then
		factors[session] =
			factorOf(session, ctx.Trip.loadOf(session), speedOf(session, ctx.Treadmill))
	end
	if character:FindFirstChildOfClass("Humanoid") then
		apply(session)
		return
	end
	trove:Connect(character.ChildAdded, function(child: Instance)
		if child:IsA("Humanoid") then
			apply(session)
		end
	end)
end

-- Follows the characters of `session`: every new one starts at the speed the session has.
local function track(session: Session)
	-- A module that heard of the session first may already have set its factor.
	factors[session] = factors[session] or 1
	session.trove:Add(function()
		factors[session] = nil
		sprinting[session] = nil
		failing[session] = nil
	end)
	Watch.track(session)
	-- What waits for the Humanoid of the current character; cleaned when the next one comes.
	local current = session.trove:Extend()
	session.trove:Connect(session.player.CharacterAdded, function(character: Model)
		adopt(session, character, current)
	end)
	local character = session.player.Character
	if character then
		adopt(session, character, current)
	end
end

-- Stops the player of `session` on the spot, writing the walk speed only when it changes. Does
-- nothing for a session that is closing, as setWalkFactor: nothing would forget the factor, and a
-- session the store ended (D68) is not frozen afresh while its player is on the way out.
local function stand(session: Session)
	if session.state == "closing" then
		return
	end
	if factors[session] ~= STANDING then
		factors[session] = STANDING
		apply(session)
	end
end

-- The speed of the player of `session` and the watch, at the check of `now`.
local function checkSession(session: Session, now: number)
	local load = ctx.Trip.loadOf(session)
	local treadmill: Context.TreadmillService? = ctx.Treadmill
	if treadmill and treadmill.isTraining(session) then
		stand(session)
	else
		local factor = factorOf(session, load, speedOf(session, treadmill))
		if factor ~= factors[session] then
			Movement.setWalkFactor(session, factor)
		end
	end
	-- Every species weighs more than 0 (Config/Validate), so weight means cargo.
	Watch.check(session, Movement.positionOf(session), load.weight > 0, now)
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

-- The loop of the module: every CheckSeconds, the speed of each player and the watch. A session
-- that throws is skipped and counted; the others are still checked.
local function check()
	local now = ctx.deps.clock()
	if now - lastCheck < Config.CheckSeconds then
		return
	end
	lastCheck = now
	debug.profilebegin(SCOPE)
	for session in factors do
		local ok, failure = pcall(checkSession, session, now)
		if not ok then
			checkFailed(session, failure)
		end
	end
	debug.profileend()
end

-- The action SprintSet: the player starts or stops sprinting. NetRouter checked that `on` is a
-- boolean and the pace of the requests.
local function sprintSet(session: Session, args: Context.ActionArgs): Context.ActionResult
	Movement.setSprint(session, args.on == true)
	return Result.ok(true)
end

-- Stores dependencies and creates state. Must not yield.
function Movement.init(context: ServerContext)
	ctx = context
	Watch.init(context, putBack)
end

-- Registers SprintSet, follows every session, the ones already open included, and starts the loop.
function Movement.start()
	lastCheck = ctx.deps.clock()
	ctx.NetRouter.handle("SprintSet", sprintSet)
	connections:Add(ctx.PlayerSession.observe(track))
	connections:Connect(ctx.deps.frame, check)
end

-- The part the character of `session` moves with, or nil while it has none.
local function rootOf(session: Session): BasePart?
	local character = session.player.Character
	local root = character and character:FindFirstChild(ROOT_NAME)
	return if root and root:IsA("BasePart") then root else nil
end

-- Where the character of `session` is, or nil while the player has no character.
function Movement.positionOf(session: Session): Vector3?
	local root = rootOf(session)
	return if root then root.Position else nil
end

-- Whether the player of `session` walked to where they are: false from a jump no walk explains until
-- the watch puts them back (D57). What a place gives to a cargo asks this first.
function Movement.hasWalked(session: Session): boolean
	local position = Movement.positionOf(session)
	return position ~= nil and Watch.explains(session, position, ctx.deps.clock())
end

-- The studs per second the player of `session` walks at now, whether they move or not: 0 on the belt.
function Movement.walkSpeedOf(session: Session): number
	return Config.BaseWalkSpeed * (factors[session] or 1)
end

-- The direction on the ground the character of `session` faces, of length 1, or nil while it has
-- none or it looks straight up or down.
function Movement.facingOf(session: Session): Vector3?
	local root = rootOf(session)
	local look = if root then root.CFrame.LookVector * Vector3.new(1, 0, 1) else Vector3.zero
	return if look.Magnitude > 0.01 then look.Unit else nil
end

-- Makes the player of `session` walk at the base speed times `factor`, on this character and on
-- the ones that follow, until the next check of the loop, which sets the factor of the rules
-- again whenever it differs (or 0 while the player trains). Throws on a factor outside the range
-- of Config/Movement: a caller that computes one out of range has a bug. Does nothing for a
-- session that is closing.
function Movement.setWalkFactor(session: Session, factor: number)
	-- Written so that NaN, which compares false with everything, is refused too.
	if not (factor >= Config.MinFactor and factor <= Config.MaxFactor) then
		error(`walk factor {factor} is outside {Config.MinFactor}..{Config.MaxFactor}`, 2)
	end
	if session.state == "closing" then
		-- The player is on the way out: nothing is left to speed up, and nothing would forget
		-- the factor afterwards.
		return
	end
	factors[session] = factor
	apply(session)
end

-- Remembers whether the player of `session` asked to sprint. Does nothing for a session that is
-- closing, which nothing would forget afterwards.
function Movement.setSprint(session: Session, on: boolean)
	if session.state == "closing" then
		return
	end
	sprinting[session] = if on then true else nil
end

-- Whether the player of `session` asked to sprint.
function Movement.isSprinting(session: Session): boolean
	return sprinting[session] == true
end

-- Moves the character of `session` to `to`, if the player has one. The watch takes the jump as
-- valid: this is the way for the server to move a player who may carry a beast.
function Movement.teleport(session: Session, to: CFrame)
	local character = session.player.Character
	if character then
		character:PivotTo(to)
		Watch.teleported(session, Movement.positionOf(session), ctx.deps.clock())
		teleported:Fire(session)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.MovementService = Movement

return service
