--!strict
-- Plate: the one loop of Pen. Every Config/Movement.ZoneCheckSeconds it looks where the server has
-- each player: whoever stands on the collect plate of their own plot collects (decision D62), the
-- cycle they step on it and then at most every CollectEverySeconds while they stay. Whoever has the
-- Auto Collect pass also collects every AutoCollectSeconds wherever they are. The same loop
-- brings each profile's pair up to date (Ledger.checkpoint). Each player runs in a pcall: one whose
-- pen throws is counted and warned about once, and the others go on.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local EconomyConfig = require(ReplicatedStorage.Shared.Config.Economy)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local ShopConfig = require(ReplicatedStorage.Shared.Config.Shop)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Ledger = require(script.Parent.Ledger)

type ServerContext = Context.ServerContext
type Session = Context.Session

-- What Plate asks of Pen: the profile of a ready session with its pen open, a collect, and a look at whoever
-- sleeps in its bed.
export type Hooks = {
	read profileOf: (session: Session) -> Profile.Profile?,
	read collect: (session: Session) -> number,
	read check: (session: Session, profile: Profile.Profile) -> (),
}

-- Whether the player stood on the plate at the last check, when they last collected on the
-- server's clock, when Auto Collect last did it for them, and whether a failure of theirs was
-- already warned about.
type Standing = { on: boolean, collectedAt: number?, autoAt: number?, warned: boolean }

local SCOPE = "Pen"

local Plate = {}

local ctx: ServerContext
local hooks: Hooks
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- The sessions the loop goes over. No other module writes it.
local standings: { [Session]: Standing } = {}
local lastCheck = 0

-- Whether the player of `session` collects at this check, on the plate or not as `on` says.
local function isDue(standing: Standing, on: boolean, now: number): boolean
	if not on then
		return false
	end
	local collectedAt = standing.collectedAt
	return not standing.on
		or collectedAt == nil
		or now - collectedAt >= EconomyConfig.CollectEverySeconds
end

-- Whether Auto Collect collects for the player of `session` at this check.
local function isAutoDue(session: Session, standing: Standing, now: number): boolean
	local shop: Context.ShopService? = ctx.Shop
	if shop == nil or not shop.hasPass(session, "AutoCollect") then
		return false
	end
	return standing.autoAt == nil or now - standing.autoAt >= ShopConfig.AutoCollectSeconds
end

-- One check of one player: the plate, Auto Collect and then the profile's pair.
local function checkOne(session: Session, standing: Standing)
	local profile = hooks.profileOf(session)
	if profile == nil then
		return
	end
	local position = ctx.Movement.positionOf(session)
	local on = position ~= nil and ctx.World.isOnCollectPlate(session, position)
	local now = ctx.deps.clock()
	if isDue(standing, on, now) and hooks.collect(session) > 0 then
		standing.collectedAt = now
	end
	standing.on = on
	if isAutoDue(session, standing, now) then
		standing.autoAt = now
		hooks.collect(session)
	end
	hooks.check(session, profile)
	Ledger.checkpoint(session, profile)
end

local function check()
	local now = ctx.deps.clock()
	if now - lastCheck < MovementConfig.ZoneCheckSeconds then
		return
	end
	lastCheck = now
	debug.profilebegin(SCOPE)
	for session, standing in standings do
		local ok, failure = pcall(checkOne, session, standing)
		if not ok then
			Log.count(SCOPE, "tick_failed")
			if not standing.warned then
				standing.warned = true
				Log.warn(SCOPE, `the pen of user {session.userId} failed: {tostring(failure)}`)
			end
		end
	end
	debug.profileend()
end

-- Stores the context and what Plate asks of Pen. Must not yield.
function Plate.init(context: ServerContext, penHooks: Hooks)
	ctx = context
	hooks = penHooks
end

-- Starts the loop on the frame signal.
function Plate.start()
	lastCheck = ctx.deps.clock()
	connections:Connect(ctx.deps.frame, check)
end

-- Adds `session` to the loop, off the plate.
function Plate.track(session: Session)
	if standings[session] == nil then
		standings[session] = { on = false, collectedAt = nil, autoAt = nil, warned = false }
	end
end

-- Takes `session` out of the loop.
function Plate.forget(session: Session)
	standings[session] = nil
end

return Plate
