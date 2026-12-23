--!strict
-- ItemSlot: a dark square that holds one item: its icon over turning rays, tinted by its
-- rarity, with a quantity in the corner and a pulsing outline when it is the selected one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Assets = require(script.Parent.Parent.Assets)
local Motion = require(script.Parent.Parent.Motion)
local Theme = require(script.Parent.Parent.Theme)
local Icon = require(script.Parent.Icon)
local Layers = require(script.Parent.Layers)
local Tag = require(script.Parent.Tag)

local COLORS = Theme.Colors
local SLOT = Theme.Sizes.Slot
local CONTENT = Theme.Sizes.SlotContent
local QUANTITY = Theme.Sizes.SlotQuantity
local CENTER = Vector2.new(0.5, 0.5)

export type Props = {
	-- A key of Assets.Icons.
	read icon: string,
	-- A key of Theme.Rarities; a slot without rarity has no tint.
	read rarity: string?,
	-- A sticker on its lower left corner; none when absent.
	read tag: Tag.Props?,
	-- Called when the player picks the slot.
	read onActivated: (() -> ())?,
}

export type Handle = {
	read instance: ImageButton,
	-- Shows "x<quantity>" in the corner, and nothing for a quantity of 0 or less.
	read setQuantity: (quantity: number) -> (),
	read setSelected: (selected: boolean) -> (),
	-- What the engine's Activated calls (Layers.wire), so a screen or a test can pick the slot
	-- without input. `inputType` is what activated it; nil when code does.
	read activate: (inputType: Enum.UserInputType?) -> (),
	read destroy: () -> (),
}

local ItemSlot = {}

-- The tint of the rarity, fading upwards, over the panel texture of that rarity.
local function buildTint(body: Frame, name: string)
	local rarity = Theme.Rarities[name]
	if rarity == nil then
		error(`ItemSlot: unknown rarity "{name}"`, 3)
	end
	local panel = Instance.new("ImageLabel")
	panel.Name = "Panel"
	panel.BackgroundTransparency = 1
	panel.Image = Assets.Textures["Panel" .. name] or ""
	panel.Size = UDim2.fromScale(1, 1)
	panel.Parent = body
	local tint = Layers.fill(body, rarity.Face)
	tint.Transparency = NumberSequence.new(1, CONTENT.Tint)
end

-- Rays that turn behind the icon. Without the texture, a band of light turns in their place.
local function buildRays(body: Frame): GuiObject
	local clip = Layers.frame("Rays", body)
	clip.ClipsDescendants = true
	local rays = Instance.new("ImageLabel")
	rays.Name = "Sunburst"
	rays.BackgroundTransparency = 1
	rays.Image = Assets.Textures.Sunburst
	rays.ImageTransparency = CONTENT.RaysFade
	rays.AnchorPoint = CENTER
	rays.Position = UDim2.fromScale(0.5, 0.5 - CONTENT.Lift)
	rays.Size = UDim2.fromScale(CONTENT.Rays, CONTENT.Rays)
	if rays.Image == "" then
		Layers.shine(rays, Theme.Sizes.Buttons.Stud.Face.Shines[1], COLORS.White)
	end
	rays.Parent = clip
	return rays
end

-- The outline that marks the selected slot, hidden until it is.
local function buildSelection(body: Frame): UIStroke
	Layers.stroke(body, COLORS.SlotStroke, SLOT.Stroke)
	local inner = Layers.line(body, SLOT.Inset / 2, COLORS.SlotLine, SLOT.LineFade)
	inner.Thickness = SLOT.Line
	local selection = Layers.line(body, SLOT.Inset / 2, COLORS.Selection, 0)
	selection.Name = "Selection"
	selection.Thickness = SLOT.Stroke
	selection.Enabled = false
	return selection
end

local function buildQuantity(body: Frame): TextLabel
	local text = Layers.text(body, {
		name = "Quantity",
		text = "",
		font = Theme.Fonts.Heavy,
		size = QUANTITY.Size,
		stroke = QUANTITY.Stroke,
		tint = COLORS.StrokeSlot,
		extruded = false,
		align = Enum.TextXAlignment.Right,
	})
	text.box.AnchorPoint = Vector2.new(1, 0)
	text.box.Position = UDim2.new(1, -QUANTITY.Inset, 0, QUANTITY.Inset)
	text.box.Size = UDim2.fromOffset(QUANTITY.Width, QUANTITY.Height)
	text.front.Visible = false
	return text.front
end

local function buildIcon(body: Frame, name: string): Icon.Handle
	local icon = Icon.new(body, { name = name, size = math.floor(SLOT.Size * CONTENT.Icon) })
	icon.instance.AnchorPoint = CENTER
	icon.instance.Position = UDim2.fromScale(0.5, 0.5 - CONTENT.Lift)
	icon.instance.ZIndex = Layers.Z.Icon
	return icon
end

-- Fills the body of the slot, back to front, and returns what changes afterwards.
local function build(body: Frame, props: Props, trove: Packages.Trove): (UIStroke, TextLabel)
	body.BackgroundTransparency = SLOT.Fade
	body.BackgroundColor3 = COLORS.Slot
	if props.rarity then
		buildTint(body, props.rarity)
	end
	local stopSpin = Motion.spin(buildRays(body))
	trove:Add(function()
		stopSpin()
	end)
	Layers.own(trove, buildIcon(body, props.icon))
	if props.tag then
		-- In the body, so that it grows and shrinks with the slot under the pointer, and clear of
		-- what is written under the slot.
		local tag = Tag.new(body, props.tag)
		Layers.own(trove, tag)
		tag.instance.AnchorPoint = CENTER
		tag.instance.Position = UDim2.fromScale(CONTENT.Tag.X, CONTENT.Tag.Y)
	end
	return buildSelection(body), buildQuantity(body)
end

-- Creates the slot under `parent` and returns its handle. Throws for an unknown rarity or icon.
function ItemSlot.new(parent: Instance, props: Props): Handle
	local trove = Trove.new()
	local pressable = Layers.pressable("ItemSlot", Vector2.new(SLOT.Size, SLOT.Size), 0)
	local button: ImageButton = trove:Add(pressable.button)
	trove:Add(pressable.ring)
	local selection, quantity = build(pressable.body, props, trove)
	local motion = Motion.bindButton({ instance = button, scale = pressable.scale, trove = trove })
	-- Releases the pulse of the selection outline; nil while the slot is not selected.
	local stopPulse: (() -> ())? = nil

	local function setSelected(selected: boolean)
		selection.Enabled = selected
		if stopPulse then
			stopPulse()
			stopPulse = nil
		end
		if selected then
			stopPulse = Motion.pulse(selection)
		end
	end
	local function activate(inputType: Enum.UserInputType?)
		motion.tap(inputType)
		if props.onActivated then
			props.onActivated()
		end
	end
	Layers.wire(button, trove, {
		hover = motion.hover,
		press = motion.press,
		release = motion.release,
		activate = activate,
	})
	trove:Add(function()
		setSelected(false)
	end)
	button.Parent = parent

	return table.freeze({
		instance = button,
		setQuantity = function(count: number)
			quantity.Text = `x{count}`
			quantity.Visible = count > 0
		end,
		setSelected = setSelected,
		activate = activate,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return ItemSlot
