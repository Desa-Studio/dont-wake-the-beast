--!strict
-- Golden: the golden beast that waits, after the last step of the tutorial, for who has just done it (spec 013).
-- Nothing of it is saved: what the player has says whether it still waits (Rules/TutorialRules.awaitsGolden), and
-- this module, how many they lost and for how long they went without going for it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)
local Laid = require(script.Parent.Laid)

type Session = Context.Session

-- Who came this much nearer to it since the last look, in studs, goes for it, and for so many seconds more.
local STEP_STUDS = 1
local GOING_SECONDS = 3

-- Of a player it waits for: since when nobody has it, the ids of those they took, how far from it they were at the
-- last look and when they last came nearer.
type Wait = { since: number, read taken: { string }, gap: number, goingAt: number }

local Golden = {}

local ctx: Context.ServerContext
-- No other module writes it.
local waits: { [Session]: Wait } = {}

-- Stores dependencies. Must not yield.
function Golden.init(context: Context.ServerContext)
	ctx = context
end

-- Whether the player of `session` is near theirs or on the way to it at `now`: it does not go away in front of them.
local function isGoing(session: Session, wait: Wait, now: number): boolean
	local at, here = Laid.placeOf(session), ctx.Movement.positionOf(session)
	if at == nil or here == nil then
		return false
	end
	local gap = ((here - at) * Vector3.new(1, 0, 1)).Magnitude
	if gap <= wait.gap - STEP_STUDS then
		wait.goingAt = now
	end
	wait.gap = gap
	return gap <= Config.GoldenNear or now - wait.goingAt < GOING_SECONDS
end

-- What the player of `session`, who did every step, is still asked for: to go for it or, with `isLoaded`, to bring
-- home what they carry; nil once it does not wait for them.
function Golden.goalOf(
	session: Session,
	profile: Profile.Profile,
	isLoaded: boolean
): Tutorial.Goal?
	local now, cargo = ctx.deps.clock(), ctx.Trip.cargoOf(session)
	local wait: Wait = waits[session]
		or { since = now, taken = {}, gap = math.huge, goingAt = -math.huge }
	local lost, hasIt = 0, Laid.isTaken(session)
	for _, beastId in wait.taken do
		local isHeld = table.find(cargo, beastId) ~= nil
		hasIt = hasIt or isHeld
		lost += if isHeld then 0 else 1
	end
	if hasIt then
		-- Who loses it has the next one for as long as the first.
		wait.since = now
	end
	local isWaiting = TutorialRules.awaitsGolden({
		beasts = #ctx.Pen.entriesOf(session),
		-- Only as they come: who is here with it may collect a goal, and it does not go away for that.
		goalsDone = if waits[session] then 0 else profile.goalsDone,
		rebirths = ctx.Rebirth.rebirthsOf(session),
		collection = profile.collection,
		lost = lost,
		waited = if isGoing(session, wait, now) then 0 else now - wait.since,
	})
	if not isWaiting then
		return nil
	end
	waits[session] = wait
	return if isLoaded then "bring" else "golden"
end

-- The beast `beastId` is in the arms of the player of `session`.
function Golden.loaded(session: Session, beastId: string)
	local wait = waits[session]
	if wait and Laid.isOne(session, beastId, "golden") then
		table.insert(wait.taken, beastId)
	end
end

-- Forgets the player of `session`, who is asked for nothing more.
function Golden.forget(session: Session)
	waits[session] = nil
end

return Golden
