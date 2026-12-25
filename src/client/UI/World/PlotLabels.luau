--!strict
-- PlotLabels: what each part of the local player's own plot is for, over it: the delivery zone, the
-- plate of the coins and the pen. Only this client has them, for its plot alone, and they show from
-- near, that of the pen from the plaza too, clear of the buttons and not while the player trains. That of
-- the delivery zone shows, and pulses, only while the player carries a beast: it is where to go. Under that
-- of the pen a line says how much it makes until the player comes back (J3-T5 of spec 007); in front of the
-- gate it hangs under the board (UI/World/PenPlace). And where
-- the cart parks says, while it comes back broken, that who can pay fixes it sooner there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local CartHud = require(script.Parent.Parent.Hud.CartHud)
local HudLayout = require(script.Parent.Parent.Hud.HudLayout)
local HudPieces = require(script.Parent.Parent.Hud.HudPieces)
local Nearby = require(script.Parent.Parent.Hud.Nearby)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local Overhead = require(script.Parent.Overhead)
local PenPlace = require(script.Parent.PenPlace)

type ClientContext = ClientContext.ClientContext

local NAME = "PlotLabels"
local DELIVERY = "DeliveryLabel"
local CART = "CartLabel"
local PEN = "PenLabel"
local PLACE = Theme.Guide.Plot
local TEXTS = Copy.Hud.Plot
local AWAY = PLACE.Away
-- How large the label of the pen is with its line.
local TALL = Vector2.new(AWAY.Size.X, PLACE.Size.Y + AWAY.Gap + AWAY.Size.Y)
-- The room a label needs around it to show again, as a mark of weight.
local GAP = Theme.Sizes.WeightMark.Gap

-- A label: what it says, its icon, how high it floats and the part of the plot it is over.
type Spec = {
	read name: string,
	read text: string,
	read icon: string,
	read colors: ColorSequence,
	read lift: number,
	-- From how many studs of the camera it shows.
	read reach: number,
	read spotOf: (plot: WorldLayout.Plot) -> WorldLayout.Point,
}

local SPECS: { Spec } = {
	{
		name = DELIVERY,
		text = TEXTS.Delivery,
		icon = "Paw",
		colors = PLACE.Delivery,
		lift = PLACE.Lift,
		reach = PLACE.Near,
		spotOf = function(plot: WorldLayout.Plot): WorldLayout.Point
			return plot.delivery.center
		end,
	},
	{
		name = "PlateLabel",
		text = TEXTS.Plate,
		icon = "Coin",
		colors = PLACE.Plate,
		lift = PLACE.Lift,
		reach = PLACE.Near,
		spotOf = function(plot: WorldLayout.Plot): WorldLayout.Point
			return plot.plate.center
		end,
	},
	{
		name = PEN,
		text = TEXTS.Pen,
		icon = "Paw",
		colors = PLACE.Pen,
		lift = PLACE.PenLift,
		reach = PLACE.Far,
		spotOf = function(plot: WorldLayout.Plot): WorldLayout.Point
			return plot.pen
		end,
	},
	{
		name = CART,
		text = TEXTS.Cart,
		icon = "Cart",
		colors = PLACE.Cart,
		lift = PLACE.Lift,
		reach = PLACE.Near,
		spotOf = function(plot: WorldLayout.Plot): WorldLayout.Point
			return plot.cart
		end,
	},
}
table.freeze(SPECS)

-- What changes in a label: where it hangs from, its size on this screen and its pulse.
type Label = {
	spec: Spec,
	anchor: Part,
	gui: BillboardGui,
	whole: Frame,
	size: UIScale,
	pulse: UIScale,
	-- How large it is now on the reference screen.
	box: Vector2,
	stopPulse: (() -> ())?,
	-- That of the pen: where it goes for the camera, nil when nowhere.
	place: PenPlace.Place?,
}

local PlotLabels = {}

-- What a label hangs from in the world, which nobody sees or bumps into.
local function buildAnchor(name: string): Part
	local anchor = Instance.new("Part")
	anchor.Name = name
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CastShadow = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	return anchor
end

-- The ground of a pill: a gradient under studs, inside a dark outline and a light line.
local function dress(body: Frame, colors: ColorSequence)
	Layers.corner(body, PLACE.Corner)
	Layers.paint(body, colors)
	Layers.stroke(body, Theme.Colors.StrokeDark, PLACE.Stroke)
	Layers.studs(body, true)
	Layers.line(body, Theme.Sizes.Bevel.Inset, Theme.Colors.White, Theme.Sizes.Bevel.Fade)
end

local function write(body: Frame, text: string): Layers.Text
	return Layers.text(body, {
		name = "Text",
		text = text,
		font = Theme.Fonts.Hud,
		size = PLACE.Text,
		stroke = PLACE.TextStroke,
		tint = Theme.Colors.StrokeDark,
		extruded = true,
	})
