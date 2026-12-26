--!strict
-- OffTreadmill: when a player who trains has something to do elsewhere, and how a press takes them there (spec 012, BK).
-- The line of goals says it all along. Stop calls too and what they train for is silent, or who does as they are told
-- would train on for minutes: for as long as it takes up to the first rebirth, when a trip goes between any two stretches
-- of the treadmill. After it training for long is what the next rebirth asks for: it calls for a while as a goal that was
-- not there comes, and whoever stays, or got on with it to do, is left to train (BL), with the line folded on a phone (BM).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)

type ClientContext = ClientContext.ClientContext

-- How long the treadmill may take to let go of who asked for it.
local LEAVE_SECONDS = 3
-- For how long it calls who did a rebirth.
local CALL_SECONDS = 20

local OffTreadmill = {}

-- What stops waiting for the treadmill to let go of who asked last.
local forget: (() -> ())? = nil
-- What waited elsewhere at any look of this training, nil before the first; and until when the last one calls.
local waited: { [string]: boolean }? = nil
local callUntil = 0

-- Where a player who trains is sent for something that is done off the treadmill, and can be done now; nil without it.
local function awayOf(ctx: ClientContext): Tutorial.Sending?
	if ctx.ProgressControls.training() == nil then
		return nil
	end
	local sending = ctx.GoalControls.sends()
	return if sending and sending.place ~= "Treadmill" then sending else nil
end

-- Whether a player who trains is asked for something that is done off the treadmill, and can do it now.
function OffTreadmill.isDue(ctx: ClientContext): boolean
	return awayOf(ctx) ~= nil
end

-- Whether they are to get off for it now, and whether they are left to train with it to do. Asked also while nobody trains,
-- which is how it knows a training from the next. Where they are sent is worked out once.
function OffTreadmill.look(ctx: ClientContext): (boolean, boolean)
	if ctx.ProgressControls.training() == nil then
		waited, callUntil = nil, 0
		return false, false
	end
	local now, away = (ctx.deps.clock or os.clock)(), awayOf(ctx)
	local waits = if away then `{away.place} {away.goal}` else ""
	-- What was there as they got on does not call, nor what comes back.
	if waited and away and not waited[waits] then
		callUntil = now + CALL_SECONDS
	end
	local seen = waited or {}
	seen[waits] = true
	waited = seen
	local isCalled = ctx.ProgressControls.rebirths() == 0 or now < callUntil
	return away ~= nil and isCalled, away ~= nil and not isCalled
end

-- Whether they are to get off for it now.
function OffTreadmill.calls(ctx: ClientContext): boolean
	local isCalled = OffTreadmill.look(ctx)
	return isCalled
end

-- Does `act` at once or, for a player who trains, once they are off the treadmill, which it asks for: from there
-- nobody follows an arrow.
function OffTreadmill.leave(ctx: ClientContext, act: () -> ())
	if forget then
		forget()
	end
	local progress, clock = ctx.ProgressControls, ctx.deps.clock or os.clock
	if progress.training() == nil then
		act()
		return
	end
	local limit = clock() + LEAVE_SECONDS
	local connection = progress.TrainingChanged:Connect(function()
		if progress.training() ~= nil then
			return
		end
		if forget then
			forget()
		end
		if clock() <= limit then
			act()
		end
	end)
	forget = function()
		forget = nil
		connection:Disconnect()
	end
	progress.dismount()
end

return OffTreadmill
