--!strict
-- NetClient: sends the player's intents to the server and returns its answers, and hands on the
-- notices the server sends about the player's trip and about what the player bought.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Invite = require(ReplicatedStorage.Shared.Types.Invite)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type ActionArgs = Context.ActionArgs
type ActionResult = Context.ActionResult
type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "NetClient"
-- The hazards a bump notice may name, by name.
local HAZARDS: { [string]: TripTypes.Hazard } = {
	pothole = "pothole",
	rock = "rock",
	ram = "ram",
	jump = "jump",
	guard = "guard",
}
table.freeze(HAZARDS)
-- What a notice may tell to watch, by name.
local OBSTACLES: { [string]: TripTypes.Tip } =
	{ pothole = "pothole", rock = "rock", mud = "mud", noise = "noise" }
table.freeze(OBSTACLES)
-- What a notice of a lost beast may blame, by name.
local CAUSES: { [string]: TripTypes.LossCause } = {
	holes = "holes",
	rocks = "rocks",
	jumps = "jumps",
	rams = "rams",
	speed = "speed",
}
table.freeze(CAUSES)
-- What a notice of a guard may tell, by name.
local GUARD: { [string]: TripTypes.GuardEvent } =
	{ first = "first", woke = "woke", outran = "outran" }
table.freeze(GUARD)
-- The outcomes a purchase notice may name, by name.
local OUTCOMES: { [string]: Shop.Outcome } = {
	granted = "granted",
	coins = "coins",
	saved = "saved",
	rescued = "rescued",
	first = "first",
	waiting = "waiting",
}
table.freeze(OUTCOMES)

local noticed: Signal<TripTypes.Notice> = Signal.new()
local purchaseNoticed: Signal<Shop.PurchaseNotice> = Signal.new()
local inviteNoticed: Signal<Invite.InviteNotice> = Signal.new()

local NetClient = {}

NetClient.name = "NetClient"

-- Fires with each notice of the server about the trip that is of a known kind and whole.
NetClient.Noticed = noticed
-- Fires with each notice of the server about a purchase, with its key, a known outcome and, if it
-- paid any, how many coins. Apart from Noticed: the effects of the trip do not hear it.
NetClient.PurchaseNoticed = purchaseNoticed
-- Fires with each notice of the server that a friend counted, for the one or the other.
NetClient.InviteNoticed = inviteNoticed

local transport: Context.ClientTransport
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()

-- Reads what came back over the wire as a result, or returns nil when it is not one.
local function resultOf(answer: unknown): ActionResult?
	if type(answer) ~= "table" then
		return nil
	end
	-- Reason: the answer crossed the wire; each field is checked before it is used.
	local fields = answer :: { [string]: unknown }
	if fields.ok == true then
		return Result.ok(fields.value)
	end
	local code = fields.code
	if fields.ok == false and type(code) == "string" then
		return Result.fail(code)
	end
	return nil
end

-- `value` when it is a whole number of 0 or more, or nil.
local function countOf(value: unknown): number?
	local isCount = type(value) == "number" and value >= 0 and value % 1 == 0 and value < math.huge
	-- Reason: a number, checked above.
	return if isCount then value :: any else nil
end

-- Reads what the server tells two players when one calms the beast of the other, and what it tells the rest, or
-- nil when it is neither.
local function helpOf(fields: { [string]: unknown }): TripTypes.Notice?
	local name, isLast, coins = fields.name, fields.isLast, countOf(fields.coins)
	local helper, carrier, species = fields.helper, fields.carrier, fields.species
	if fields.kind == "rescue" then
		return if type(helper) == "string"
				and type(carrier) == "string"
				and type(species) == "string"
			then { kind = "rescue", helper = helper, carrier = carrier, species = species }
			else nil
	elseif type(name) ~= "string" then
		return nil
	elseif fields.kind == "helped" and type(isLast) == "boolean" then
		return { kind = "helped", name = name, isLast = isLast }
	elseif fields.kind == "thanked" and coins then
		return { kind = "thanked", name = name, coins = coins }
	end
	return nil
end

