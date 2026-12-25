--!strict
-- Strides: where each player who may calm stood in the last frame and whether they are on the move, for Calm:
-- nobody calms on the move (spec 005). Distances are on the ground: jumping in place is not moving.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Trip)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

-- Where a player was in the last frame, and when they last were on the move.
type Step = { position: Vector3, at: number, movedAt: number }

local Strides = {}

local ctx: Context.ServerContext
-- The last step of each session that is followed. No other module writes it.
local steps: { [Session]: Step } = {}

-- Stores the context. Must not yield.
function Strides.init(context: Context.ServerContext)
	ctx = context
end

-- How far `a` is from `b` on the ground.
function Strides.distance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Whether the player of `session` is farther than `studs` from `place`, or nowhere.
function Strides.isAway(session: Session, place: Vector3, studs: number): boolean
	local position = ctx.Movement.positionOf(session)
	return position == nil or Strides.distance(position, place) > studs
end

-- Looks at whether the player of `session` goes faster than CalmRestSpeed at `now`.
function Strides.follow(session: Session, now: number)
	local position, last = ctx.Movement.positionOf(session), steps[session]
	if position == nil then
		steps[session] = nil
	elseif last == nil then
		steps[session] = { position = position, at = now, movedAt = -math.huge }
	elseif now > last.at then
		local studs = Strides.distance(position, last.position)
		if studs > Config.CalmRestSpeed * (now - last.at) then
			last.movedAt = now
		end
		last.position, last.at = position, now
	end
end

-- Whether the player of `session` is on the move. A frame in which the engine did not move them is no rest.
function Strides.isMoving(session: Session, now: number): boolean
	local step = steps[session]
	return step ~= nil and now - step.movedAt < Config.CalmRestSeconds
end

-- Where the player of `session` was in the last frame, nil without a character.
function Strides.lastPlace(session: Session): Vector3?
	local step = steps[session]
	return if step then step.position else nil
end

-- Forgets a session that is closing.
function Strides.forget(session: Session)
	steps[session] = nil
end

return Strides
