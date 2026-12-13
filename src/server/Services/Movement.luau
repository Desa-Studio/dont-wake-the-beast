--!strict
-- Movement: knows where each player is and owns how fast each player may walk. Under Server
-- Authority (trial D40) the server sets the speed on the character and every client predicts
-- with it; a speed a client writes for itself never reaches the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Movement)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext
type Session = Context.Session

local ROOT_NAME = "HumanoidRootPart"
-- How long a new character may take to get its Humanoid before the speed is left as it came.
local HUMANOID_WAIT_SECONDS = 5

local Movement = {}

Movement.name = "Movement"

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- The factor each session's base speed is multiplied by. No other module writes it.
local factors: { [Session]: number } = {}
-- The sessions whose player asked to sprint. No other module writes it.
local sprinting: { [Session]: true } = {}

-- Writes the speed of `session` on the character it has now, if it has one.
local function apply(session: Session)
	local character = session.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Config.BaseWalkSpeed * (factors[session] or 1)
	end
end

-- Follows the characters of `session`: every new one starts at the speed the session has.
local function track(session: Session)
	-- A module that heard of the session first may already have set its factor.
	factors[session] = factors[session] or 1
	session.trove:Add(function()
		factors[session] = nil
		sprinting[session] = nil
	end)
	session.trove:Connect(session.player.CharacterAdded, function(character: Model)
		-- A character can arrive before its Humanoid does.
		character:WaitForChild("Humanoid", HUMANOID_WAIT_SECONDS)
		apply(session)
	end)
	apply(session)
end

-- Stores dependencies and creates state. Must not yield.
function Movement.init(context: ServerContext)
	ctx = context
end

-- Follows every session, the ones already open included.
function Movement.start()
	connections:Add(ctx.PlayerSession.observe(track))
end

-- Where the character of `session` is, or nil while the player has no character.
function Movement.positionOf(session: Session): Vector3?
	local character = session.player.Character
	local root = character and character:FindFirstChild(ROOT_NAME)
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Makes the player of `session` walk at the base speed times `factor`, on this character and on
-- the ones that follow. Throws on a factor outside the range of Config/Movement: a caller that
-- computes one out of range has a bug. Does nothing for a session that is closing.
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

-- Moves the character of `session` to `to`, if the player has one.
function Movement.teleport(session: Session, to: CFrame)
	local character = session.player.Character
	if character then
		character:PivotTo(to)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.MovementService = Movement

return service