end

-- The pill of a label inside `body`: a gradient under studs, its icon as a tilted sticker and its text.
local function buildPill(body: Frame, spec: Spec, trove: Packages.Trove)
	dress(body, spec.colors)
	local icon = Icon.new(body, { name = spec.icon, size = PLACE.Icon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = Vector2.new(0, 0.5)
	icon.instance.Position = UDim2.new(0, PLACE.Padding / 2, 0.5, 0)
	icon.instance.Rotation = PLACE.Tilt
	icon.instance.ZIndex = Layers.Z.Sticker
	local text = write(body, spec.text)
	local left = PLACE.Icon + PLACE.Padding
	text.box.Position = UDim2.fromOffset(left, 0)
	text.box.Size = UDim2.new(1, -(left + PLACE.Padding), 1, 0)
end

-- A label in `holder`, hidden until the player has a plot.
local function buildLabel(spec: Spec, holder: ScreenGui, trove: Packages.Trove): Label
	local anchor: Part = trove:Add(buildAnchor(spec.name))
	local gui: BillboardGui = trove:Add(Instance.new("BillboardGui"))
	gui.Name = spec.name
	gui.LightInfluence = 0
	gui.MaxDistance = spec.reach
	gui.Enabled = false
	gui.Adornee = anchor
	local whole = Layers.frame("Whole", gui)
	whole.AnchorPoint = Vector2.new(0.5, 0.5)
	whole.Position = UDim2.fromScale(0.5, 0.5)
	whole.Size = UDim2.fromOffset(PLACE.Size.X, PLACE.Size.Y)
	local size = Instance.new("UIScale")
	size.Parent = whole
	local body = Layers.frame("Body", whole)
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.new(0.5, 0, 0, PLACE.Size.Y / 2)
	body.Size = UDim2.fromOffset(PLACE.Size.X, PLACE.Size.Y)
	local pulse = Instance.new("UIScale")
	pulse.Parent = body
	buildPill(body, spec, trove)
	gui.Parent = holder
	return {
		spec = spec,
		anchor = anchor,
		gui = gui,
		whole = whole,
		size = size,
		pulse = pulse,
		box = PLACE.Size,
		stopPulse = nil,
		place = nil,
	}
end

-- Gives `label` the size of its box, at the scale of the screen.
local function fit(label: Label)
	local box, factor = label.box, label.size.Scale
	label.whole.Size = UDim2.fromOffset(box.X, box.Y)
	label.gui.Size = UDim2.fromOffset(box.X * factor, box.Y * factor)
end

-- The most the pen of the player makes while they are away, as EconomyRules.offline pays it.
local function awayMost(ctx: ClientContext): number
	local state = ctx.EconomyControls.uncollected()
	local passes = ctx.ShopControls.view().passes
	local has2x = table.find(passes, "DoubleCoins") ~= nil
	local bonus = ShopRules.coinsMultiplier(has2x, table.find(passes, "Vip") ~= nil)
	local rebirths = ctx.ProgressControls.rebirths()
	return if state then math.floor(EconomyRules.awayMost(state.rate, rebirths, bonus)) else 0
end

-- The line under the name of the pen, `label`, which follows what the pen makes, the next rebirth and the
-- passes. Hidden while the pen makes nothing.
local function followAway(label: Label, ctx: ClientContext, trove: Packages.Trove)
	local line = Layers.frame("Away", label.whole)
	line.AnchorPoint = Vector2.new(0.5, 1)
	line.Position = UDim2.fromScale(0.5, 1)
	line.Size = UDim2.fromOffset(AWAY.Size.X, AWAY.Size.Y)
	dress(line, PLACE.Plate)
	local text = write(line, "")
	text.box.Position = UDim2.fromOffset(PLACE.Padding, 0)
	text.box.Size = UDim2.new(1, -2 * PLACE.Padding, 1, 0)
	local function show()
		local coins = awayMost(ctx)
		line.Visible = coins > 0
		label.box = if coins > 0 then TALL else PLACE.Size
		fit(label)
		if coins > 0 then
			Layers.write(text, string.format(Copy.Home.Away, Format.short(coins)))
		end
	end
	trove:Connect(ctx.EconomyControls.RateChanged, show)
	trove:Connect(ctx.ProgressControls.RebirthsChanged, show)
	trove:Connect(ctx.ShopControls.Changed, show)
	show()
end

-- Hangs `label` from `place`, or leaves it where it was for none.
local function hang(label: Label, place: PenPlace.Place?)
	label.place = place
	if place then
		label.anchor.Position = place.at
		label.gui.SizeOffset = place.offset
	end
end

-- Puts every label over its part of `plot`, at the size of the screen.
local function arrange(labels: { Label }, plot: WorldLayout.Plot?, compact: boolean)
	local factor = if compact then PLACE.Compact else 1
	for _, label in labels do
		label.size.Scale = factor
		fit(label)
		if plot then
			local spot = label.spec.spotOf(plot)
			label.anchor.Position = Vector3.new(spot.x, label.spec.lift, spot.z)
			if label.spec.name == PEN then
				hang(label, PenPlace.over(plot))
			end
		end
	end
end

-- Whether the cart of the player comes back by itself, they can pay for it to be now and they are not
-- beside its place, where the button says so.
local function canFixSooner(ctx: ClientContext): boolean
	local cart = ctx.CartControls.view()
	return cart ~= nil
		and cart.mode == "broken"
		and cart.repairAt ~= nil
		and ctx.EconomyControls.coins() >= CartHud.priceOf(cart)
		and Nearby.of(ctx) ~= "cart"
end

-- Whether what `label` says is of use to the player now.
local function isUseful(label: Label, ctx: ClientContext): boolean
	if label.spec.name == DELIVERY then
		return #ctx.TripControls.cargo() > 0
	elseif ctx.ProgressControls.training() ~= nil then
		return false
	elseif label.spec.name == PEN then
		return label.place ~= nil
	end
	return label.spec.name ~= CART or canFixSooner(ctx)
end

-- Shows every useful label while the player has a plot, but one that the HUD, `hud`, would cover. One that does
-- not show yet also needs a gap around it: turning the camera along the edge does not have it come and
-- go. From farther than its reach no label shows, and nothing is measured for it.
local function showClear(labels: { Label }, ctx: ClientContext, hud: Instance)
	local plot = OwnPlot.layout(ctx)
	local hasPlot = plot ~= nil and not HudPieces.isAway(hud)
	local toScreen = ctx.deps.toScreen
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	local pieces: { Rect }? = nil
	for _, label in labels do
		local isUnder = false
		if plot and camera and label.spec.name == PEN then
			hang(label, PenPlace.of(plot, camera, label.place))
		end
		local spot = label.anchor.Position
		local shows = hasPlot and isUseful(label, ctx)
		if shows and toScreen and camera and (spot - camera).Magnitude <= label.spec.reach then
			local at = toScreen(spot)
			local places = pieces or HudPieces.places(hud)
			pieces = places
			local size = label.box * label.size.Scale
			local room = if label.gui.Enabled then size else size + Vector2.one * GAP
			local offset = label.gui.SizeOffset
			local middle = Vector2.new(offset.X * size.X, -offset.Y * size.Y)
			isUnder = at ~= nil and HudPieces.covers(places, at + middle, room)
		end
		label.gui.Enabled = shows and not isUnder
	end
end

-- Calls `look` a few times per second: what is where on the screen changes as the camera moves.
local function followView(ctx: ClientContext, trove: Packages.Trove, look: () -> ())
	local frame = ctx.deps.frame
	if frame == nil then
		return
	end
	local sinceCheck = 0
	trove:Connect(frame, function(seconds: number)
		debug.profilebegin(NAME)
		sinceCheck += seconds
		if sinceCheck >= BeastLook.ViewCheckSeconds then
			sinceCheck = 0
			look()
		end
		debug.profileend()
	end)
end

-- Builds the screen: an empty frame in the HUD, `parent`, the labels under `deps.guiRoot` and what they
-- hang from under `deps.worldRoot`. Without both, as in the test of a controller, it shows no label.
function PlotLabels.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local holder: ScreenGui = trove:Add(Overhead.new(NAME))
	local labels: { Label } = {}
	local guiRoot, worldRoot = ctx.deps.guiRoot, ctx.deps.worldRoot
	if guiRoot and worldRoot then
		for _, spec in SPECS do
			local label = buildLabel(spec, holder, trove)
			label.anchor.Parent = worldRoot
			if spec.name == PEN then
				followAway(label, ctx, trove)
			end
			table.insert(labels, label)
		end
	end
	local function place()
		arrange(labels, OwnPlot.layout(ctx), HudLayout.isCompact(parent))
		showClear(labels, ctx, parent)
	end
	local function invite()
		local delivery = labels[1]
		if delivery then
			Pulse.toggle(delivery, delivery.pulse, #ctx.TripControls.cargo() > 0)
		end
		showClear(labels, ctx, parent)
	end
	trove:Add(function()
		for _, label in labels do
			Pulse.toggle(label, label.pulse, false)
		end
	end)
	followView(ctx, trove, function()
		showClear(labels, ctx, parent)
	end)
	trove:Connect(ctx.ClientState.changed("plot"), place)
	trove:Connect(ctx.TripControls.CargoChanged, invite)
	HudLayout.follow(parent, trove, place)
	invite()
	root.Parent = parent
	holder.Parent = guiRoot
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return PlotLabels
