--!strict
-- TutorialHint: says in one short sentence what the step of the tutorial in course asks for (decision
-- D90), at the top center of the HUD under whatever hangs there or, on a phone, at the bottom center,
-- clear of the arrow. It takes no input and stands aside while a panel, an escape window or, on a
-- phone, the banner of a Legendary is open. For the goal that is in the interface it rings the
-- Upgrades button; when the tutorial ends it says goodbye.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local ShopButton = require(script.Parent.ShopButton)

type ClientContext = ClientContext.ClientContext

local NAME = "TutorialHint"
local GOODBYE = "You're ready! Fill that pen!"
local PLACE = Theme.Guide.Hint
local RING = Theme.Guide.Ring
local TIMING = Theme.Motion
local CENTER = Vector2.new(0.5, 0.5)
-- The pieces of the HUD it knows by name: the button it rings and the two that take its place, the
-- hint of a barrier at the top and, on a phone, the banner of a Legendary at the bottom.
local UPGRADES = "UpgradesButton"
local BARRIER = "BarrierHint"
local BANNER = "Announcement"

-- What the player reads for each goal, with the icon that goes with it. Where the text has a "%s" goes
-- how the player asks for `action`: its key or, on touch, its button, which has the action's name.
type Line = {
	read text: string,
	read icon: string,
	read action: ClientContext.GameAction?,
}

local LINES: { [Tutorial.Goal]: Line } = {
	capture = { text = "Hold %s next to the sleeping beast!", icon = "Paw", action = "Capture" },
	deliver = { text = "Carry it home before it wakes up!", icon = "Sleep" },
	collect = { text = "Step on the plate to grab your coins!", icon = "Coin" },
	train = { text = "Hop on your treadmill to get faster!", icon = "Treadmill" },
	rare = { text = "You're faster now! Go get a Snorehorn!", icon = "Speed" },
	bring = { text = "Bar low? Stop and press %s!", icon = "Calm", action = "Calm" },
	upgrade = { text = "Open Upgrades and buy one!", icon = "Upgrades" },
}
table.freeze(LINES)
-- Instead of `rare`, for a player with no Calm left: without it the next one is hard to bring home.
local REFILL: Line = table.freeze({ text = "Out of Calm! Go home to refill it.", icon = "Calm" })

-- What the screen changes after it is built, and what it remembers between changes.
type View = {
	root: Frame,
	text: Layers.Text,
	icons: { [string]: GuiObject },
	pop: UIScale,
	popIn: Tween,
	line: Line?,
	barrier: GuiObject?,
	banner: GuiObject?,
	-- Whether a step was ever shown: only who did the tutorial hears that it ended.
	started: boolean,
}

-- The ring round the Upgrades button and the pulse it has while it shows.
type Ring = { frame: Frame, scale: UIScale, stopPulse: (() -> ())? }

local TutorialHint = {}

-- The piece of `layer` named `name`, or nil where it is not mounted.
local function pieceOf(layer: Instance, name: string): GuiObject?
	local found = layer:FindFirstChild(name, true)
	return if found and found:IsA("GuiObject") then found else nil
end

-- The pill of the hint, in the color of the arrow, and its text.
local function buildPill(body: Frame): Layers.Text
	Layers.corner(body, PLACE.Corner)
	Layers.paint(body, PLACE.Face)
	Layers.stroke(body, PLACE.Outline, PLACE.Stroke)
	Layers.studs(body, true)
	Layers.line(body, Theme.Sizes.Bevel.Inset, Theme.Colors.White, Theme.Sizes.Bevel.Fade)
	local text = Layers.text(body, {
		name = "Text",
		text = "",
		font = Theme.Fonts.Heavy,
		size = PLACE.Text,
		stroke = PLACE.TextStroke,
		tint = PLACE.Outline,
		extruded = true,
	})
	local left = PLACE.Icon + PLACE.Padding
	text.box.Position = UDim2.fromOffset(left, PLACE.Padding / 2)
	text.box.Size = UDim2.new(1, -(left + PLACE.Padding), 1, -PLACE.Padding)
	return text
end

-- One icon per picture the lines use, stacked at the left as a sticker that pulses; one shows at a
-- time.
local function buildIcons(body: Frame, trove: Packages.Trove): { [string]: GuiObject }
	local holder = Layers.frame("Icons", body)
	holder.AnchorPoint = CENTER
	holder.Position = UDim2.new(0, PLACE.Icon / 2 + PLACE.Padding / 4, 0.5, 0)
	holder.Rotation = PLACE.Tilt
	holder.Size = UDim2.fromOffset(PLACE.Icon, PLACE.Icon)
	holder.ZIndex = Layers.Z.Sticker
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local pulse: Pulse.Holder = {}
	Pulse.toggle(pulse, scale, true)
	trove:Add(function()
		Pulse.toggle(pulse, scale, false)
	end)
	local icons: { [string]: GuiObject } = {}
	for _, line in LINES do
		if icons[line.icon] == nil then
			local icon = Icon.new(holder, { name = line.icon, size = PLACE.Icon })
			Layers.own(trove, icon)
			icon.instance.Visible = false
			icons[line.icon] = icon.instance
		end
	end
	return icons
end

