--!strict
-- HudLayout: where the pieces of the HUD that share a place go, so none covers another: the buttons at
-- the left edge with the counters under them, the stack at the top center (the Sleep bars, the cage of
-- the cart, the barrier hint) and the folded HUD of a phone, whose buttons are tiles in a row and whose
-- counters go to the top right corner.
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
local BUTTONS = Theme.Hud.Buttons
local COUNTER = Theme.Hud.Counter
local SPEECH = Theme.Hud.Speech
-- How far from the left edge of a big layer the Energy Drink ends, with its gap.
local DRINK_RIGHT = COUNTER.Margin
	+ COUNTER.Size.X
	+ 2 * COUNTER.Gap
	+ Theme.Progress.Drink.Button.X

-- The name of the screen that offers a Second Chance, which others make room for.
local OFFER = "SecondChanceButton"
local BARRIER = "BarrierHint"
-- The Train and Stop button, which has the bottom center of a phone while it shows.
local PROMPT = "TreadmillPrompt"

local HudLayout = {}

HudLayout.offer = OFFER

-- The width of the stack at the top center: an icon, a gap and a bar.
HudLayout.stackWidth = SLEEP.Icon + SLEEP.Gap + BAR.X

-- The side of the icon of the Sleep bars with `count` beasts carried and the gap under each row; the
-- rows of a bigger cart are tighter on a phone, to end over Calm.
function HudLayout.sleepRow(count: number, compact: boolean): (number, number)
	if HudLayout.sleepColumns(count, compact) == 1 then
		return SLEEP.Icon, SLEEP.Gap
	end
	return if compact then COMPACT.PairIcon else SLEEP.PairIcon,
		if compact then COMPACT.Gap else SLEEP.Gap
end

-- Whether the Sleep bars of `count` beasts go in one row that shows whole only those in danger
-- (SleepFoldRules): on a phone, the ones of a bigger cart are too many to read.
function HudLayout.sleepFolds(count: number, compact: boolean): boolean
	return compact and count >= COMPACT.FoldFrom
end

-- How many columns the Sleep bars of `count` beasts take, those that fold aside. On a phone two go side by
-- side already.
function HudLayout.sleepColumns(count: number, compact: boolean): number
	return if count >= (if compact then COMPACT.PairFrom else SLEEP.PairFrom) then 2 else 1
end

-- How wide the Sleep bars of `count` beasts are: the row they fold in takes all that the buttons of the
-- smallest phone leave.
function HudLayout.sleepWidth(count: number, compact: boolean): number
	return if HudLayout.sleepFolds(count, compact) then COMPACT.FoldWidth else HudLayout.stackWidth
end

-- How tall the row of the cart is: on a phone, as tall as those of the beasts.
function HudLayout.cartRow(compact: boolean): number
	return if compact then COMPACT.PairIcon else SLEEP.Icon
end

-- How far from the top of the HUD the piece under the Sleep bars of `count` beasts goes.
function HudLayout.underSleep(count: number, compact: boolean): number
	local rows = if HudLayout.sleepFolds(count, compact)
		then 1
		else math.ceil(count / HudLayout.sleepColumns(count, compact))
	local icon, gap = HudLayout.sleepRow(count, compact)
	return SLEEP.Top + rows * (math.max(BAR.Y, icon) + gap)
end

