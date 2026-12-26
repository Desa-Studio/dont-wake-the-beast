--!strict
-- Near: the beast that sleeps near for who is sent for one by a goal (Types/Goal.Lay): one at a time for each player,
-- again for who lost it, and gone once the goal is another one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)

type Session = Context.Session

-- The state key that tells the client where it sleeps.
local KEY = "goalBeast"

local Near = {}

-- Those it takes theirs away from when they leave.
local known: { [Session]: true } = {}

local ctx: Context.ServerContext
-- The one of each player, the Id of the goal it was laid for and whether their client knows where it sleeps. No other
-- module writes it.
local laid: { [Session]: { read id: string, read goal: string, isTold: boolean } } = {}

-- Stores dependencies. Must not yield.
function Near.init(context: Context.ServerContext)
	ctx = context
end

-- Takes away the one of `session`, if it still sleeps, and tells their client.
function Near.clear(session: Session)
	local mine = laid[session]
	if mine then
		laid[session] = nil
		ctx.Beasts.apply(mine.id, "Vanished")
		ctx.PlayerStateSync.set(session, KEY, nil)
	end
end

-- Has the one of `goal` sleep for the player of `session`, or be in their arms, and none of another goal. With `goal`
-- nil, or one that has none, there is none.
function Near.keep(session: Session, goal: Goal.Goal?)
	local mine, lay = laid[session], if goal then goal.Lay else nil
	if goal == nil or lay == nil then
		Near.clear(session)
		return
	end
	local beast = if mine then ctx.Beasts.get(mine.id) else nil
	if mine and mine.goal == goal.Id and beast then
		if beast.state == "Sleeping" then
			return
		elseif beast.state == "Carried" then
			if mine.isTold then
				mine.isTold = false
				ctx.PlayerStateSync.set(session, KEY, nil)
			end
			return
		end
	end
	Near.clear(session)
	if not known[session] then
		known[session] = true
		session.trove:Add(function()
			known[session] = nil
			Near.clear(session)
		end)
	end
	local id = ctx.Tutorial.layNear(session, lay)
	local new = if id then ctx.Beasts.get(id) else nil
	if id and new then
		laid[session] = { id = id, goal = goal.Id, isTold = true }
		ctx.PlayerStateSync.set(session, KEY, { x = new.position.X, z = new.position.Z })
	end
end

return Near
