--!strict
-- SecondChanceButton: offers to save the beast that woke up while the escape window is open (decision
-- D89): what it is for with the time left, the button that asks for it with its price, and one as
-- tall that closes it. It springs in at the top center, away from the thumbs, and leaves with the
-- window. Once asked it waits, still and without a clock. A refusal lets it be pressed again;
-- ShopPanel says why, as for everything the shop refuses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local ShopButton = require(script.Parent.ShopButton)

type ClientContext = ClientContext.ClientContext

local NAME = "SecondChanceButton"
local KEY: Shop.ProductKey = "SecondChance"
local TITLE = "Save your beast!"
local TEXT = "Second Chance"
local WAITING = "Waiting…"
-- Purple is Robux; yellow, a trial server where nothing is paid.
local THEME, TEST_THEME = "robux", "yellow"
local CLOSE_TEXT, CLOSE_THEME = "X", "close"
local STYLE: Theme.ButtonStyle = "Chunky"
local PLACE = Theme.Guide.Chance
local COLORS = Theme.Colors
local TIMING = Theme.Motion

-- What the screen changes after it is built, and what it remembers between changes.
type View = {
	root: Frame,
	pop: UIScale,
	popIn: Tween,
	popOut: Tween,
	bar: ProgressBar.Handle,
	buy: Button.Handle,
	pulse: UIScale,
	stopPulse: (() -> ())?,
	shown: boolean,
	-- The window on screen, by when it opened; whether the player asked in it or closed it.
	openedAt: number?,
	asked: boolean,
	closed: boolean,
}

local SecondChanceButton = {}

-- The dark glass behind the pieces, which keeps them apart from the bars they may cover.
local function buildBacking(holder: Frame)
	local backing = Layers.frame("Backing", holder)
	backing.BackgroundTransparency = PLACE.Fade
	backing.BackgroundColor3 = COLORS.Body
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
): (Button.Handle, UIScale)
	local row = Layers.frame("Buttons", holder)
	row.AnchorPoint = Vector2.new(0, 1)
	row.Position = UDim2.fromScale(0, 1)
	row.Size = UDim2.new(1, 0, 0, PLACE.Row)
	local close = Button.new(
		row,
		{ text = CLOSE_TEXT, theme = CLOSE_THEME, style = STYLE, onActivated = onClose }
	)
	Layers.own(trove, close)
	close.instance.Name = "NoThanks"
	close.instance.AnchorPoint = Vector2.new(1, 0)
	close.instance.Position = UDim2.fromScale(1, 0)
	close.instance.Size = UDim2.fromOffset(PLACE.Row, PLACE.Row)
	local slot = Layers.frame("Buy", row)
	slot.Size = UDim2.new(1, -PLACE.Row - PLACE.Gap, 1, 0)
	local pulsing, pulse = scaled("Pulse", slot)
	local buy =
		Button.new(pulsing, { text = TEXT, theme = THEME, style = STYLE, onActivated = onBuy })
	Layers.own(trove, buy)
	buy.instance.Name = "SaveBeast"
	buy.instance.Size = UDim2.fromScale(1, 1)
	return buy, pulse
end

local function build(trove: Packages.Trove, onBuy: () -> (), onClose: () -> ()): View
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.ZIndex = PLACE.Order
	root.Visible = false
	local holder, pop = scaled("Pop", root)
	buildBacking(holder)
	local bar = ProgressBar.new(holder, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.Size = UDim2.new(1, 0, 0, PLACE.Bar)
	local buy, pulse = buildButtons(holder, trove, onBuy, onClose)
	return {
		root = root,
		pop = pop,
		popIn = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 })),
		popOut = trove:Add(
			TweenService:Create(pop, TIMING.ToastOut, { Scale = TIMING.Toast.OutScale })
		),
		bar = bar,
		buy = buy,
		pulse = pulse,
		stopPulse = nil,
		shown = false,
		openedAt = nil,
		asked = false,
		closed = false,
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
		return `{TEXT} TEST`
	end
	local price = ctx.ShopControls.priceOf(KEY)
	return if price then `{TEXT} {Theme.Shop.Robux} {Format.thousands(price)}` else TEXT
end

-- Whether what the player asked for is on its way.
local function isWaiting(view: View, ctx: ClientContext, window: Shop.EscapeView): boolean
	return window.requested or view.asked or ctx.ShopControls.isAsking(KEY)
end

-- Writes how long `window` has left, or only what the offer is for once it waits.
local function tick(view: View, ctx: ClientContext, window: Shop.EscapeView)
	local serverTime = ctx.deps.serverTime
	local left = window.endsAt - (if serverTime then serverTime() else window.openedAt)
	if left <= 0 or isWaiting(view, ctx, window) then
		view.bar.setValue(if left <= 0 then 0 else 1)
		view.bar.setText(TITLE)
		return
	end
	view.bar.setValue(left / (window.endsAt - window.openedAt))
	view.bar.setText(`{TITLE} {math.ceil(left)}`)
end

-- Writes the whole offer for the window that is open, if any.
local function refresh(view: View, ctx: ClientContext)
	local window = ctx.ShopControls.escape()
	local openedAt = if window then window.openedAt else nil
	if openedAt ~= view.openedAt then
		view.openedAt = openedAt
		view.asked, view.closed = false, false
	end
	local offered = window ~= nil and not view.closed
	setShown(view, offered)
	if window == nil or not offered then
		Pulse.toggle(view, view.pulse, false)
		return
	end
	local waiting = isWaiting(view, ctx, window)
	view.buy.setDisabled(waiting)
	view.buy.setText(if waiting then WAITING else labelOf(ctx))
	view.buy.setTheme(if ctx.ShopControls.isTest(KEY) then TEST_THEME else THEME)
	Pulse.toggle(view, view.pulse, not waiting)
	tick(view, ctx, window)
end

-- Puts the offer under the Sleep bars of `layer` and, where that would take it past the middle, up
-- over the last of them: they stand still while the window is open.
local function arrange(view: View, ctx: ClientContext, layer: Instance, compact: boolean)
	local height = HudLayout.sizeOf(layer).Y
	local top = HudLayout.underCart(ctx, compact) + PLACE.Backing
	if height > 0 then
		top = math.min(top, math.floor(height / 2) - PLACE.Size.Y - PLACE.Backing)
	end
	view.root.Position = UDim2.new(0.5, 0, 0, top)
	view.root.Size = UDim2.fromOffset(ShopButton.widthBeside(layer, PLACE.Size.X), PLACE.Size.Y)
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
	trove:Add(function()
		Pulse.toggle(view, view.pulse, false)
	end)
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function()
			local window = controls.escape()
			if window and view.shown then
				tick(view, ctx, window)
			end
		end)
	end
	update()
end

-- Builds the screen under `parent`, the root of the HUD layer, and returns its handle.
function SecondChanceButton.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local view: View
	view = build(trove, function()
		-- Until the server answers, or says that it was asked: a double tap asks once.
		if not view.asked then
			view.asked = true
			ctx.ShopControls.askSecondChance()
			refresh(view, ctx)
		end
	end, function()
		view.closed = true
		refresh(view, ctx)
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
