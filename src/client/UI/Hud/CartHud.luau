--!strict
-- CartHud: the player's cart on the HUD (decision D77). While it is out, the bar of its cage hangs
-- under the Sleep bars, on the clock shared with the server, and turns to danger and trembles when little is
-- left. Broken, a bar fills in its place until the cart is back. A button at the left edge, away from the
-- thumb that moves the player, takes the cart out or repairs it for coins, which only saves the wait (the
-- bar says it is free), beside where it is parked, and parks it anywhere at home. On a phone, a tile in the
-- place of the index (Hud/ThirdSeat), which beside the treadmill is of its button. Without a cart it shows
-- nothing; the first one a player gets is said in a toast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Carts = require(ReplicatedStorage.Shared.Config.Carts)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Tremble = require(script.Parent.Parent.Motion.Tremble)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)
local ButtonKey = require(script.Parent.ButtonKey)
local ChatRoom = require(script.Parent.ChatRoom)
local Danger = require(script.Parent.Danger)
local HudLayout = require(script.Parent.HudLayout)
local Nearby = require(script.Parent.Nearby)
local ThirdSeat = require(script.Parent.ThirdSeat)

type ClientContext = ClientContext.ClientContext
type CartView = CartTypes.CartView

-- What the button offers.
type Offer = "take" | "park" | "repair"

local NAME = "CartHud"
local ICON = "Cart"
-- A hammer, so that on a phone the price alone says what it is for.
local REPAIR_ICON = "InstantRepair"
local REPAIR = "RepairButton"
local TEXTS = Copy.Hud.Cart
local PLACE = Theme.Cart
local SLEEP = Theme.Sizes.SleepBar
local TIMING = Theme.Motion
local THEMES: { [Offer]: string } = { take = "green", park = "blue", repair = "green" }
table.freeze(THEMES)
-- The theme of a button the server would refuse now: it still answers, with the reason.
local OFF_THEME = "gray"

-- A row in the place of the cage: its frame, its picture and its bar.
type Row = { frame: Frame, icon: GuiObject, bar: ProgressBar.Handle }

-- What the screen changes after it is built, and what it remembers between looks.
type View = {
	root: Frame,
	cage: Row,
	countdown: Row,
	home: Row,
	cart: Button.Handle,
	repair: Button.Handle,
	slot: Frame,
	pop: UIScale,
	popIn: Tween,
	pulse: UIScale,
	offer: Offer?,
	mode: CartTypes.CartMode?,
	stopPulse: (() -> ())?,
	-- Whether little is left of the cage of a cart that is out, and how far on its bar trembles.
	isLow: boolean,
	phase: number,
}

local CartHud = {}

-- A row at the top center of `root`: the cart as a tilted sticker and a bar after it.
local function buildRow(root: Frame, name: string, trove: Packages.Trove): Row
	local frame = Layers.frame(name, root)
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Size = UDim2.fromOffset(HudLayout.stackWidth, SLEEP.Icon)
	frame.Visible = false
	local icon = Icon.new(frame, { name = ICON, size = SLEEP.Icon })
	Layers.own(trove, icon)
	icon.instance.Rotation = SLEEP.Tilt
	icon.instance.ZIndex = Layers.Z.Sticker
	local bar = ProgressBar.new(frame, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.AnchorPoint = Vector2.new(1, 0.5)
	bar.instance.Position = UDim2.fromScale(1, 0.5)
	bar.instance.Size = UDim2.fromOffset(PLACE.CageBar.X, PLACE.CageBar.Y)
	return { frame = frame, icon = icon.instance, bar = bar }
end

-- The place of the buttons, which pulses, and its holder, which pops in.
local function buildSlot(parent: Frame): (Frame, UIScale, Frame, UIScale)
	local slot = Layers.frame("Buttons", parent)
	slot.Visible = false
	local pulse = Instance.new("UIScale")
	pulse.Name = "Pulse"
	pulse.Parent = slot
	local holder = Layers.frame("Holder", slot)
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = holder
	return slot, pulse, holder, pop
end

local function buildButton(
	holder: Frame,
	name: string,
	trove: Packages.Trove,
	onPress: () -> ()
): Button.Handle
	local icon = if name == REPAIR then REPAIR_ICON else ICON
	local button = Button.new(
		holder,
		{ text = "", theme = "green", style = "Stud", icon = icon, onActivated = onPress }
	)
	Layers.own(trove, button)
	button.instance.Name = name
	button.instance.Visible = false
	return button
end

local function build(ctx: ClientContext, trove: Packages.Trove): View
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local controls = ctx.CartControls
	local cage = buildRow(root, "CageRow", trove)
	local countdown = buildRow(root, "Countdown", trove)
	local home = buildRow(root, "Broken", trove)
	home.bar.setText(TEXTS.Home)
	home.bar.setValue(0)
	local slot, pulse, holder, pop = buildSlot(ChatRoom.holder(root, trove))
	local cart = buildButton(holder, "CartButton", trove, function()
		local view = controls.view()
		if view and view.mode == "out" then
			controls.park()
		else
			controls.takeOut()
		end
	end)
	-- On a phone it comes up where the index was: a press meant for that pays nothing.
	local clock, seenAt = ctx.deps.clock or os.clock, 0
	local repair = buildButton(holder, REPAIR, trove, function()
		if clock() - seenAt >= PLACE.Settle then
			controls.repair()
		end
	end)
	trove:Connect(repair.instance:GetPropertyChangedSignal("Visible"), function()
		seenAt = clock()
	end)
	for _, button in { cart, repair } do
		-- One of them shows at a time: the same key does what is on offer.
		ButtonKey.bind(button, "Cart", ctx, trove)
	end
	return {
		root = root,
		cage = cage,
		countdown = countdown,
		home = home,
		cart = cart,
		repair = repair,
		slot = slot,
		pop = pop,
		popIn = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 })),
		pulse = pulse,
		offer = nil,
		mode = nil,
		stopPulse = nil,
		isLow = false,
		phase = 0,
	}