local function build(layer: Instance, trove: Packages.Trove): View
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Visible = false
	local body = Layers.frame("Body", root)
	body.AnchorPoint = CENTER
	body.Position = UDim2.fromScale(0.5, 0.5)
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = body
	return {
		root = root,
		text = buildPill(body),
		icons = buildIcons(body, trove),
		pop = pop,
		popIn = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 })),
		line = nil,
		barrier = pieceOf(layer, BARRIER),
		banner = pieceOf(layer, BANNER),
		started = false,
	}
end

-- A ring round `button`, hidden, owned by `trove`.
local function buildRing(button: GuiObject, trove: Packages.Trove): Ring
	local frame: Frame = trove:Add(Layers.frame("TutorialRing", nil))
	frame.AnchorPoint = CENTER
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.new(1, 2 * RING.Gap, 1, 2 * RING.Gap)
	frame.Visible = false
	frame.ZIndex = Layers.Z.Sticker
	Layers.corner(frame, RING.Gap)
	Layers.stroke(frame, RING.Color, RING.Stroke)
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	frame.Parent = button
	return { frame = frame, scale = scale, stopPulse = nil }
end

-- What the player reads of `line` on the device in use.
local function textOf(ctx: ClientContext, line: Line): string
	if line.action == nil then
		return line.text
	end
	local hint = ctx.Input.hintFor(line.action)
	return string.format(line.text, if hint and hint.text then hint.text else line.action)
end

-- Shows `line`, popping in when it is another one, or hides the hint.
local function show(view: View, ctx: ClientContext, line: Line?)
	view.root.Visible = line ~= nil
	if line == nil or line == view.line then
		return
	end
	view.line = line
	Layers.write(view.text, textOf(ctx, line))
	for name, icon in view.icons do
		icon.Visible = name == line.icon
	end
	view.pop.Scale = TIMING.Toast.InScale
	view.popIn:Play()
end

-- Puts the hint at the bottom of the `layer` of a phone or, on a bigger one, under its bars and its
-- barrier hint, as wide as the shop button leaves.
local function arrange(view: View, ctx: ClientContext, layer: Instance)
	if HudLayout.isCompact(layer) then
		view.root.AnchorPoint = Vector2.new(0.5, 1)
		view.root.Position = UDim2.new(0.5, 0, 1, -PLACE.Bottom)
		view.root.Size = UDim2.fromOffset(PLACE.Size.X, PLACE.Size.Y)
		return
	end
	local top = HudLayout.underCart(ctx, false)
	if view.barrier and view.barrier.Visible then
		top += Theme.Cart.Hint.Y + PLACE.Gap
	end
	view.root.AnchorPoint = Vector2.new(0.5, 0)
	view.root.Position = UDim2.new(0.5, 0, 0, top)
	view.root.Size = UDim2.fromOffset(ShopButton.widthBeside(layer, PLACE.Size.X), PLACE.Size.Y)
end

-- Whether something the player has to see first is over the place of the hint in `layer`.
local function isCovered(view: View, ctx: ClientContext, layer: Instance): boolean
	local banner = view.banner
	return ctx.PanelControls.current() ~= nil
		or ctx.ShopControls.escape() ~= nil
		or (banner ~= nil and banner.Visible and HudLayout.isCompact(layer))
end

-- Writes the hint for the step in course and, when that is the goal, shows the ring.
local function refresh(view: View, ctx: ClientContext, layer: Instance, ring: Ring?)
	local step = ctx.TutorialView.view()
	if step then
		view.started = true
	elseif view.started then
		view.started, view.line = false, nil
		Toast.show(GOODBYE, "good")
	end
	local line: Line? = nil
	if step and not isCovered(view, ctx, layer) then
		line = if ctx.TutorialView.isRefilling() then REFILL else LINES[step.goal]
	end
	show(view, ctx, line)
	if ring then
		local rings = line == LINES.upgrade
		ring.frame.Visible = rings
		Pulse.toggle(ring, ring.scale, rings)
	end
end

-- Builds the screen under `parent`, the root of the HUD layer, and returns its handle.
function TutorialHint.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local view = build(parent, trove)
	local button = pieceOf(parent, UPGRADES)
	local ring = if button then buildRing(button, trove) else nil
	local function place()
		arrange(view, ctx, parent)
	end
	local function update()
		refresh(view, ctx, parent, ring)
	end
	trove:Connect(ctx.TripControls.CargoChanged, place)
	trove:Connect(ctx.CartControls.Changed, place)
	if view.barrier then
		trove:Connect(view.barrier:GetPropertyChangedSignal("Visible"), place)
	end
	if view.banner then
		trove:Connect(view.banner:GetPropertyChangedSignal("Visible"), update)
	end
	HudLayout.follow(parent, trove, place)
	trove:Connect(ctx.TutorialView.Changed, update)
	trove:Connect(ctx.Input.DeviceChanged, function()
		-- The same line reads another way.
		view.line = nil
		update()
	end)
	trove:Connect(ctx.PanelControls.Changed, update)
	trove:Connect(ctx.ShopControls.EscapeChanged, update)
	trove:Add(function()
		if ring then
			Pulse.toggle(ring, ring.scale, false)
		end
	end)
	update()
	view.root.Parent = parent
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return TutorialHint
