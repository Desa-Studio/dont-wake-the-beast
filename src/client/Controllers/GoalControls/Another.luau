--!strict
-- Another: the beast that who looked for the bed and tucked nobody in is sent for (spec 012, BH): what they know how to
-- do, before the next goal. Until they bring one home or tuck one in, for so long at most, and not with a full pen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Way = require(script.Parent.Way)

type ClientContext = ClientContext.ClientContext

local Another = {}

-- Until when, nil for nobody sent, and how many beasts they had; and whether they were sent at the last look.
local limit: number? = nil
local had = 0
local wasWanted = false

-- Whether the player is sent for one now.
function Another.isWanted(ctx: ClientContext): boolean
	local economy, clock = ctx.EconomyControls, ctx.deps.clock
	if limit == nil then
		return false
	end
	local count = #economy.pen()
	-- One that was sold is not one to make up for.
	had = math.min(had, count)
	local isDone = count > had or economy.bedState() == "taken"
	if isDone or (clock ~= nil and clock() >= limit) then
		limit = nil
		return false
	end
	return count < economy.penCapacity()
end

-- Returns whether that has changed since the last look: nothing says that the time ran out.
function Another.look(ctx: ClientContext): boolean
	local before = wasWanted
	wasWanted = Another.isWanted(ctx)
	return wasWanted ~= before
end

-- Shows the way to one.
function Another.lead(ctx: ClientContext)
	Way.guide(ctx, "Beast", {}, function()
		return not Another.isWanted(ctx)
	end)
end

-- Sends the player for one, at `now`, unless the goal that is next sends them already.
function Another.begin(ctx: ClientContext, now: number)
	local view = ctx.GoalControls.view()
	if view and view.goal.Place == "Beast" then
		return
	end
	limit, had = now + Goals.AnotherSeconds, #ctx.EconomyControls.pen()
	-- From the treadmill nobody follows an arrow.
	if Another.isWanted(ctx) and ctx.ProgressControls.training() == nil then
		Another.lead(ctx)
	end
end

return Another