end

-- Writes the bars at the top for `cart` at `now`: the cage while it is out, and the way back while
-- it is broken, which starts once its owner is home.
local function showBars(view: View, cart: CartView?, cage: number, now: number)
	local out = cart ~= nil and cart.mode == "out"
	local repairAt = if cart and cart.mode == "broken" then cart.repairAt else nil
	view.cage.frame.Visible = out
	view.isLow = cart ~= nil and Danger.isCageLow(cart, now)
	view.countdown.frame.Visible = repairAt ~= nil
	view.home.frame.Visible = cart ~= nil and cart.mode == "broken" and repairAt == nil
	if cart and out then
		view.cage.bar.setValue(cage / cart.cageMax)
		view.cage.bar.setText(
			string.format(
				TEXTS.Cage,
				Format.thousands(math.ceil(cage)),
				Format.thousands(cart.cageMax)
			)
		)
		view.cage.bar.setTone(if view.isLow then "danger" else "calm")
	end
	if repairAt then
		local left = math.max(0, repairAt - now)
		view.countdown.bar.setValue(1 - left / Carts.RespawnSeconds)
		view.countdown.bar.setText(string.format(TEXTS.Back, math.ceil(left)))
	end
end

-- Shakes the bar of a cage about to break, `seconds` on.
local function tremble(view: View, seconds: number)
	view.phase = Tremble.pass(view.phase, seconds)
	view.cage.bar.instance.Rotation = if view.isLow then Tremble.turn(view.phase, 0) else 0
end

-- What repairing `cart` costs.
function CartHud.priceOf(cart: CartView): number
	-- Reason: a cart newer than this client's Config has no row, and then no price to show.
	local row: Carts.CartRow? = Carts.Carts[cart.index]
	return if row then row.RepairPrice else 0
end

-- What the button offers for `cart` to a player who is home, `near` where it is parked or not; nothing
-- without a cart.
local function offerOf(cart: CartView?, near: boolean): Offer?
	if cart == nil then
		return nil
	elseif cart.mode == "out" then
		return "park"
	elseif not near then
		return nil
	end
	return if cart.mode == "broken" then "repair" else "take"
end

-- What the buttons say for `cart`, which a tile says in a word or a price beside its icon.
local function writeButtons(view: View, cart: CartView, compact: boolean)
	local offer = if cart.mode == "out" then TEXTS.Park else TEXTS.Take
	view.cart.setText(if compact then offer.Tile else offer.Button)
	local price = Format.thousands(CartHud.priceOf(cart))
	view.repair.setText(if compact then price else string.format(TEXTS.Repair, price))
end

