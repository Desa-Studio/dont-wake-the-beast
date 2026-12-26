--!strict
-- Laid: the beasts the tutorial lays near the entrance of the first biome, one at a time for each player who is
-- asked for it: their trips are short, and nobody else sees or takes them (spec 013).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local GoalTypes = require(ReplicatedStorage.Shared.Types.Goal)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)

type Session = Context.Session
type Goal = Tutorial.Goal

-- What is laid for each goal.
local KINDS: { [Goal]: GoalTypes.Lay } = {
	capture = { Species = Config.FirstSpecies, Along = Config.FirstAlong },
	uncommon = { Species = Config.SecondSpecies, Along = Config.SecondAlong },
	rare = { Species = Config.RareSpecies, Along = Config.RareAlong },
	golden = { Species = Config.RareSpecies, Along = Config.GoldenAlong, Mutation = "Golden" },
}
table.freeze(KINDS)

local Laid = {}

local ctx: Context.ServerContext
-- The one of each player, and the goal it was laid for. No other module writes it.
local laid: { [Session]: { read id: string, read goal: Goal } } = {}

-- Stores dependencies. Must not yield.
function Laid.init(context: Context.ServerContext)
	ctx = context
end

-- The species of `goal` that any other sleeping beast of the biome is as good for; nil for a goal that is no
-- sleeping beast and for one with a mutation.
function Laid.wildFor(goal: Goal): string?
	local kind = KINDS[goal]
	return if kind and kind.Mutation == nil then kind.Species else nil
end

-- Whether `beastId` is the one laid for the player of `session` for `goal`.
function Laid.isOne(session: Session, beastId: string, goal: Goal): boolean
	local mine = laid[session]
	return mine ~= nil and mine.id == beastId and mine.goal == goal
end

-- Whether somebody, and it can only be the player of `session`, is capturing theirs now.
function Laid.isTaken(session: Session): boolean
	local mine = laid[session]
	return mine ~= nil and ctx.Trip.isCapturing(mine.id)
end

-- Where the one of `session` sleeps; nil when none does.
function Laid.placeOf(session: Session): Vector3?
	local mine = laid[session]
	local beast = if mine then ctx.Beasts.get(mine.id) else nil
	return if beast and beast.state == "Sleeping" then beast.position else nil
end

-- Takes away the one of `session`, if it still sleeps.
function Laid.clear(session: Session)
	local mine = laid[session]
	if mine then
		laid[session] = nil
		ctx.Beasts.apply(mine.id, "Vanished")
	end
end

-- Where every beast that sleeps is.
local function sleepers(): { WorldLayout.Point }
	local points: { WorldLayout.Point } = {}
	for _, beast in ctx.Beasts.all() do
		if beast.state == "Sleeping" then
			table.insert(points, { x = beast.position.X, z = beast.position.Z })
		end
	end
	return points
end

-- Lays `lay` for the player of `session`, as straight ahead of their plot as there is room, and returns its id; nil
-- without a plot or without room. Who asks for it keeps the id and takes it away.
function Laid.place(session: Session, lay: GoalTypes.Lay): string?
	local index = ctx.World.plotOf(session)
	if index == nil then
		return nil
	end
	local seed = SpawnRules.seedOf(ctx.deps)
	local point = TutorialRules.laidPoint(seed, index, lay.Along, sleepers())
	if point == nil then
		return nil
	end
	local at = Vector3.new(point.x, 0, point.z)
	local form = { mutation = lay.Mutation, size = lay.Size, mother = lay.Mother }
	return ctx.Beasts.layFor(session.userId, lay.Species, at, form)
end

-- Has the one of `goal` sleep for the player of `session`, and none of another goal; returns its id, or nil
-- without a plot, for a goal that asks for no beast and when there is no room.
function Laid.keep(session: Session, goal: Goal): string?
	local kind, mine = KINDS[goal], laid[session]
	if mine then
		local beast = ctx.Beasts.get(mine.id)
		if beast and beast.state == "Sleeping" then
			if mine.goal == goal then
				return mine.id
			elseif goal == "bring" or (goal == "deliver" and mine.goal == "uncommon") then
				-- They bring another one first: theirs does not go away in front of them.
				return nil
			end
		end
		Laid.clear(session)
	end
	if kind == nil then
		return nil
	end
	local id = Laid.place(session, kind)
	if id == nil then
		return nil
	end
	laid[session] = { id = id, goal = goal }
	return id
end

return Laid
