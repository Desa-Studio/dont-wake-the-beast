--!strict
-- SecondChanceButton: offers to save the beast that woke up while the escape window is open (decision
-- D89): what it is for over a bar that empties, the button that asks for it with its price, and one as
-- tall that closes it. Nothing hurries: no number and nothing that pulses (spec 012, AP). It springs in at the top center or, on a phone, at the bottom one, away from the
-- thumbs and from the Sleep bars, and leaves with the window; a panel that is open closes for it, once. The SaveBeast action of Input presses it too, and Back closes it. Once
-- asked it waits, still and without a clock. A refusal lets it be pressed again; ShopPanel says why,
-- as for everything the shop refuses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
local Button = require(script.Parent.Parent.Primitives.Button)
local KeyHint = require(script.Parent.Parent.Primitives.KeyHint)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)

type ClientContext = ClientContext.ClientContext

local NAME = HudLayout.offer
local KEY: Shop.ProductKey = "SecondChance"
local ACTION: ClientContext.GameAction = "SaveBeast"
local TEXTS = Copy.Hud.Chance
-- Purple is Robux; yellow, a trial server where nothing is paid.
local THEME, TEST_THEME = "robux", "yellow"
local CLOSE_THEME = "close"
local STYLE: Theme.ButtonStyle = "Chunky"
local PLACE = Theme.Guide.Chance
local COLORS = Theme.Colors
local TIMING = Theme.Motion

-- What the screen changes after it is built, and what it remembers between changes.
type View = {
	root: Frame,
	-- Draws the offer so many times as big.
	grow: (times: number) -> (),
	pop: UIScale,
	popIn: Tween,
	popOut: Tween,
	bar: ProgressBar.Handle,
	buy: Button.Handle,
	close: Button.Handle,
	shown: boolean,
	-- The window on screen, by when it opened, and from when it takes presses, on the client's clock;
	-- whether the player asked in it or closed it, whether the server is still to hear that they closed it, and
	-- whether its time is up.
	openedAt: number?,
	readyAt: number,
	asked: boolean,
	closed: boolean,
	owesNo: boolean,
	over: boolean,
}

local SecondChanceButton = {}

-- The dark glass behind the pieces, which keeps them apart from the bars they may cover.
local function buildBacking(holder: Frame)
	local backing = Layers.frame("Backing", holder)
	backing.BackgroundTransparency = PLACE.Fade
	backing.BackgroundColor3 = PLACE.Glass
	backing.Position = UDim2.fromOffset(-PLACE.Backing, -PLACE.Backing)
	backing.Size = UDim2.new(1, 2 * PLACE.Backing, 1, 2 * PLACE.Backing)
	backing.ZIndex = 0
	Layers.corner(backing, PLACE.Corner)
	Layers.studs(backing, false)
	Layers.stroke(backing, COLORS.BodyStroke, PLACE.Stroke)
end

-- A frame that a UIScale named `name` grows and shrinks around its middle.
local function scaled(name: string, parent: Instance): (Frame, UIScale)
	local frame = Layers.frame(name .. "Holder", parent)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Name = name
	scale.Parent = frame
	return frame, scale
end

-- The two buttons under the bar: the one that asks takes what the one that closes leaves.
local function buildButtons(
	holder: Frame,
	trove: Packages.Trove,
	onBuy: () -> (),
	onClose: () -> ()
): (Button.Handle, Button.Handle)
	local row = Layers.frame("Buttons", holder)
	row.AnchorPoint = Vector2.new(0, 1)
	row.Position = UDim2.fromScale(0, 1)
	row.Size = UDim2.new(1, 0, 0, PLACE.Row)
	local close = Button.new(
		row,
		{ text = TEXTS.Close, theme = CLOSE_THEME, style = STYLE, onActivated = onClose }
	)
	Layers.own(trove, close)
	close.instance.Name = "NoThanks"
	close.instance.AnchorPoint = Vector2.new(1, 0)
	close.instance.Position = UDim2.fromScale(1, 0)
	close.instance.Size = UDim2.fromOffset(PLACE.Row, PLACE.Row)
	local buy =
		Button.new(row, { text = TEXTS.Button, theme = THEME, style = STYLE, onActivated = onBuy })
	Layers.own(trove, buy)
	buy.instance.Name = "SaveBeast"
	buy.instance.Size = UDim2.new(1, -PLACE.Row - PLACE.Gap, 1, 0)
	return buy, close
end

