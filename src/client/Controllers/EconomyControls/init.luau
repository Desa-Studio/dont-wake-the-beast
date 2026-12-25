--!strict
-- EconomyControls: what the economy HUD and panels read and ask for: the coins, the pen, the
-- coins on it, the upgrades and the beast waiting for room. It reads the economy state the server
-- sends, checks its shape, and turns a sale or a purchase into a request (Infra/Requests); a refusal
-- comes back through Refused.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local EconomyConfig = require(ReplicatedStorage.Shared.Config.Economy)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local DreamRules = require(ReplicatedStorage.Shared.Rules.DreamRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Shapes = require(script.Shapes)

type ClientContext = ClientContext.ClientContext
type PenEntry = Economy.PenEntry
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "EconomyControls"

local coinsChanged: Signal<number> = Signal.new()
local penChanged: Signal<> = Signal.new()
local rateChanged: Signal<number> = Signal.new()
local uncollectedChanged: Signal<> = Signal.new()
local upgradesChanged: Signal<> = Signal.new()
local fullPenChanged: Signal<PenEntry?> = Signal.new()
local absenceChanged: Signal<> = Signal.new()
local wokeChanged: Signal<> = Signal.new()
local waitingChanged: Signal<> = Signal.new()
local refused: Signal<string> = Signal.new()

local EconomyControls = {}

EconomyControls.name = "EconomyControls"

-- Each fires when what it names changes; Refused, with the code of a refusal of the server.
EconomyControls.CoinsChanged = coinsChanged
EconomyControls.PenChanged = penChanged
EconomyControls.RateChanged = rateChanged
-- Fires when the server says again how many coins are on the pen.
EconomyControls.UncollectedChanged = uncollectedChanged
EconomyControls.UpgradesChanged = upgradesChanged
EconomyControls.FullPenChanged = fullPenChanged
EconomyControls.AbsenceChanged = absenceChanged
EconomyControls.WokeChanged = wokeChanged
EconomyControls.WaitingChanged = waitingChanged
EconomyControls.Refused = refused

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local coins = 0
local pen: { PenEntry } = {}
local capacity = EconomyConfig.PenStart
local uncollected: Economy.Uncollected? = nil
local levels: Economy.UpgradeLevels =
	{ Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
local fullPen: PenEntry? = nil
-- How many times a beast was seen to leave the pen, and how many one stopped waiting for room in it.
local departures, resolved = 0, 0
local absence: Economy.Absence? = nil
local woke: Economy.Woke? = nil
-- How many times a beast was seen to go into the Dream Bed or out of it.
local turns = 0
-- Whether the team closed the beds (the key `switchedOff`).
local isBedClosed = false
-- What the player asked for: "sell", "dream", "resolve" and "buy:<upgrade>".
local requests: Requests.Requests
-- What the server already sent, by the key of its state.
local loaded: { [string]: boolean } = {}

local function onCoins(value: unknown)
	local amount = if value == nil then 0 else value
	if not Shapes.isAmount(amount) then
		Log.warn(SCOPE, "ignored a coins state that is not a number of 0 or more")
		return
	end
	-- Reason: checked to be a number above.
	local balance = amount :: number
	if balance ~= coins then
		coins = balance
		coinsChanged:Fire(balance)
	end
end

local function onPen(value: unknown)
	local entries = Shapes.entriesOf(value)
	if entries == nil then
		Log.warn(SCOPE, "ignored a pen state that is not a list of entries")
		return
	end
	if #entries < #pen then
		departures += 1
	end
	if (DreamRules.sleeper(entries) == nil) ~= (DreamRules.sleeper(pen) == nil) then
		turns += 1
	end
	pen = entries
	loaded.pen = value ~= nil
	penChanged:Fire()
end

local function onCapacity(value: unknown)
	local size = if value == nil then EconomyConfig.PenStart else value
	if not Shapes.isAmount(size) then
		Log.warn(SCOPE, "ignored a penCapacity state that is not a number")
		return
	end
	-- Reason: checked to be a number above.
	capacity = size :: number
	penChanged:Fire()
end

local function onUncollected(value: unknown)
	local state = Shapes.uncollectedOf(value)
	if value ~= nil and state == nil then
		Log.warn(SCOPE, "ignored an uncollected state that is not value, instant and rate")
		return
	end
	local before = if uncollected then uncollected.rate else 0
	uncollected = state
	local rate = if state then state.rate else 0
	if rate ~= before then
		rateChanged:Fire(rate)
	end
	uncollectedChanged:Fire()
end

local function onUpgrades(value: unknown)
	local read = if value == nil then nil else Shapes.levelsOf(value)
	if value ~= nil and read == nil then
		Log.warn(SCOPE, "ignored an upgrades state that is not a level per upgrade")
		return
	end
	loaded.upgrades = read ~= nil
	levels = read or { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
	upgradesChanged:Fire()
end

local function onFullPen(value: unknown)
	local entry = if value == nil then nil else Shapes.entryOf(value)
	if value ~= nil and entry == nil then
		Log.warn(SCOPE, "ignored a fullPen state that is not an entry")
		return
	end
	if fullPen and entry == nil then
		resolved += 1
	end
	fullPen = entry
	fullPenChanged:Fire(entry)
end

local function onAbsence(value: unknown)
	local read = Shapes.absenceOf(value)
	if value ~= nil and read == nil then
		Log.warn(SCOPE, "ignored an absence state that is not coins and seconds")
		return
	end
	absence = read
	absenceChanged:Fire()
end

local function onWoke(value: unknown)
	local read = Shapes.wokeOf(value)
	if value ~= nil and read == nil then
		Log.warn(SCOPE, "ignored a woke state that is not a beast and a number")
		return
	end
	woke = read
	wokeChanged:Fire()
end

local function onSwitchedOff(value: unknown)
	-- Reason: the server sends a Types/Switches.Off under this key.
	local closed = type(value) == "table" and (value :: any).Bed == true
	if closed ~= isBedClosed then
		isBedClosed = closed
		penChanged:Fire()
	end
end

-- What each key of the state is read with.
local READERS: { [string]: (value: unknown) -> () } = {
	coins = onCoins,
	pen = onPen,
	penCapacity = onCapacity,
	uncollected = onUncollected,
	upgrades = onUpgrades,
	fullPen = onFullPen,
	absence = onAbsence,
	woke = onWoke,
	switchedOff = onSwitchedOff,
}
table.freeze(READERS)

-- The request `action` about the beast `entry` at `index`, which the server sells only if it is that one,
-- after `left` beasts left.
local function saleOf(
	action: string,
	index: number,
	entry: PenEntry,
	left: number
): Requests.Request
	return {
		action = action,
		args = {
			index = index,
			species = entry.species,
			mutation = entry.mutation,
			size = entry.size,
		},
		-- Once a beast has left, the twin that took the place of the one sold is another sale. One that
		-- came in says nothing of the sale: it may still be on its way.
		about = `{left}:{index}:{entry.species}:{entry.mutation or ""}:{entry.size or ""}`,
	}
end

-- Stores dependencies and creates state. Must not yield.
function EconomyControls.init(context: ClientContext)
	ctx = context
	requests = Requests.new(context, waitingChanged, refused)
end

-- Follows every key of the economy state, starting from what already arrived.
function EconomyControls.start()
	local state = ctx.ClientState
	for key, read in READERS do
		connections:Connect(state.changed(key), read)
		read(state.get(key))
	end
end

-- Whether the server already sent the pen or the levels of the upgrades: until then what they hold is
-- not what the player has.
function EconomyControls.isLoaded(key: "pen" | "upgrades"): boolean
	return loaded[key] == true
end

-- Whether a request waits for its answer: "sell", "dream", "resolve" or "buy:<upgrade>".
function EconomyControls.isWaiting(key: string): boolean
	return requests:isWaiting(key)
end

-- The player's balance of coins.
function EconomyControls.coins(): number
	return coins
end

-- The beasts in the player's pen.
function EconomyControls.pen(): { PenEntry }
	return pen
end

-- How many beasts the player's pen holds.
function EconomyControls.penCapacity(): number
	return capacity
end

-- The coins on the player's pen as a function of time, or nil until the server sent them.
function EconomyControls.uncollected(): Economy.Uncollected?
	return uncollected
end

-- The level of every upgrade of the player.
function EconomyControls.upgrades(): Economy.UpgradeLevels
	return levels
end

-- The beast waiting in the player's arms for room in a full pen, or nil when none waits.
function EconomyControls.fullPen(): PenEntry?
	return fullPen
end

-- How long the player was away and what the pen made meanwhile, or nil until the server says it.
function EconomyControls.absence(): Economy.Absence?
	return absence
end

-- The last beast that woke up in the Dream Bed since the player came, or nil.
function EconomyControls.woke(): Economy.Woke?
	return woke
end

-- Whether the Dream Bed of the player is free, has somebody or, with nobody in it, is closed.
function EconomyControls.bedState(): Economy.BedState
	if DreamRules.sleeper(pen) then
		return "taken"
	end
	return if isBedClosed then "closed" else "ready"
end

-- Asks the server to sell the beast `entry` at `index` of the pen.
function EconomyControls.sell(index: number, entry: PenEntry)
	-- Any sale waits for the one before: it moves the places of the pen.
	-- The one that waits for room is not in the pen: its end says nothing of this sale.
	requests:ask("sell", saleOf("SellBeast", index, entry, departures))
end

-- Asks the server to put the beast `entry` at `index` of the pen in the Dream Bed or, without `on`, to take it out.
function EconomyControls.dream(index: number, entry: PenEntry, on: boolean)
	local request = saleOf("DreamBed", index, entry, departures)
	local args = table.clone(request.args or {})
	args.on = on
	requests:ask("dream", {
		action = request.action,
		args = args,
		-- In and out again is not the same as the first time.
		about = `{request.about}:{on}:{turns}`,
	})
end

-- Asks the server to make room for the beast that waits: `index` 0 sells it, another index sells
-- that beast of the pen.
function EconomyControls.resolveFullPen(index: number, entry: PenEntry)
	requests:ask("resolve", saleOf("ResolveFullPen", index, entry, departures + resolved))
end

-- Asks the server for the next level of upgrade `name`.
function EconomyControls.buy(name: Economy.UpgradeName)
	-- Reason: UpgradeLevels has a field per upgrade name; read here by one of them.
	local level = (levels :: any)[name]
	requests:ask(
		`buy:{name}`,
		{ action = "BuyUpgrade", args = { name = name }, about = tostring(level) }
	)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.EconomyControlsController = EconomyControls

return controller