-- Puts the buttons in their place of `layer` and gives the rows their height on it.
local function arrange(view: View, layer: Instance, compact: boolean)
	HudLayout.placeThird(view.slot, layer, PLACE.Button)
	for _, button in { view.cart, view.repair } do
		button.setTile(compact, if compact then Theme.Hud.Buttons.Tile else nil)
		button.instance.Size = UDim2.fromScale(1, 1)
	end
	local tall = HudLayout.cartRow(compact)
	for _, row in { view.cage, view.countdown, view.home } do
		row.frame.Size = UDim2.fromOffset(HudLayout.stackWidth, tall)
		row.icon.Size = UDim2.fromOffset(tall, tall)
	end
end

-- Shows `offer` in the place of the buttons, or hides them; an offer that appears pops in, and one that
-- the player can take up pulses, but for parking, which is no invitation.
local function showOffer(view: View, offer: Offer?, ready: boolean)
	view.slot.Visible = offer ~= nil
	view.cart.instance.Visible = offer == "take" or offer == "park"
	view.repair.instance.Visible = offer == "repair"
	if offer then
		local button = if offer == "repair" then view.repair else view.cart
		button.setTheme(if ready then THEMES[offer] else OFF_THEME)
	end
	Pulse.toggle(view, view.pulse, ready and (offer == "take" or offer == "repair"))
	if offer and view.offer == nil then
		view.pop.Scale = TIMING.Toast.InScale
		view.popIn:Play()
	end
	view.offer = offer
end

-- Writes the screen for the cart, the balance and where the character stands at `now`, on a phone's
-- layer or on a bigger one.
local function refresh(view: View, ctx: ClientContext, now: number, compact: boolean)
	local cart = ctx.CartControls.view()
	showBars(view, cart, ctx.CartControls.cageAt(now) or 0, now)
	local top = UDim2.new(0.5, 0, 0, HudLayout.underSleep(#ctx.TripControls.cargo(), compact))
	view.cage.frame.Position = top
	view.countdown.frame.Position = top
	view.home.frame.Position = top

	local ready = #ctx.TripControls.cargo() == 0
	if cart then
		writeButtons(view, cart, compact)
		if cart.mode == "broken" then
			ready = ctx.EconomyControls.coins() >= CartHud.priceOf(cart)
		end
	end
	local beside = Nearby.of(ctx)
	local offer = if OwnPlot.isHome(ctx) then offerOf(cart, beside == "cart") else nil
	if compact and beside == "treadmill" and #ctx.TripControls.cargo() == 0 then
		offer = nil
	end
	showOffer(view, offer, ready)
	ThirdSeat.offer(NAME, offer ~= nil)

	local mode = if cart then cart.mode else nil
	if mode == "broken" and view.mode ~= "broken" then
		Toast.show(TEXTS.Broke, "bad", true)
	end
	view.mode = mode
end

-- Tells the player what the cart is for when they get their first one: the server said before that they
-- had none, so whoever joins with one hears nothing.
local function followFirst(ctx: ClientContext, trove: Packages.Trove)
	local had = ctx.ClientState.get("carts")
	trove:Connect(ctx.ClientState.changed("carts"), function(count: unknown)
		if had == 0 and type(count) == "number" and count > 0 then
			Toast.show(TEXTS.New, "good")
		end
		had = count
	end)
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function CartHud.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local view = build(ctx, trove)
	trove:Add(function()
		Pulse.toggle(view, view.pulse, false)
		ThirdSeat.offer(NAME, false)
	end)
	local serverTime = ctx.deps.serverTime
	local function look()
		refresh(view, ctx, if serverTime then serverTime() else 0, HudLayout.isCompact(parent))
	end
	HudLayout.follow(parent, trove, function(compact: boolean)
		arrange(view, parent, compact)
		look()
	end)
	trove:Connect(ctx.CartControls.Changed, look)
	followFirst(ctx, trove)
	trove:Connect(ctx.TripControls.CargoChanged, look)
	trove:Connect(ctx.EconomyControls.CoinsChanged, look)
	trove:Connect(ctx.ClientState.changed("plot"), look)
	-- The cage, the countdown and where the character stands change without an event.
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock and frame then
		local lastLook = clock()
		trove:Connect(frame, function(seconds: number)
			debug.profilebegin(NAME)
			if clock() - lastLook >= Theme.Progress.CheckSeconds then
				lastLook = clock()
				look()
			end
			tremble(view, seconds)
			debug.profileend()
		end)
	end
	look()
	view.root.Parent = parent
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return CartHud