local function build(trove: Packages.Trove, onBuy: () -> (), onClose: () -> ()): View
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.ZIndex = PLACE.Order
	root.Visible = false
	local grower, grow = HudLayout.grower(root)
	local holder, pop = scaled("Pop", grower)
	buildBacking(holder)
	local bar = ProgressBar.new(holder, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.Size = UDim2.new(1, 0, 0, PLACE.Bar)
	bar.setText(TEXTS.Title)
	local buy, close = buildButtons(holder, trove, onBuy, onClose)
	return {
		root = root,
		grow = grow,
		pop = pop,
		popIn = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 })),
		popOut = trove:Add(
			TweenService:Create(pop, TIMING.ToastOut, { Scale = TIMING.Toast.OutScale })
		),
		bar = bar,
		buy = buy,
		close = close,
		shown = false,
		openedAt = nil,
		readyAt = 0,
		asked = false,
		closed = false,
		owesNo = false,
		over = false,
	}
end

-- Springs the offer in, or shrinks it away.
local function setShown(view: View, shown: boolean)
	if shown == view.shown then
		return
	end
	view.shown = shown
	if shown then
		view.root.Visible = true
		view.pop.Scale = TIMING.Toast.InScale
		view.popIn:Play()
	else
		view.popOut:Play()
	end
end

-- What the button that asks says: the price when Roblox gave one. Without it, Roblox shows it in its
-- own prompt before anything is paid.
local function labelOf(ctx: ClientContext): string
	if ctx.ShopControls.isTest(KEY) then
		return TEXTS.Test
	end
	local price = ctx.ShopControls.priceOf(KEY)
	return if price
		then string.format(TEXTS.Priced, Theme.Shop.Robux, Format.thousands(price))
		else TEXTS.Button
end

-- Whether what the player asked for is on its way.
local function isWaiting(view: View, ctx: ClientContext, window: Shop.EscapeView): boolean
	return window.requested or view.asked or ctx.ShopControls.isAsking(KEY)
end

-- How many seconds `window` has left.
local function timeLeft(ctx: ClientContext, window: Shop.EscapeView): number
	local serverTime = ctx.deps.serverTime
	return window.endsAt - (if serverTime then serverTime() else window.openedAt)
end

-- The client's clock, or 0 without one.
local function nowOf(ctx: ClientContext): number
	local clock = ctx.deps.clock
	return if clock then clock() else 0
end

-- Draws how much of `window` is left; whole while the offer waits for its answer.
local function tick(view: View, ctx: ClientContext, window: Shop.EscapeView)
	local left = timeLeft(ctx, window)
	if left > 0 and isWaiting(view, ctx, window) then
		view.bar.setValue(1)
	else
		view.bar.setValue(math.max(0, left / (window.endsAt - window.openedAt)))
	end
end

-- Starts over for the window that opened at `openedAt`, if any: what the player pressed in the last
-- one is past, and a panel would hide this one.
local function startWindow(view: View, ctx: ClientContext, openedAt: number?)
	view.openedAt = openedAt
	view.asked, view.closed, view.owesNo = false, false, false
	if openedAt then
		view.readyAt = nowOf(ctx) + PLACE.Ready
		ctx.PanelControls.close()
	end
end

-- Whether a press asks for a Second Chance now: whatever the button looks like, only while it is on
-- offer, with time left, not asked for yet and not right after it came up.
local function canAsk(view: View, ctx: ClientContext): boolean
	local window = ctx.ShopControls.escape()
	return window ~= nil
		and view.shown
		and not view.closed
		and not isWaiting(view, ctx, window)
		and timeLeft(ctx, window) > 0
		and nowOf(ctx) >= view.readyAt
end

-- Writes the whole offer for the window that is open, if any.
local function refresh(view: View, ctx: ClientContext)
	local window = ctx.ShopControls.escape()
	local openedAt = if window then window.openedAt else nil
	if openedAt ~= view.openedAt then
		startWindow(view, ctx, openedAt)
	end
	local offered = window ~= nil and not view.closed
	setShown(view, offered)
	local waiting = window ~= nil and isWaiting(view, ctx, window)
	-- While Roblox asks, Back is for its prompt.
	ctx.Input.setBack("Offer", window ~= nil and offered and not window.requested)
	if view.owesNo and not waiting then
		view.owesNo = false
		ctx.ShopControls.declineSecondChance()
	end
	if window == nil or not offered then
		return
	end
	view.over = timeLeft(ctx, window) <= 0
	view.buy.setDisabled(waiting or view.over)
	view.buy.setText(if waiting then TEXTS.Waiting else labelOf(ctx))
	view.buy.setTheme(if ctx.ShopControls.isTest(KEY) then TEST_THEME else THEME)
	tick(view, ctx, window)
end

-- Hides the offer, which the player does not want, and has the server let the beast go; not what Roblox may be
-- charging, which ends with its prompt. Closed before the server answers, it hears the no if it refuses.
local function decline(view: View, ctx: ClientContext)
	local window = ctx.ShopControls.escape()
	-- The finger that comes down first was going to the panel that just closed.
	if window == nil or view.closed or nowOf(ctx) < view.readyAt then
		return
	end
	view.closed, view.owesNo = true, true
	refresh(view, ctx)
