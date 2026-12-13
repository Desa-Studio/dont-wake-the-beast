--!strict
-- Rebirth: the rebirths of each player (decision D73). The only module that writes
-- `profile.rebirths`; publishes each rebirth as Rebirthed. A skeleton until R001-T050 fills the
-- rebirth itself: it reads the profile and gives no carts yet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local rebirthed: Signal<Session, number> = Signal.new()

local Rebirth = {}

Rebirth.name = "Rebirth"

-- Fires after a rebirth with the number of rebirths the player has now.
Rebirth.Rebirthed = rebirthed

-- Stores dependencies and creates state. Must not yield.
function Rebirth.init(_context: ServerContext) end

-- Connects events and answers the Rebirth action; R001-T050 fills it.
function Rebirth.start() end

-- The rebirths the profile of `session` holds; 0 while the profile is not loaded.
function Rebirth.rebirthsOf(session: Session): number
	local profile = session.profile
	return if profile then profile.rebirths else 0
end

-- How many carts the rebirths of `session` give (decision D74). 0 until R001-T049 writes
-- RebirthRules.cartsFor and R001-T050 uses it.
function Rebirth.cartsOf(_session: Session): number
	return 0
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.RebirthService = Rebirth

return service
