--!strict
-- CalmAsk: how this client asks the server for a Calm. One request at a time; while the button is held it goes
-- on asking until a Calm ends well, as who is scared presses before they stop or moves in the middle of one;
-- and for a moment after one that ended well a press asks for nothing. Only TripControls uses it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

-- What the button that is held asks for: the cargo of another player, or the own one.
type Held = { read target: number? }

-- The refusals that pass by themselves: nobody is told, and who holds the button goes on asking.
local QUIET: { [string]: boolean } = {
	busy = true,
	rate_limited = true,
	in_progress = true,
	not_ready = true,
}
table.freeze(QUIET)

local CalmAsk = {}

local ctx: ClientContext.ClientContext
-- Tells the player why a Calm does not start.
local tell: (code: string) -> ()
local held: Held? = nil
-- When the last CalmStart was sent, until when it waits, nil while none does, and how many were sent: only the
-- answer of the last one counts.
local askedAt = -math.huge
local limit: number? = nil
local asked = 0
-- Until when a press asks for nothing, in server time.
local againAt = 0

local function now(): number
	local clock = ctx.deps.clock or os.clock
	return clock()
end

-- Stores the context, and `onRefused`, which hears each refusal worth telling. Must not yield.
function CalmAsk.init(context: ClientContext.ClientContext, onRefused: (code: string) -> ())
	ctx, tell = context, onRefused
end

-- Asks the server for a Calm of the cargo of `target`, or of the own one, in its own thread, unless the last
-- request still waits: a double tap asks once. The answer that never comes does not lock it: after
-- Requests.AnswerSeconds it may be asked for again, and a late one says nothing. It does not go through
-- Requests because the Calm in progress, which the state brings, ends the wait before the answer.
local function send(target: number?)
	if limit and now() < limit then
		return
	end
	asked += 1
	askedAt = now()
	local turn, untilAt = asked, askedAt + Requests.AnswerSeconds
	limit = untilAt
	task.spawn(function()
		local result = ctx.NetClient.request("CalmStart", { targetUserId = target })
		if turn ~= asked or now() >= untilAt then
			return
		end
		limit = nil
		if not result.ok and not QUIET[result.code] then
			held = nil
			tell(result.code)
		end
	end)
end

-- Whether a Calm ended well a moment ago: another press asks for nothing yet.
function CalmAsk.isTooSoon(): boolean
	local serverTime = ctx.deps.serverTime
	return serverTime ~= nil and serverTime() < againAt
end

-- The button went down for the cargo of `target`, or the own one, while a Calm goes on: it begins again if
-- something cuts it.
function CalmAsk.hold(target: number?)
	held = { target = target }
end

-- The button went down for the cargo of `target`, or the own one, and no Calm goes on.
function CalmAsk.press(target: number?)
	held = { target = target }
	send(target)
end

-- The button is up, or what it was for is gone.
function CalmAsk.letGo()
	held = nil
end

-- What the button that is held asks for, nil while it is not.
function CalmAsk.held(): Held?
	return held
end

-- Asks again for who holds the button, if it is time.
function CalmAsk.repeatHeld()
	if held and now() - askedAt >= TripConfig.CalmRepeatSeconds then
		send(held.target)
	end
end

-- The Calm in progress was `before` and is `view`, nil for none.
function CalmAsk.changed(before: TripTypes.CalmView?, view: TripTypes.CalmView?)
	local serverTime = ctx.deps.serverTime
	if before and view == nil and serverTime and serverTime() >= before.endsAt then
		-- It ended well. One the player walked away from ends before, and may begin again at once.
		againAt = serverTime() + TripConfig.CalmAgainSeconds
		held = nil
	elseif view then
		-- It started: its answer brings nothing new, and the player may walk away from it and start another.
		limit = nil
	end
end

return CalmAsk
