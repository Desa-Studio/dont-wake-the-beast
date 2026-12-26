--!strict
-- ShopCall: when the button of the shop pulses: only in the visit where the tutorial ends, which is when the
-- button comes, while the player can buy the next step of the Speed ladder and until they open the shop once
-- (spec 012, AP). In every other visit it is still: a call that never goes says nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)

type ClientContext = ClientContext.ClientContext

local PANEL: ClientContext.PanelName = "Shop"

local ShopCall = {}

-- Whether the player can buy the step of the Speed ladder after the one they are on.
local function nextStepOnSale(ctx: ClientContext): boolean
	local key = ShopRules.keyOf(ctx.ShopControls.view().step + 1)
	return key ~= nil and ctx.ShopControls.isForSale(key)
end

-- Has `scale` call for as long as `trove` lives.
function ShopCall.follow(scale: UIScale, ctx: ClientContext, trove: Packages.Trove)
	local pulse: Pulse.Holder = {}
	local opened = false
	-- Whether the player was in the tutorial in this visit.
	local wasLearning = false
	local function call()
		local isLearning = ctx.ClientState.get("tutorial") ~= nil
		wasLearning = wasLearning or isLearning
		local isNew = wasLearning and not isLearning
		Pulse.toggle(pulse, scale, isNew and not opened and nextStepOnSale(ctx), Pulse.Turns.Shop)
	end
	trove:Add(function()
		Pulse.toggle(pulse, scale, false)
	end)
	trove:Connect(ctx.ShopControls.Changed, call)
	trove:Connect(ctx.ClientState.changed("tutorial"), call)
	trove:Connect(ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		if current == PANEL then
			opened = true
			call()
		end
	end)
	call()
end

return ShopCall
