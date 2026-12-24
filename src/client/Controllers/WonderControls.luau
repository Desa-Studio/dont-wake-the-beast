--!strict
-- WonderControls: what the client knows of the rare beasts that sleep somewhere and of the star about to
-- fall on one (spec 007, J4). It reads the state keys `wonders` and `star`, checks their shape and says
-- what of them is news; Moments hands that on.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Wonders)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Wonder = require(ReplicatedStorage.Shared.Types.Wonder)

type ClientContext = ClientContext.ClientContext
type StarView = Wonder.StarView
type WonderView = Wonder.WonderView
-- Reason: a value that crossed the wire; each field is checked before it is kept.
type Fields = { [string]: any }

local KINDS: { [string]: Wonder.Kind } = {
	Golden = "Golden",
	Crystal = "Crystal",
	Shadow = "Shadow",
	Legendary = "Legendary",
}
table.freeze(KINDS)
-- The fields of each that are a text and a number.
local TEXTS = table.freeze({ "id", "species", "biome" })
local NUMBERS = table.freeze({ "x", "z", "at" })

local appeared: Packages.Signal<WonderView> = Signal.new()
local starCalled: Packages.Signal<StarView> = Signal.new()
local starFell: Packages.Signal<StarView> = Signal.new()

local WonderControls = {}

WonderControls.name = "WonderControls"

-- Fires with a rare beast that has just come.
WonderControls.Appeared = appeared
-- Fires with a star when it is called, and when it falls.
WonderControls.StarCalled = starCalled
WonderControls.StarFell = starFell

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local wonders: { WonderView } = {}
local star: StarView? = nil
-- When the last star called and the last one that fell fall: the server tells of each more than once.
local calledAt, fellAt = -math.huge, -math.huge

-- Whether what came at `at`, on the clock shared with the server, is news.
local function isFresh(at: number): boolean
	local serverTime = ctx.deps.serverTime
	return serverTime ~= nil and serverTime() - at <= Config.FreshSeconds
end

-- Reads a table of the texts and numbers both views have, or nil.
local function fieldsOf(value: unknown): Fields?
	if type(value) ~= "table" then
		return nil
	end
	local fields = value :: Fields
	for _, name in TEXTS do
		if type(fields[name]) ~= "string" then
			return nil
		end
	end
	for _, name in NUMBERS do
		if type(fields[name]) ~= "number" then
			return nil
		end
	end
	return fields
end

local function wonderOf(value: unknown): WonderView?
	local fields = fieldsOf(value)
	local kind = if fields then KINDS[fields.kind] else nil
	if fields == nil or kind == nil then
		return nil
	end
	local view: WonderView = {
		id = fields.id,
		species = fields.species,
		kind = kind :: Wonder.Kind,
		biome = fields.biome,
		x = fields.x,
		z = fields.z,
		at = fields.at,
		fell = fields.fell == true,
	}
	return table.freeze(view)
end

local function starOf(value: unknown): StarView?
	local fields = fieldsOf(value)
	if fields == nil then
		return nil
	end
	local kind = if type(fields.kind) == "string" then KINDS[fields.kind] else nil
	local view: StarView = {
		id = fields.id,
		species = fields.species,
		biome = fields.biome,
		x = fields.x,
		z = fields.z,
		at = fields.at,
		kind = if kind == "Legendary" then nil else kind,
	}
	return table.freeze(view)
end

local function onWonders(value: unknown)
	local known: { [string]: boolean } = {}
	for _, view in wonders do
		known[view.id] = true
	end
	local now: { WonderView } = {}
	for _, item in if type(value) == "table" then value :: { unknown } else {} do
		local view = wonderOf(item)
		if view then
			table.insert(now, view)
		end
	end
	wonders = now
	for _, view in now do
		if not known[view.id] and isFresh(view.at) then
			appeared:Fire(view)
		end
	end
end

local function onStar(value: unknown)
	local view = starOf(value)
	star = view
	if view == nil then
		return
	end
	if view.kind == nil and view.at ~= calledAt then
		calledAt = view.at
		starCalled:Fire(view)
	elseif view.kind and view.at ~= fellAt and isFresh(view.at) then
		fellAt = view.at
		starFell:Fire(view)
	end
end

-- Stores dependencies and creates state. Must not yield.
function WonderControls.init(context: ClientContext)
	ctx = context
end

-- Follows the state keys `wonders` and `star`, starting from what already arrived.
function WonderControls.start()
	local state = ctx.ClientState
	connections:Connect(state.changed("wonders"), onWonders)
	connections:Connect(state.changed("star"), onStar)
	onWonders(state.get("wonders"))
	onStar(state.get("star"))
end

-- The rare beasts that sleep now. Nobody changes the list: the next one is another.
function WonderControls.all(): { WonderView }
	return wonders
end

-- The star on its way or that has just fallen, or nil.
function WonderControls.star(): StarView?
	return star
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.WonderControlsController = WonderControls

return controller
