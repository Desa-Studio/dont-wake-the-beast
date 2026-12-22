--!strict
-- Vip: puts the tag of the VIP pass on the player who has it, for every client to show it in the
-- chat. What the pass gives in coins and Speed is in Shop and Treadmill. It does nothing while
-- Config/Shop has no `Vip` pass, which is how the cut `vip` leaves it out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

local TAG = "VIP"

local Vip = {}

Vip.name = "Vip"

local ctx: Context.ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()

-- Gives or takes the tag of the player of `session`, as their pass says now.
local function refresh(session: Session)
	local setChatTag = ctx.deps.setChatTag
	if setChatTag then
		setChatTag(session.player, if ctx.Shop.hasPass(session, "Vip") then TAG else nil)
	end
end

-- Stores dependencies. Must not yield.
function Vip.init(context: Context.ServerContext)
	ctx = context
end

-- Follows the passes. The tag needs no profile; SessionReady and the loop cover a pass that was
-- read before this module listened.
function Vip.start()
	connections:Connect(ctx.Shop.BonusChanged, refresh)
	connections:Connect(ctx.PlayerSession.SessionReady, refresh)
	for _, session in ctx.PlayerSession.all() do
		refresh(session)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.VipService = Vip

return service
