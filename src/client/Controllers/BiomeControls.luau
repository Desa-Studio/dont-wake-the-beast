--!strict
-- BiomeControls: what the biomes panel, the barriers and the Legendary announcement read and ask
-- for: the open biomes, buying one and the Legendary alive (decisions D78 and D81). It reads the
-- state keys `biomes`, `legendary` and `legendaryStory`, checks their shape, and turns a purchase into a request.
-- One purchase waits at a time: a double tap sends one. An answer that does not come is not waited for
-- forever (Infra/Requests).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local BiomeTypes = require(ReplicatedStorage.Shared.Types.Biome)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext
type LegendaryView = BiomeTypes.LegendaryView
type LegendaryStory = BiomeTypes.LegendaryStory
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "BiomeControls"
-- The biome every player has open from the start.
local FIRST: string = BiomeTypes.Names[1]

local changed: Signal<> = Signal.new()
local legendaryChanged: Signal<LegendaryView?> = Signal.new()
local legendaryStory: Signal<LegendaryStory> = Signal.new()
local refused: Signal<string> = Signal.new()
local buyingChanged: Signal<string?> = Signal.new()
local bought: Signal<string> = Signal.new()
-- Fires when a request starts to wait and when it stops.
local waitingChanged: Signal<> = Signal.new()

local BiomeControls = {}

BiomeControls.name = "BiomeControls"

-- Fires when the open biomes changed.
BiomeControls.Changed = changed
-- Fires with the Legendary alive, or nil when there is none any more, on every message about it.
BiomeControls.LegendaryChanged = legendaryChanged
-- Fires with each step of the story of a Legendary: who caught it, that it got away, who got it home.
BiomeControls.LegendaryStory = legendaryStory
-- Fires with the code of the server's refusal of a purchase.
BiomeControls.Refused = refused
-- Fires with the biome whose purchase waits, or nil once none does.
BiomeControls.BuyingChanged = buyingChanged
-- Fires with a biome the player has just bought, once the server shows it open.
BiomeControls.Bought = bought

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local open: { string } = { FIRST }
local legendary: LegendaryView? = nil
local requests: Requests.Requests
-- The biome of the last purchase, those asked for and not open yet, and those the server accepted.
local asked: string? = nil
local wanted: { [string]: boolean } = {}
local accepted: { [string]: boolean } = {}
-- What `buying` answered when BuyingChanged fired last.
local told: string? = nil

-- Fires BuyingChanged if `buying` answers something else than the last time.
local function tellBuying()
	local biome = BiomeControls.buying()
	if biome ~= told then
		told = biome
		buyingChanged:Fire(biome)
	end
end

-- Reads a list of names that crossed the wire, or returns nil when it is not one.
local function namesOf(value: unknown): { string }?
	if type(value) ~= "table" then
		return nil
	end
	local names: { string } = {}
	-- Reason: the value crossed the wire; each entry is checked before it is kept.
	for _, name in value :: { [unknown]: unknown } do
		if type(name) ~= "string" then
			return nil
		end
		table.insert(names, name)
	end
	return names
end

local function onBiomes(value: unknown)
	local names = if value == nil then { FIRST } else namesOf(value)
	if names == nil then
		Log.warn(SCOPE, "ignored a biomes state that is not a list of names")
		return
	end
	open = names
	changed:Fire()
	tellBuying()
	for _, biome in open do
		if wanted[biome] then
			wanted[biome] = nil
			bought:Fire(biome)
		end
	end
end

-- Whether `value` is a number of the world (NaN compares false).
local function isPlace(value: unknown): boolean
	return type(value) == "number" and math.abs(value) < math.huge
end

-- Reads a Legendary that crossed the wire, or returns nil when it is not one.
local function viewOf(value: unknown): LegendaryView?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local species, biome = fields.species, fields.biome
	if type(species) ~= "string" or type(biome) ~= "string" then
		return nil
	end
	if fields.at == nil then
		return table.freeze({ species = species, biome = biome })
	end
	local at: { [string]: any } = if type(fields.at) == "table" then fields.at :: any else {}
	if not (isPlace(at.x) and isPlace(at.z)) then
		return nil
	end
	return table.freeze({ species = species, biome = biome, at = { x = at.x, z = at.z } })