end

-- Has Back close the offer, and its X say so. A press that closes a panel over it, or takes the focus from a button,
-- is for that alone: whoever gets it first, the offer looks at what was there in the last frame.
local function followBack(view: View, ctx: ClientContext, trove: Packages.Trove)
	Layers.own(trove, KeyHint.new(view.close.instance, ctx, "Back"))
	local frame, selected = ctx.deps.frame, ctx.deps.selected
	local isCovered = false
	if frame then
		trove:Connect(frame, function()
			isCovered = ctx.PanelControls.current() ~= nil
				or (selected ~= nil and selected() ~= nil)
		end)
	end
	trove:Connect(ctx.Input.InterfaceBegan, function(action: ClientContext.InterfaceAction)
		if action == "Back" and not isCovered and ctx.PanelControls.current() == nil then
			decline(view, ctx)
		end
	end)
	trove:Add(function()
		ctx.Input.setBack("Offer", false)
	end)
end

-- Puts the offer under the Sleep bars of `layer` and, where that would take it past the middle, up
-- over the last of them: they stand still while the window is open. On a phone it goes at the bottom,
-- where the hint of the tutorial and the banner of a Legendary make room for it.
local function arrange(view: View, ctx: ClientContext, layer: Instance, compact: boolean)
	local times = HudLayout.growth(layer)
	local size, backing = PLACE.Size * times, PLACE.Backing * times
	view.grow(times)
	view.root.Size = UDim2.fromOffset(HudLayout.widthBeside(layer, size.X), size.Y)
	if compact then
		view.root.AnchorPoint = Vector2.new(0.5, 1)
		view.root.Position = UDim2.new(0.5, 0, 1, -PLACE.Bottom - backing)
		return
	end
	local height = HudLayout.sizeOf(layer).Y
	local top = HudLayout.underCart(ctx, compact) + backing
	if height > 0 then
		top = math.min(top, math.floor(height / 2 - size.Y - backing))
	end
	view.root.AnchorPoint = Vector2.new(0.5, 0)
	view.root.Position = UDim2.new(0.5, 0, 0, top)
end

-- Keeps `view` as the shop, the window and the time say.
local function follow(view: View, ctx: ClientContext, trove: Packages.Trove)
	local controls = ctx.ShopControls
	local function update()
		refresh(view, ctx)
	end
	trove:Connect(controls.EscapeChanged, update)
	trove:Connect(controls.Changed, update)
	trove:Connect(controls.PriceChanged, update)
	trove:Connect(controls.AskingChanged, update)
	trove:Connect(controls.Refused, function()
		view.asked = false
		update()
	end)
	trove:Connect(view.popOut.Completed, function(playback: Enum.PlaybackState)
		-- An offer that came back while it was leaving stays.
		if playback == Enum.PlaybackState.Completed and not view.shown then
			view.root.Visible = false
		end
	end)
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function()
			local window = controls.escape()
			if window == nil or not view.shown then
				return
			end
			debug.profilebegin("SecondChanceButton")
			if view.over ~= (timeLeft(ctx, window) <= 0) then
				update()
			else
				tick(view, ctx, window)
			end
			debug.profileend()
		end)
	end
	update()
end

-- Builds the screen under `parent`, the root of the HUD layer, and returns its handle.
function SecondChanceButton.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local view: View
	local function askOnce()
		if canAsk(view, ctx) then
			view.asked = true
			ctx.ShopControls.askSecondChance()
			refresh(view, ctx)
		end
	end
	view = build(trove, askOnce, function()
		decline(view, ctx)
	end)
	local hint = KeyHint.new(view.buy.instance, ctx, ACTION)
	Layers.own(trove, hint)
	hint.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	hint.instance.Position = UDim2.fromOffset(PLACE.Key.X, PLACE.Key.Y)
	trove:Connect(ctx.Input.ActionBegan, function(action: ClientContext.GameAction)
		-- Under a panel the player does not see what they would be asking for.
		if action == ACTION and ctx.PanelControls.current() == nil then
			askOnce()
		end
	end)
	local function place(compact: boolean)
		arrange(view, ctx, parent, compact)
	end
	HudLayout.follow(parent, trove, place)
	local function placeAgain()
		place(HudLayout.isCompact(parent))
	end
	trove:Connect(ctx.TripControls.CargoChanged, placeAgain)
	trove:Connect(ctx.CartControls.Changed, placeAgain)
	followBack(view, ctx, trove)
	follow(view, ctx, trove)
	view.root.Parent = parent
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return SecondChanceButton
