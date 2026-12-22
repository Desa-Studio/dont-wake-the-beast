--!strict
-- HudLayout: where the pieces of the HUD that share a place go, so none covers another: the stack at
-- the top center (the Sleep bars, the cage of the cart, the barrier hint) and the folded HUD of a
-- phone, whose layer is too low for the columns of buttons of a bigger screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext

local SLEEP = Theme.Sizes.SleepBar
local BAR = Theme.Sizes.Bar.Size
local CART = Theme.Cart
local COMPACT = Theme.Compact

local HudLayout = {}

-- The width of the stack at the top center: an icon, a gap and a bar.
HudLayout.stackWidth = SLEEP.Icon + SLEEP.Gap + BAR.X

-- The height of one row of the Sleep bars with `count` beasts carried.
function HudLayout.sleepRowHeight(count: number): number
	local icon = if count >= SLEEP.PairFrom then SLEEP.PairIcon else SLEEP.Icon
	return math.max(BAR.Y, icon)
end

-- How many columns the Sleep bars of `count` beasts take.
function HudLayout.sleepColumns(count: number): number
	return if count >= SLEEP.PairFrom then 2 else 1
end

-- How far from the top of the HUD the piece under the Sleep bars of `count` beasts goes.
function HudLayout.underSleep(count: number): number
	local rows = math.ceil(count / HudLayout.sleepColumns(count))
	return SLEEP.Top + rows * (HudLayout.sleepRowHeight(count) + SLEEP.Gap)
end

-- The same for the piece under the row of the cart, which shows while it is out or broken.
function HudLayout.underCart(ctx: ClientContext): number
	local top = HudLayout.underSleep(#ctx.TripControls.cargo())
	local cart = ctx.CartControls.view()
	return if cart and cart.mode ~= "parked" then top + SLEEP.Icon + CART.Gap else top
end

-- Whether `layer`, the root of the HUD, is as low as a phone's. A layer without a size yet is not.
function HudLayout.isCompact(layer: Instance): boolean
	if not layer:IsA("GuiObject") then
		return false
	end
	local scale = layer:FindFirstChildWhichIsA("UIScale")
	local height = layer.AbsoluteSize.Y / (if scale then scale.Scale else 1)
	return height > 0 and height < COMPACT.Height
end

-- Calls `place` now and each time `layer` changes size, with whether it is a phone's.
function HudLayout.follow(layer: Instance, trove: Packages.Trove, place: (compact: boolean) -> ())
	if layer:IsA("GuiObject") then
		trove:Connect(layer:GetPropertyChangedSignal("AbsoluteSize"), function()
			place(HudLayout.isCompact(layer))
		end)
	end
	place(HudLayout.isCompact(layer))
end

return HudLayout
