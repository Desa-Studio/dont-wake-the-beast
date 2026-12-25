--!strict
-- PeddlerControls: where the night peddler is, by PeddlerRules over the clock of the night, what he sells this
-- player, the state key `peddler`, and the purchases (spec 009, K). The purchase that he takes is told once the
-- server gave it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Peddler = require(ReplicatedStorage.Shared.Types.Peddler)

type ClientContext = ClientContext.ClientContext
type Moment = Peddler.Moment
type StockView = Peddler.StockView

local SCOPE = "PeddlerControls"
local KEY = "peddler"
local OFF_KEY = "switchedOff"

local changed: Packages.Signal<> = Signal.new()
local phaseChanged: Packages.Signal<Moment> = Signal.new()
local bought: Packages.Signal<number, Peddler.Offer> = Signal.new()
local refused: Packages.Signal<string> = Signal.new()

local PeddlerControls = {}

PeddlerControls.name = SCOPE

-- Fires when what `stock` or `isWaiting` answer may have changed.
PeddlerControls.Changed = changed
-- Fires with the moment in which a phase begins.
PeddlerControls.PhaseChanged = phaseChanged
-- Fires with the shelf and what was on it once the player has it.
PeddlerControls.Bought = bought
-- Fires with the code of the server's refusal of a purchase.
PeddlerControls.Refused = refused

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local requests: Requests.Requests
local moment: Moment = PeddlerRules.at(0)
local stocked: StockView? = nil
-- Whether the team switched him off: he is away then, whatever the night.
local isOff = false

local function read()
	local now = PeddlerRules.at(ctx.NightControls.now())
	moment = if isOff then PeddlerRules.notComing(now) else now
end

local function step()
	debug.profilebegin(SCOPE)
	local last = moment
	read()
	if moment.phase ~= last.phase then
		phaseChanged:Fire(moment)
		changed:Fire()
	end
	debug.profileend()
end

local function onStock(value: unknown)
	-- Reason: the server sends a StockView under this key.
	local view = value :: any
	if value == nil or (type(value) == "table" and type(view.offers) == "table") then
		stocked = view
	else
		Log.warn(SCOPE, "ignored a stock that is not one")
		stocked = nil
	end
	changed:Fire()
end

local function onSwitchedOff(value: unknown)
	-- Reason: the server sends a Types/Switches.Off under this key.
	isOff = type(value) == "table" and (value :: any).Sam == true
end

-- The key of the requests of `shelf`.
local function requestOf(shelf: number): string
	return `shelf:{shelf}`
end

-- Stores dependencies. Must not yield.
function PeddlerControls.init(context: ClientContext)
	ctx = context
	requests = Requests.new(context, changed, refused)
end

-- Follows what the server says he sells and the frames.
function PeddlerControls.start()
	connections:Connect(ctx.ClientState.changed(KEY), onStock)
	onStock(ctx.ClientState.get(KEY))
	connections:Connect(ctx.ClientState.changed(OFF_KEY), onSwitchedOff)
	onSwitchedOff(ctx.ClientState.get(OFF_KEY))
	read()
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- Where he is, as of the last frame.
function PeddlerControls.moment(): Moment
	return moment
end

-- Whether he comes at all: the team may have switched him off.
function PeddlerControls.comes(): boolean
	return not isOff
end

-- What he sells this player now, or nil.
function PeddlerControls.stock(): StockView?
	local isNow = stocked ~= nil and moment.phase == "Open" and stocked.visit == moment.visit
	return if isNow then stocked else nil
end

-- Seconds left until he closes.
function PeddlerControls.toClose(): number
	return math.max(0, moment.closesAt - ctx.NightControls.now())
end

-- Seconds left until he opens.
function PeddlerControls.toOpen(): number
	return math.max(0, moment.opensAt - ctx.NightControls.now())
end

-- Asks the server for what is on shelf `shelf`, unless a request for it waits.
function PeddlerControls.buy(shelf: number)
	local stock = PeddlerControls.stock()
	local offer = if stock then stock.offers[shelf] else nil
	if stock == nil or offer == nil or offer.isSold then
		return
	end
	requests:ask(requestOf(shelf), {
		action = "BuyFromPeddler",
		args = { visit = stock.visit, shelf = shelf },
		about = `{stock.visit}:{shelf}`,
		onAnswer = function(result: Context.ActionResult, isLate: boolean)
			if result.ok then
				bought:Fire(shelf, offer)
			elseif not isLate then
				refused:Fire(result.code)
			end
		end,
	})
end

-- Whether a purchase from `shelf` waits for the server.
function PeddlerControls.isWaiting(shelf: number): boolean
	return requests:isWaiting(requestOf(shelf))
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.PeddlerControlsController = PeddlerControls

return controller
