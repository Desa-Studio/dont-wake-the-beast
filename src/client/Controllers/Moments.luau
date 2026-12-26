--!strict
-- Moments: what the player's own state says is worth celebrating, told once and in one place: Audio
-- plays it and Effects shows it, and neither works it out alone. It compares each state the server
-- sends with the one before. What arrives for the first time is not a moment, nor is what goes down:
-- a sale from the pen, a beast that got away and what a rebirth puts back to 0 fire nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local EffectsConfig = require(ReplicatedStorage.Shared.Config.Effects)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local PartyRules = require(ReplicatedStorage.Shared.Rules.PartyRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Collection = require(ReplicatedStorage.Shared.Types.Collection)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local MomentsTypes = require(ReplicatedStorage.Shared.Types.Moments)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Wonder = require(ReplicatedStorage.Shared.Types.Wonder)
local OwnPlot = require(script.Parent.Parent.UI.OwnPlot)

type ClientContext = ClientContext.ClientContext
type PenEntry = Economy.PenEntry
type Signal<T...> = Packages.Signal<T...>

type Carried = { read id: string, read species: string }
-- What the state says at one moment; nil for what has not arrived.
type Seen = {
	read cargo: { Carried }?,
	read pen: { PenEntry }?,
	-- The very table the pen came in: another one means that the server sent the pen again.
	read penSent: unknown,
	-- The beast that waits for room in a full pen.
	read waiting: PenEntry?,
	read coins: number?,
	read uncollected: Economy.Uncollected?,
	read upgrades: { [string]: number }?,
	read speed: number?,
	read rebirths: number?,
	-- What the player had noted, which nothing changes inside.
	read collection: Collection.Obtained?,
	-- Of that, what waits to be collected; nil before the server says so.
	read due: Collection.Obtained?,
}

-- The keys of the state the moments come from.
local KEYS = table.freeze({
	"trip",
	"pen",
	"fullPen",
	"coins",
	"uncollected",
	"upgrades",
	"speed",
	"rebirths",
	"collection",
})

local captured: Signal<string> = Signal.new()
local delivered: Signal<string, Beast.Size?> = Signal.new()
local partied: Signal<MomentsTypes.Party> = Signal.new()
local collected: Signal<number, boolean> = Signal.new()
local upgraded: Signal<string> = Signal.new()
local speedStep: Signal<number> = Signal.new()
local rebirthed: Signal<number> = Signal.new()
local weatherTurned: Signal<string?> = Signal.new()
local wonderAppeared: Signal<Wonder.WonderView> = Signal.new()
local starCalled: Signal<Wonder.StarView> = Signal.new()
local starFell: Signal<Wonder.StarView> = Signal.new()

local Moments = {}

Moments.name = "Moments"

-- Fires with the species of a beast that entered the cargo.
Moments.Captured = captured
-- Fires with the species and the size of a beast that left the cargo and is in the pen now.
Moments.Delivered = delivered
-- Fires after those, once for all that came in together, with what the delivery is worth telling.
Moments.Partied = partied
-- Fires with the coins of the plate, or of a beast sold at the door of a full pen, and whether the
-- player took them in person: false when Auto Collect brought them.
Moments.Collected = collected
-- Fires with the name of an upgrade that went up.
Moments.Upgraded = upgraded
-- Fires with each mark of Config/Effects.SpeedMarks the Speed passed, from the lowest.
Moments.SpeedStep = speedStep
-- Fires with how many rebirths the player has now.
Moments.Rebirthed = rebirthed
-- Fires with the weather that began round the player, or with nil when it is over (spec 007, W1).
Moments.WeatherTurned = weatherTurned
-- Fire with a rare beast that has just come, with a star when it is called and with it when it falls.
Moments.WonderAppeared = wonderAppeared
Moments.StarCalled = starCalled
Moments.StarFell = starFell

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local seen: Seen = {}

-- Reads `key` as a table, or nil when it is not one.
local function tableAt(key: string): { [any]: any }?
	local value = ctx.ClientState.get(key)
	-- Reason: the value crossed the wire; whoever reads it checks each field it uses.
	return if type(value) == "table" then value :: any else nil
end

-- Reads `key` as a number, or nil when it is not one.
local function numberAt(key: string): number?
	local value = ctx.ClientState.get(key)
	return if type(value) == "number" and value == value then value else nil
end

-- Reads the list at `key`, of which only the items that name a species count; nil without a list.
local function listAt(key: string): { any }?
	local list = tableAt(key)
	if list == nil then
		return nil
	end
	local items = {}
	for _, item in list do
		if type(item) == "table" and type(item.species) == "string" then
			table.insert(items, item)
		end
	end
	return items
end

-- Reads the coins on the pen, or nil when they are not a value, an instant and a rate.
local function uncollectedNow(): Economy.Uncollected?
	local state = tableAt("uncollected")
	for _, field in { "value", "at", "rate" } do
		if state == nil or type(state[field]) ~= "number" then
			return nil
		end
	end
	-- Reason: its three fields are numbers, checked above.
	return state :: any
end

-- What the player has noted in the collection, or nil before it arrives.
local function obtainedNow(): Collection.Obtained?
	local view = tableAt("collection")
	-- Reason: CollectionControls checks its shape whole and warns; here only a name is looked up.
	return if view and type(view.obtained) == "table" then view.obtained :: any else nil
end

-- Everything the state says now. It is read whole at once: ClientState has every value of a message
-- in place before it tells of the first one.
local function look(): Seen
	local pen, cargo = listAt("pen"), listAt("trip")
	local waiting = tableAt("fullPen")
	return {
		pen = pen,
		penSent = ctx.ClientState.get("pen"),
		-- The server sends no cargo until the first capture, long after the pen: until then the
		-- arms are empty, and that capture is a moment too.
		cargo = if cargo == nil and pen ~= nil then {} else cargo,
		waiting = if waiting and type(waiting.species) == "string" then waiting :: any else nil,
		coins = numberAt("coins"),
		uncollected = uncollectedNow(),
		upgrades = tableAt("upgrades"),
		speed = numberAt("speed"),
		rebirths = numberAt("rebirths"),
		collection = obtainedNow(),
		-- Reason: as the collection.
		due = tableAt("collectionDue") :: any,
	}
end

-- What of `list` is not in `other`, by the name `nameOf` gives each, counting repeated ones.
local function missingIn<T>(list: { T }, other: { T }, nameOf: (item: T) -> string): { T }
	local left: { [string]: number } = {}
	for _, item in other do
		local name = nameOf(item)
		left[name] = (left[name] or 0) + 1
	end
	local missing = {}
	for _, item in list do
		local name = nameOf(item)
		local count = left[name] or 0
		if count > 0 then
			left[name] = count - 1
		else
			table.insert(missing, item)
		end
	end
	return missing
end

local function idOf(carried: Carried): string
	return carried.id
end

local function entryName(entry: PenEntry): string
	return `{entry.species}|{entry.mutation}|{entry.size}`
end

-- Takes from `entries` the first one of `species` and returns it, or nil without one.
local function takeSpecies(entries: { PenEntry }, species: string): PenEntry?
	for index, entry in entries do
		if entry.species == species then
			return table.remove(entries, index)
		end
	end
	return nil
end

-- How many coins came in between `before` and `now`; 0 when some went out or none is known.
local function gained(before: Seen, now: Seen): number
	local from, to = before.coins, now.coins
	return if from and to then math.max(0, to - from) else 0
end

-- The coins taken from the plate between `before` and `now`: a collect leaves less than one on the
-- pen. 0 when nobody collected.
local function fromPlate(before: Seen, now: Seen): number
	local from, to = before.uncollected, now.uncollected
	if from == nil or to == nil or to.value >= 1 then
		return 0
	end
	return math.max(0, math.round(EconomyRules.accrued(from, to.at) - to.value))
end

-- Whether the local character is at its own plate, or was a moment ago (Config/Effects.PlateStuds).
local function isAtPlate(): boolean
	local layout, here = OwnPlot.layout(ctx), OwnPlot.standing(ctx)
	if layout == nil or here == nil then
		return false
	end
	local plate, margin = layout.plate, 2 * EffectsConfig.PlateStuds
	local reach = { x = plate.size.x + margin, z = plate.size.z + margin }
	return WorldLayout.inRectangle(here, plate.center, reach)
end

-- Whether a beast of the pen was sold for one just like it: the pen came again and reads the same.
-- A beast sold at the door does not touch the pen.
local function wasSwapped(before: Seen, now: Seen): boolean
	local from, to = before.pen, now.pen
	return before.penSent ~= now.penSent and from ~= nil and to ~= nil and #from == #to
end

-- Tells what `entries`, which have just gone into the pen, are worth. A species that this client does not
-- know, after an update of the server, is no party.
local function tellParty(before: Seen, now: Seen, entries: { PenEntry })
	local pen, uncollected = now.pen, now.uncollected
	if pen == nil or uncollected == nil then
		return
	end
	for _, entry in pen do
		if not BeastRegistry.has(entry.species) then
			return
		end
	end
	local known, noted, due = before.collection, now.collection, now.due
	local owed: Collection.Obtained = before.due or {}
	local found = if known and noted and due then PartyRules.found(known, noted, owed, due) else 0
	local party = PartyRules.of(entries, pen, uncollected.rate, known, found)
	if party then
		partied:Fire(party)
	end
end

-- Tells the beasts that entered the cargo and those that left it for the pen. Returns whether one
-- was sold at the door: it left the cargo, it was the one that waited for room, coins came in and
-- the pen has no beast more.
local function tellCargo(before: Seen, now: Seen): boolean
	local cargoBefore, cargoNow = before.cargo, now.cargo
	local penBefore, penNow = before.pen, now.pen
	if not (cargoBefore and cargoNow and penBefore and penNow) then
		return false
	end
	for _, carried in missingIn(cargoNow, cargoBefore, idOf) do
		captured:Fire(carried.species)
	end
	local arrived = missingIn(penNow, penBefore, entryName)
	local waiting = if gained(before, now) > 0 then before.waiting else nil
	if waiting and #arrived == 0 and wasSwapped(before, now) then
		table.insert(arrived, waiting)
	end
	local wasSold, home = false, {}
	for _, carried in missingIn(cargoBefore, cargoNow, idOf) do
		local entry = takeSpecies(arrived, carried.species)
		if entry then
			table.insert(home, entry)
			delivered:Fire(carried.species, entry.size)
		elseif waiting and waiting.species == carried.species then
			wasSold = true
		end
	end
	tellParty(before, now, home)
	return wasSold
end

-- Tells the upgrades that went up, the marks of Speed passed and the rebirths. Returns whether the
-- player rebirthed.
local function tellProgress(before: Seen, now: Seen): boolean
	local levelsBefore, levelsNow = before.upgrades, now.upgrades
	if levelsBefore and levelsNow then
		for _, name in Economy.UpgradeNames do
			local from, to = levelsBefore[name], levelsNow[name]
			if type(from) == "number" and type(to) == "number" and to > from then
				upgraded:Fire(name)
			end
		end
	end
	local speedBefore, speedNow = before.speed, now.speed
	if speedBefore and speedNow then
		for _, mark in EffectsConfig.SpeedMarks do
			if speedBefore < mark and speedNow >= mark then
				speedStep:Fire(mark)
			end
		end
	end
	local rebirthsBefore, rebirthsNow = before.rebirths, now.rebirths
	if rebirthsBefore and rebirthsNow and rebirthsNow > rebirthsBefore then
		rebirthed:Fire(rebirthsNow)
		return true
	end
	return false
end

-- Compares the state with the last one seen and tells what happened in between. A message that
-- touches several keys is told once: after its first key there is nothing left to compare.
local function compare()
	local before, now = seen, look()
	seen = now
	local wasSold = tellCargo(before, now)
	-- A rebirth empties the plate too, and nobody collects those coins.
	if tellProgress(before, now) then
		return
	end
	local plate = fromPlate(before, now)
	if wasSold then
		collected:Fire(gained(before, now), true)
	elseif plate > 0 then
		-- Not the coins that came in: a pack or a purchase may have come in the same message.
		collected:Fire(plate, isAtPlate())
	end
end

-- Stores dependencies and creates state. Must not yield.
function Moments.init(context: ClientContext)
	ctx = context
end

-- Follows the state, starting from what already arrived, which is no moment.
function Moments.start()
	seen = look()
	for _, key in KEYS do
		connections:Connect(ctx.ClientState.changed(key), compare)
	end
	connections:Connect(ctx.WeatherView.Changed, function(kind: string?)
		weatherTurned:Fire(kind)
	end)
	local wonders = ctx.WonderControls
	connections:Connect(wonders.Appeared, function(view: Wonder.WonderView)
		wonderAppeared:Fire(view)
	end)
	connections:Connect(wonders.StarCalled, function(view: Wonder.StarView)
		starCalled:Fire(view)
	end)
	connections:Connect(wonders.StarFell, function(view: Wonder.StarView)
		starFell:Fire(view)
	end)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.MomentsController = Moments

return controller
