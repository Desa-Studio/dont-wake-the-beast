--!strict
-- HudLayout: where the pieces of the HUD that share a place go, so none covers another: the stack at
-- the top center (the Sleep bars, the cage of the cart, the barrier hint), the counters under Roblox's
-- list of players and the folded HUD of a phone, whose layer is too low for the columns of buttons of a
-- bigger screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext

local SLEEP = Theme.Sizes.SleepBar
local BAR = Theme.Sizes.Bar.Size
local CART = Theme.Cart
local COMPACT = Theme.Compact
local COUNTER = Theme.Panels.Counter
local COUNTER_GAP = Theme.Progress.Counter.Gap
local LIST = Theme.PlayerList

-- The name of the screen that offers a Second Chance, which others make room for.
local OFFER = "SecondChanceButton"

local HudLayout = {}

HudLayout.offer = OFFER

-- The width of the stack at the top center: an icon, a gap and a bar.
HudLayout.stackWidth = SLEEP.Icon + SLEEP.Gap + BAR.X

-- The side of the icon of the Sleep bars with `count` beasts carried and the gap under each row; the
-- rows of a bigger cart are tighter on a phone, to end over Calm.
function HudLayout.sleepRow(count: number, compact: boolean): (number, number)
	if count < SLEEP.PairFrom then
		return SLEEP.Icon, SLEEP.Gap
	end
	return if compact then COMPACT.PairIcon else SLEEP.PairIcon,
		if compact then COMPACT.Gap else SLEEP.Gap
end

-- How many columns the Sleep bars of `count` beasts take.
function HudLayout.sleepColumns(count: number): number
	return if count >= SLEEP.PairFrom then 2 else 1
end

-- How far from the top of the HUD the piece under the Sleep bars of `count` beasts goes.
function HudLayout.underSleep(count: number, compact: boolean): number
	local rows = math.ceil(count / HudLayout.sleepColumns(count))
	local icon, gap = HudLayout.sleepRow(count, compact)
	return SLEEP.Top + rows * (math.max(BAR.Y, icon) + gap)
end

-- The same for the piece under the row of the cart, which shows while it is out or broken.
function HudLayout.underCart(ctx: ClientContext, compact: boolean): number
	local top = HudLayout.underSleep(#ctx.TripControls.cargo(), compact)
	local cart = ctx.CartControls.view()
	return if cart and cart.mode ~= "parked" then top + SLEEP.Icon + CART.Gap else top
end

-- The scale App gives `layer`, the root of the HUD.
local function scaleOf(layer: Instance): number
	local scale = layer:FindFirstChildWhichIsA("UIScale")
	return if scale then scale.Scale else 1
end

-- The size of `layer`, the root of the HUD, in its own px; zero while it has none.
function HudLayout.sizeOf(layer: Instance): Vector2
	if not layer:IsA("GuiObject") then
		return Vector2.zero
	end
	return layer.AbsoluteSize / scaleOf(layer)
end

-- Whether `layer`, the root of the HUD, is as low as a phone's. A layer without a size yet is not.
function HudLayout.isCompact(layer: Instance): boolean
	local height = HudLayout.sizeOf(layer).Y
	return height > 0 and height < COMPACT.Height
end

-- How far from the top of `layer` the counters start when Roblox's list of players takes their corner;
-- nil where they keep it, for lack of room: on a touch screen, whose Calm is higher, and in a low window.
function HudLayout.underList(layer: Instance, ctx: ClientContext): number?
	local preferredInput = ctx.deps.preferredInput
	local touched = preferredInput ~= nil and preferredInput() == Enum.PreferredInput.Touch
	local top = LIST.Bottom / scaleOf(layer) + COUNTER.Margin
	local bottom = top + 2 * COUNTER.Size.Y + COUNTER_GAP
	local hasRoom = bottom + LIST.Under <= HudLayout.sizeOf(layer).Y
	return if hasRoom and not touched then top else nil
end

-- Puts `counter`, a pill of the top right corner with `above` of them over it, in its place on `layer`.
function HudLayout.placeCounter(counter: Frame, layer: Instance, ctx: ClientContext, above: number)
	local top = HudLayout.underList(layer, ctx) or COUNTER.Margin
	local y = top + above * (COUNTER.Size.Y + COUNTER_GAP)
	counter.AnchorPoint = Vector2.new(1, 0)
	counter.Position = UDim2.new(1, -COUNTER.Margin, 0, y)
	counter.Size = UDim2.fromOffset(COUNTER.Size.X, COUNTER.Size.Y)
end

-- Folds Roblox's list of players each time the counters go to its corner: when `layer` gets its first
-- size, if they find no room under it, when a window gets too low for them, and when the player goes from
-- a mouse to a finger. While they stay there it is not folded again: then it is the player who opened it over them.
function HudLayout.foldList(layer: Instance, ctx: ClientContext, trove: Packages.Trove)
	local isCornered = false
	HudLayout.followCorner(layer, ctx, trove, function()
		if HudLayout.sizeOf(layer).Y <= 0 then
			return
		end
		local wasCornered = isCornered
		isCornered = HudLayout.underList(layer, ctx) == nil
		local fold = ctx.deps.foldPlayerList
		if fold and isCornered and not wasCornered then
			fold()
		end
	end)
end

-- Whether the offer of a Second Chance shows on `layer`. The player may close it before its window ends.
function HudLayout.offerShows(layer: Instance): boolean
	local offer = layer:FindFirstChild(OFFER)
	return offer ~= nil and offer:IsA("GuiObject") and offer.Visible
end

-- How many times as big a piece that is read in a moment goes on `layer`: more on a tall one, that of a
-- PC, since App grows a layer less than the screen.
function HudLayout.growth(layer: Instance): number
	local tall = Theme.Guide.Tall
	return if HudLayout.sizeOf(layer).Y >= tall.Height then tall.Scale else 1
end

-- A frame that covers `root`, of `layer`, and the function that draws what hangs from it so many times
-- as big.
function HudLayout.grower(root: Frame): (Frame, (times: number) -> ())
	local frame = Layers.frame("Grower", root)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Name = "Growth"
	scale.Parent = frame
	return frame,
		function(times: number)
			scale.Scale = times
			frame.Size = UDim2.fromScale(1 / times, 1 / times)
		end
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

-- Calls `place` now, each time `layer` changes size and each time the player changes device: what
-- HudLayout.underList answers depends on both.
function HudLayout.followCorner(
	layer: Instance,
	ctx: ClientContext,
	trove: Packages.Trove,
	place: () -> ()
)
	HudLayout.follow(layer, trove, function()
		place()
	end)
	local onPreferredInput = ctx.deps.onPreferredInput
	if onPreferredInput then
		local stop = onPreferredInput(place)
		trove:Add(function()
			stop()
		end)
	end
end

return HudLayout