-- The same for the piece under the row of the cart, which shows while it is out or broken.
function HudLayout.underCart(ctx: ClientContext, compact: boolean): number
	local top = HudLayout.underSleep(#ctx.TripControls.cargo(), compact)
	local cart = ctx.CartControls.view()
	return if cart and cart.mode ~= "parked"
		then top + HudLayout.cartRow(compact) + CART.Gap
		else top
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

-- How far from the left edge of the HUD the buttons that always show end, on a phone's layer or on a
-- bigger one.
function HudLayout.buttonsRight(compact: boolean): number
	if not compact then
		return BUTTONS.Margin + BUTTONS.Size.X
	end
	return BUTTONS.Margin + 2 * (BUTTONS.Tile.Size.X + BUTTONS.Gap) + BUTTONS.Menu.Size.X
end

-- How wide a piece at the top center of `layer` may be, up to `wanted`, to stay clear of those buttons:
-- the one rule of what shares that place (the toasts, the Second Chance and the hints).
function HudLayout.widthBeside(layer: Instance, wanted: number): number
	local width = HudLayout.sizeOf(layer).X
	if width == 0 then
		return wanted
	end
	local taken = HudLayout.buttonsRight(HudLayout.isCompact(layer)) + BUTTONS.Clear
	return math.min(wanted, width - 2 * taken)
end

-- How far from the top of a layer what now and then goes under the buttons starts: the tile of the cart or
-- of a barrier on a phone and, on a bigger layer, under the counters.
local function underButtons(compact: boolean): number
	return if compact
		then BUTTONS.Margin + BUTTONS.Tile.Size.Y + BUTTONS.Gap
		else Theme.Cart.ButtonTop
end

-- Puts `piece` under the buttons of `layer`, as large as `wanted` or as a tile on a phone. It keeps its
-- middle there, so a pulse grows it evenly.
function HudLayout.placeUnder(piece: GuiObject, layer: Instance, wanted: Vector2)
	local compact = HudLayout.isCompact(layer)
	local size = if compact then COMPACT.Cart else wanted
	piece.AnchorPoint = Vector2.new(0.5, 0.5)
	piece.Size = UDim2.fromOffset(size.X, size.Y)
	piece.Position =
		UDim2.fromOffset(BUTTONS.Margin + size.X / 2, underButtons(compact) + size.Y / 2)
end

-- Puts `piece` under the buttons of `layer`, as large as `wanted`, or in the third place of the row of a
-- phone (Hud/ThirdSeat).
function HudLayout.placeThird(piece: GuiObject, layer: Instance, wanted: Vector2)
	HudLayout.placeUnder(piece, layer, wanted)
	if HudLayout.isCompact(layer) then
		local size = BUTTONS.Tile.Size
		piece.Size = UDim2.fromOffset(size.X, size.Y)
		piece.Position =
			UDim2.fromOffset(HudLayout.buttonsRight(true) - size.X / 2, BUTTONS.Margin + size.Y / 2)
	end
end

-- How far from the top of a phone's layer what goes under every tile of its left side starts.
function HudLayout.underTiles(): number
	return underButtons(true) + COMPACT.Cart.Y + BUTTONS.Gap
end

-- Puts `counter`, with `above` of them over it, in its place on `layer`: under the buttons, or in the top
-- right corner on a phone.
function HudLayout.placeCounter(counter: Frame, layer: Instance, above: number)
	local compact = HudLayout.isCompact(layer)
	counter.AnchorPoint = Vector2.new(if compact then 1 else 0, 0)
	local top = (if compact then COUNTER.Margin else COUNTER.Top) + above * COUNTER.Step
	counter.Position = if compact
		then UDim2.new(1, -COUNTER.Margin, 0, top)
		else UDim2.fromOffset(COUNTER.Margin, top)
	counter.Size = UDim2.fromOffset(COUNTER.Size.X, COUNTER.Size.Y)
end

-- Puts `meter`, the bar of the next rebirth, right under the Speed on `layer`.
function HudLayout.placeMeter(meter: Frame, layer: Instance)
	HudLayout.placeCounter(meter, layer, 2)
	local size = Theme.Hud.Meter.Size
	meter.Size = UDim2.fromOffset(size.X, size.Y)
end

-- Folds Roblox's list of players each time the counters go to its corner, which is when `layer` gets as
-- low as a phone's. While they stay there it is not folded again: then it is the player who opened it over
-- them.
function HudLayout.foldList(layer: Instance, ctx: ClientContext, trove: Packages.Trove)
	local isCornered = false
	HudLayout.follow(layer, trove, function(compact: boolean)
		local fold = ctx.deps.foldPlayerList
		if fold and compact and not isCornered then
			fold()
		end
		isCornered = compact
	end)
end

-- Whether the screen `name` shows on `layer`.
local function isShown(layer: Instance, name: string): boolean
	local screen = layer:FindFirstChild(name)
	return screen ~= nil and screen:IsA("GuiObject") and screen.Visible
end

-- Whether the offer of a Second Chance shows on `layer`. The player may close it before its window ends.
function HudLayout.offerShows(layer: Instance): boolean
	return isShown(layer, OFFER)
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

-- How far from the top of `layer` what the game says goes: under the Sleep bars, the row of the cart and,
-- on a big layer, the hint of a barrier.
local function speechTop(ctx: ClientContext, layer: Instance, compact: boolean): number
	local top = HudLayout.underCart(ctx, compact)
	if not compact and isShown(layer, BARRIER) then
		top += CART.Hint.Y + SPEECH.Gap
	end
	return top
end

-- Whether something `tall` px that would start `top` px from the top of `layer`, a phone, would go over
-- the character: then it goes at the bottom center, between the thumbs, where nothing is on a trip.
function HudLayout.goesLow(layer: Instance, top: number, tall: number): boolean
	return HudLayout.isCompact(layer) and top + tall > HudLayout.sizeOf(layer).Y * SPEECH.Lowest
end

-- Puts `root`, of `size` px, where the game speaks in `layer`.
local function placeSpeech(root: Frame, layer: Instance, ctx: ClientContext, size: Vector2)
	local compact = HudLayout.isCompact(layer)
	local top, width = speechTop(ctx, layer, compact), HudLayout.widthBeside(layer, size.X)
	-- With the button of the treadmill there it stays at the top, a little over the character: a press on Train
	-- must not be one on what the game says.
	local isLow = HudLayout.goesLow(layer, top, size.Y) and not isShown(layer, PROMPT)
	if not compact and top + size.Y > COUNTER.Top then
		-- As low as the counters and the drink beside them.
		width = math.min(width, HudLayout.sizeOf(layer).X - 2 * DRINK_RIGHT)
	end
	root.AnchorPoint = Vector2.new(0.5, if isLow then 1 else 0)
	-- In a narrow window it moves off the clock of the night, at its left.
	local room = HudLayout.sizeOf(layer).X - width
	local clock = Theme.Night.Clock
	local isBeside = not compact and top < clock.Top + clock.Size.Y
	local left = if isBeside then clock.Left + clock.Size.X + SPEECH.Gap else 0
	local shift = math.clamp(left - room / 2, 0, math.max(0, room / 2))
	root.Position =
		UDim2.new(0.5, shift, if isLow then 1 else 0, if isLow then -SPEECH.Bottom else top)
	root.Size = UDim2.fromOffset(width, size.Y)
end

-- Keeps `root`, of `size` px, where the game speaks in `layer`: at the top center, as wide as what is
-- beside it leaves, or at the bottom of a phone whose top is taken, unless the treadmill has its button there. With `grow`, which draws what is in it so many times as big, it is bigger on a tall
-- layer.
function HudLayout.followSpeech(
	root: Frame,
	layer: Instance,
	ctx: ClientContext,
	size: Vector2,
	trove: Packages.Trove,
	grow: ((times: number) -> ())?
)
	local function place()
		local times = if grow then HudLayout.growth(layer) else 1
		if grow then
			grow(times)
		end
		placeSpeech(root, layer, ctx, size * times)
	end
	trove:Connect(ctx.TripControls.CargoChanged, place)
	trove:Connect(ctx.CartControls.Changed, place)
	for _, name in { BARRIER, PROMPT } do
		local screen = layer:FindFirstChild(name)
		if screen and screen:IsA("GuiObject") then
			trove:Connect(screen:GetPropertyChangedSignal("Visible"), place)
		end
	end
	HudLayout.follow(layer, trove, place)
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
