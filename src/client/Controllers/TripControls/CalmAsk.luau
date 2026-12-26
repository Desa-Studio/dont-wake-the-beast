--!strict
-- CalmAsk: how this client asks the server for a Calm. One request at a time; while the button is held it goes
-- on asking until a Calm ends well, as who is scared presses before they stop or moves in the middle of one;
-- and for a moment after one that ended well a press asks for nothing. Only TripControls uses it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Nearby = require(script.Parent.Nearby)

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
-- Until when a press asks for nothing, in server time, and whom the Calm before it helped, nil for the own cargo.
local againAt = 0
local helped: number? = nil
-- What the player could pay for a Calm with when the one in progress began: the charges, and when the free help
-- comes back.
type Purse = { read charges: number, read freeHelp: unknown }
local purse: Purse = { charges = 0, freeHelp = nil }

local function now(): number
	local clock = ctx.deps.clock or os.clock
	return clock()
end

-- What the player can pay with now. Every key of a message is in place before anybody hears of one of them.
local function purseNow(): Purse
	local charges = ctx.ClientState.get("calmCharges")
	return {
		charges = if type(charges) == "number" then charges else 0,
		freeHelp = ctx.ClientState.get("freeHelp"),
	}
end

-- Whether the Calm that just ended was paid for: then it ended well. A clock alone cannot tell it from one that was
-- cut at the very end, whose news comes late.
local function isPaid(): boolean
	local left = purseNow()
	return left.charges < purse.charges or left.freeHelp ~= purse.freeHelp
end

-- Whether no bar of `cargo` can be raised: a Calm that ends well then takes no charge.
local function isFull(cargo: { TripTypes.TripBeast }): boolean
	for _, bar in cargo do
		if bar.value < TripConfig.SleepMax then
			return false
		end
	end
	return #cargo > 0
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

-- Whether a Calm ended well a moment ago: another press, for `target` or the own cargo, asks for nothing yet. Another
-- player whose beast needs one does not wait.
function CalmAsk.isTooSoon(target: number?): boolean
	local serverTime = ctx.deps.serverTime
	if serverTime == nil or serverTime() >= againAt then
		return false
	end
	return target == nil or target == helped or not Nearby.isInNeed(ctx, target)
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

-- The charges are `count` now. Those that come while a Calm goes on are there to pay for it too.
function CalmAsk.charged(count: number)
	purse = { charges = math.max(purse.charges, count), freeHelp = purse.freeHelp }
end

-- The Calm in progress was `before` and is `view`, nil for none; `cargo` is what the player carries now.
function CalmAsk.changed(
	before: TripTypes.CalmView?,
	view: TripTypes.CalmView?,
	cargo: { TripTypes.TripBeast }
)
	local serverTime = ctx.deps.serverTime
	if view then
		purse = purseNow()
		-- It started: its answer brings nothing new, and the player may walk away from it and start another.
		limit = nil
	elseif before and serverTime then
		local target = before.targetUserId
		-- The bar of who is helped does not come here, but how their beast sleeps does.
		local isDone = if target then not Nearby.isInNeed(ctx, target) else isFull(cargo)
		if isPaid() or (serverTime() >= before.endsAt and isDone) then
			-- It ended well. One the player walked away from may begin again at once.
			againAt = serverTime() + TripConfig.CalmAgainSeconds
			held, helped = nil, target
		end
	end
end

return CalmAsk
