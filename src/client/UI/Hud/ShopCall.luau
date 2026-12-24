--!strict
-- ShopCall: when the button of the shop pulses: while the player can buy the next step of the Speed
-- ladder, until they open the shop once.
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
	local function call()
		Pulse.toggle(pulse, scale, not opened and nextStepOnSale(ctx))
	end
	trove:Add(function()
		Pulse.toggle(pulse, scale, false)
	end)
	trove:Connect(ctx.ShopControls.Changed, call)
	trove:Connect(ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		if current == PANEL then
			opened = true
			call()
		end
	end)
	call()
end

return ShopCall