-- Reads a notice that came over the wire, or returns nil when it is not one this client knows.
local function noticeOf(payload: unknown): TripTypes.Notice?
	if type(payload) ~= "table" then
		return nil
	end
	-- Reason: the notice crossed the wire; each field is checked before it is used.
	local fields = payload :: { [string]: unknown }
	local hazard = if type(fields.hazard) == "string" then HAZARDS[fields.hazard] else nil
	local cause = if type(fields.cause) == "string" then CAUSES[fields.cause] else nil
	local obstacle = if type(fields.obstacle) == "string" then OBSTACLES[fields.obstacle] else nil
	local event = if type(fields.event) == "string" then GUARD[fields.event] else nil
	local count, speed = countOf(fields.count), countOf(fields.speed)
	local seconds, coins = countOf(fields.seconds), countOf(fields.coins)
	if fields.kind == "bump" and hazard then
		return { kind = "bump", hazard = hazard }
	elseif fields.kind == "watch" and obstacle then
		return { kind = "watch", obstacle = obstacle }
	elseif fields.kind == "lost" and cause and count and speed then
		return { kind = "lost", cause = cause, count = count, speed = speed }
	elseif fields.kind == "close" and seconds and coins then
		return { kind = "close", seconds = seconds, coins = coins }
	elseif fields.kind == "guard" and event then
		return { kind = "guard", event = event, coins = coins }
	end
	return if fields.kind == "saved" then { kind = "saved" } else helpOf(fields)
end

-- Reads a purchase notice that came over the wire, or returns nil when it is not one.
local function purchaseOf(payload: unknown): Shop.PurchaseNotice?
	if type(payload) ~= "table" then
		return nil
	end
	-- Reason: the notice crossed the wire; each field is checked before it is used.
	local fields = payload :: { [string]: unknown }
	local key, coins = fields.key, fields.coins
	local outcome = if type(fields.outcome) == "string" then OUTCOMES[fields.outcome] else nil
	if fields.kind ~= "purchase" or type(key) ~= "string" or outcome == nil then
		return nil
	end
	if coins ~= nil and countOf(coins) == nil then
		return nil
	end
	-- Reason: nil or a number, checked above.
	return { kind = "purchase", key = key, outcome = outcome, coins = coins :: number? }
end

-- Reads a notice about a friend that came over the wire, or returns nil when it is not one.
local function inviteOf(payload: unknown): Invite.InviteNotice?
	if type(payload) ~= "table" then
		return nil
	end
	-- Reason: the notice crossed the wire; each field is checked before it is used.
	local fields = payload :: { [string]: unknown }
	local role, chances = fields.role, countOf(fields.chances)
	if fields.kind ~= "invite" or chances == nil then
		return nil
	elseif role == "host" or role == "guest" then
		-- Reason: one of the two, checked above.
		return { kind = "invite", role = role :: any, chances = chances }
	end
	return nil
end

local function onNotice(payload: unknown)
	local notice = noticeOf(payload)
	if notice then
		noticed:Fire(notice)
	end
	local purchase = purchaseOf(payload)
	if purchase then
		purchaseNoticed:Fire(purchase)
	end
	local invite = inviteOf(payload)
	if invite then
		inviteNoticed:Fire(invite)
	end
end

-- Stores the client's end of the wire. Must not yield.
function NetClient.init(ctx: ClientContext)
	transport = ctx.deps.net
end

-- Listens to the notices of the server.
function NetClient.start()
	local stopListening = transport.onNotice(onNotice)
	connections:Add(function()
		stopListening()
	end)
end

-- Asks the server to run the action `name` under `opId`, which is what lets it tell a repeat from a
-- second request, and yields until it answers. A call that does not get through, or an answer that is
-- not a result, comes back as `server_error`; the second value says whether the server answered.
function NetClient.send(name: string, args: ActionArgs?, opId: string): (ActionResult, boolean)
	local answer: unknown = nil
	-- InvokeServer throws when the call cannot reach the server or the server drops it.
	local sent, problem = pcall(function()
		answer = transport.invokeAction(name, args or {}, opId)
	end)
	local result = if sent then resultOf(answer) else nil
	if not result then
		local detail = if sent then "the answer is not a result" else tostring(problem)
		Log.warn(SCOPE, `{name} got no answer: {detail}`)
		return Result.fail("server_error"), false
	end
	return result, true
end

-- The same for a request that is never repeated: every one carries a new opId.
function NetClient.request(name: string, args: ActionArgs?): ActionResult
	local result = NetClient.send(name, args, HttpService:GenerateGUID(false))
	return result
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.NetClientController = NetClient

return controller
