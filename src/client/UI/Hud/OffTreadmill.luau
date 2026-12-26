--!strict
-- OffTreadmill: when a player who trains has something to do elsewhere, and how a press takes them there (spec 012, BK).
-- Up to the first rebirth a trip goes between any two stretches of the treadmill: the line of goals says it then, Stop
-- calls and what they train for is silent, or who does as they are told would train on for minutes. After that the
-- player knows the game, and training for long is what the next rebirth asks for.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)

type ClientContext = ClientContext.ClientContext

-- How long the treadmill may take to let go of who asked for it.
local LEAVE_SECONDS = 3

local OffTreadmill = {}

-- What stops waiting for the treadmill to let go of who asked last.
local forget: (() -> ())? = nil

-- Whether the player has the coins for any upgrade.
local function canBuy(ctx: ClientContext): boolean
	local economy = ctx.EconomyControls
	-- Reason: UpgradeLevels has a field per upgrade name; read here by them.
	local levels = (economy.upgrades() :: any) :: { [string]: number }
	for _, name in Economy.UpgradeNames do
		local input = {
			name = name,
			level = levels[name],
			coins = economy.coins(),
			hasCart = ctx.CartControls.view() ~= nil,
		}
		if UpgradeRules.canBuy(input) then
			return true
		end
	end
	return false
end

-- Whether a player who trains is asked for something that is done off the treadmill, and can do it now.
function OffTreadmill.isDue(ctx: ClientContext): boolean
	local view = ctx.GoalControls.view()
	if
		view == nil
		or view.isMet
		or ctx.ProgressControls.training() == nil
		or ctx.ProgressControls.rebirths() > 0
	then
		return false
	end
	local goal = view.goal
	-- What a rebirth asks for is Speed.
	return goal.Place ~= "Treadmill"
		and goal.Kind ~= "rebirths"
		and (goal.Kind ~= "upgrades" or canBuy(ctx))
end

-- Does `act` at once or, for a player who trains, once they are off the treadmill, which it asks for: from there
-- nobody follows an arrow.
function OffTreadmill.leave(ctx: ClientContext, act: () -> ())
	if forget then
		forget()
	end
	local progress, clock = ctx.ProgressControls, ctx.deps.clock or os.clock
	if progress.training() == nil then
		act()
		return
	end
	local limit = clock() + LEAVE_SECONDS
	local connection = progress.TrainingChanged:Connect(function()
		if progress.training() ~= nil then
			return
		end
		if forget then
			forget()
		end
		if clock() <= limit then
			act()
		end
	end)
	forget = function()
		forget = nil
		connection:Disconnect()
	end
	progress.dismount()
end

return OffTreadmill
