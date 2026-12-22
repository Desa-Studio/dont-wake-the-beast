--!strict
-- BiomeControls: what the biomes panel, the barriers and the Legendary announcement read and ask
-- for: the open biomes, buying one and the Legendary alive (decisions D78 and D81). It reads the
-- state keys `biomes` and `legendary`, checks their shape, and turns a purchase into a request.
-- One purchase waits at a time: a double tap sends one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local BiomeTypes = require(ReplicatedStorage.Shared.Types.Biome)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext
type LegendaryView = BiomeTypes.LegendaryView
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "BiomeControls"
-- The biome every player has open from the start.
local FIRST: string = BiomeTypes.Names[1]

local changed: Signal<> = Signal.new()
local legendaryChanged: Signal<LegendaryView?> = Signal.new()
local refused: Signal<string> = Signal.new()
local buyingChanged: Signal<string?> = Signal.new()
local bought: Signal<string> = Signal.new()

local BiomeControls = {}

BiomeControls.name = "BiomeControls"

-- Fires when the open biomes changed.
BiomeControls.Changed = changed
-- Fires with the Legendary alive, or nil when there is none any more, on every message about it.
BiomeControls.LegendaryChanged = legendaryChanged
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
local waiting: string? = nil

local function setBuying(biome: string?)
	waiting = biome
	buyingChanged:Fire(biome)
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
	local biome = waiting
	if biome and BiomeControls.isOpen(biome) then
		setBuying(nil)
		bought:Fire(biome)
	end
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
	return table.freeze({ species = species, biome = biome })
end

local function onLegendary(value: unknown)
	local view = viewOf(value)
	if value ~= nil and view == nil then
		Log.warn(SCOPE, "ignored a legendary state without a species and a biome")
		return
	end
	legendary = view
	legendaryChanged:Fire(view)
end

-- Stores dependencies and creates state. Must not yield.
function BiomeControls.init(context: ClientContext)
	ctx = context
end

-- Follows the state keys `biomes` and `legendary`, starting from what already arrived.
function BiomeControls.start()
	local state = ctx.ClientState
	connections:Connect(state.changed("biomes"), onBiomes)
	connections:Connect(state.changed("legendary"), onLegendary)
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

-- The biome whose purchase waits, or nil.
function BiomeControls.buying(): string?
	return waiting
end

-- Asks the server to open `biome` for coins, unless another purchase still waits. Its answer and
-- the state that shows the biome open come apart, so an accepted purchase waits for the state.
function BiomeControls.buy(biome: string)
	if waiting then
		return
	end
	setBuying(biome)
	task.spawn(function()
		local result = ctx.NetClient.request("BuyBiome", { name = biome })
		if result.ok then
			return
		end
		if waiting == biome then
			setBuying(nil)
		end
		refused:Fire(result.code)
	end)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.BiomeControlsController = BiomeControls

return controller