end

local function onLegendary(value: unknown)
	local view = viewOf(value)
	if value ~= nil and view == nil then
		Log.warn(SCOPE, "ignored a legendary state without a species, a biome or a place")
		return
	end
	legendary = view
	legendaryChanged:Fire(view)
end

-- Reads a step of the story of a Legendary that crossed the wire, or returns nil when it is not one.
local function storyOf(value: unknown): LegendaryStory?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local number, stage, species = fields.number, fields.stage, fields.species
	local who, biome, plot = fields.who, fields.biome, fields.plot
	local hasTexts = type(species) == "string" and type(who) == "string"
	if type(number) ~= "number" or not hasTexts or (biome ~= nil and type(biome) ~= "string") then
		return nil
	end
	if stage ~= "caught" and stage ~= "escaped" and stage ~= "home" then
		return nil
	end
	return table.freeze({
		number = number,
		stage = stage :: BiomeTypes.LegendaryStage,
		species = species :: string,
		who = who :: string,
		biome = biome :: string?,
		plot = if type(plot) == "number" then plot else nil,
	})
end

local function onStory(value: unknown)
	local story = storyOf(value)
	if story then
		legendaryStory:Fire(story)
	elseif value ~= nil then
		Log.warn(SCOPE, "ignored a step of the story of the Legendary that is not whole")
	end
end

-- Stores dependencies and creates state. Must not yield.
function BiomeControls.init(context: ClientContext)
	ctx = context
	requests = Requests.new(context, waitingChanged, refused)
end

-- Follows the state keys `biomes` and `legendary`, starting from what already arrived.
function BiomeControls.start()
	local state = ctx.ClientState
	connections:Connect(waitingChanged, tellBuying)
	connections:Connect(state.changed("biomes"), onBiomes)
	connections:Connect(state.changed("legendary"), onLegendary)
	-- What was told before the player joined is no news: only what comes from now on.
	connections:Connect(state.changed("legendaryStory"), onStory)
	onBiomes(state.get("biomes"))
	onLegendary(state.get("legendary"))
end

-- The open biomes, Meadow first.
function BiomeControls.owned(): { string }
	return table.clone(open)
end

-- Whether `biome` is open to the local player.
function BiomeControls.isOpen(biome: string): boolean
	return table.find(open, biome) ~= nil
end

-- The Legendary alive, or nil while there is none.
function BiomeControls.legendary(): LegendaryView?
	return legendary
end

-- The biome whose purchase waits, or nil. The answer and the state that shows the biome open come
-- apart, in any order: an accepted purchase waits for the state.
function BiomeControls.buying(): string?
	local biome = asked
	if biome == nil or BiomeControls.isOpen(biome) then
		return nil
	end
	return if accepted[biome] or requests:isWaiting(biome) then biome else nil
end

-- Notes what the server answered to a purchase of `biome`. A refusal that comes late says nothing: the
-- player may have asked again meanwhile.
local function onAnswer(biome: string, result: Context.ActionResult, isLate: boolean)
	if result.ok then
		accepted[biome] = true
		tellBuying()
	elseif not isLate and not BiomeControls.isOpen(biome) then
		wanted[biome] = nil
		refused:Fire(result.code)
	end
end

-- Asks the server to open `biome` for coins, unless it is open or another purchase still waits.
function BiomeControls.buy(biome: string)
	if BiomeControls.buying() or BiomeControls.isOpen(biome) then
		return
	end
	asked = biome
	wanted[biome] = true
	requests:ask(biome, {
		action = "BuyBiome",
		args = { name = biome },
		about = biome,
		onAnswer = function(result: Context.ActionResult, isLate: boolean)
			onAnswer(biome, result, isLate)
		end,
	})
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.BiomeControlsController = BiomeControls

return controller
