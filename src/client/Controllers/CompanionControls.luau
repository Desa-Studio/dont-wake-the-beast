--!strict
-- CompanionControls: which beast of the own pen follows the player, as the server says it on their Player
-- (Services/Companions), and the request for another one (spec 007, M1). A choice that fails changes
-- nothing: whoever shows it goes back to what follows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Companions)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local CompanionRules = require(ReplicatedStorage.Shared.Rules.CompanionRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext

local SCOPE = "CompanionControls"
local KEY = Config.Attributes.Key
local REQUEST = "choose"

local changed: Packages.Signal<> = Signal.new()
local refused: Packages.Signal<string> = Signal.new()

local CompanionControls = {}

CompanionControls.name = "CompanionControls"

-- Fires when who follows, or who was asked for, may be another one.
CompanionControls.Changed = changed

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local requests: Requests.Requests
local asked: string? = nil

-- What the server wrote on the own Player, or nil before there is one.
local function own(): Instance?
	local players, me = ctx.deps.players, ctx.deps.userId
	return if players and me then players()[me] else nil
end

-- Stores dependencies. Must not yield.
function CompanionControls.init(context: ClientContext)
	ctx = context
	requests = Requests.new(context, changed, refused)
end

-- Follows what the server writes on the own Player.
function CompanionControls.start()
	connections:Connect(refused, function(code: string)
		Log.warn(SCOPE, `the server refused a companion: {code}`)
	end)
	local player = own()
	if player then
		connections:Connect(player:GetAttributeChangedSignal(KEY), function()
			changed:Fire()
		end)
	end
end

-- The key of the beast that follows the player now, or nil without any.
function CompanionControls.current(): string?
	local player = own()
	local key = if player then player:GetAttribute(KEY) else nil
	return if type(key) == "string" then key else nil
end

-- The key of the beast that was asked for and waits for the server, or nil.
function CompanionControls.waiting(): string?
	return if requests:isWaiting(REQUEST) then asked else nil
end

-- Asks the server to have a beast like `entry` follow, unless one does or a request waits.
function CompanionControls.choose(entry: Economy.PenEntry)
	local key = CompanionRules.keyOf(entry)
	if key == CompanionControls.current() or requests:isWaiting(REQUEST) then
		return
	end
	asked = key
	requests:ask(REQUEST, {
		action = "SetCompanion",
		args = { species = entry.species, mutation = entry.mutation },
	})
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.CompanionControlsController = CompanionControls

return controller
