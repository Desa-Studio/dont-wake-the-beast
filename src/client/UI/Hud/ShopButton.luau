--!strict
-- ShopButton: opens the shop from the HUD. It sits at the right of the buttons of the panels, at the
-- top, clear of the Sleep bars: a whole button, or a tile on a phone, as wide as the room there. It
-- pulses while the player can buy the next step of the Speed ladder, until they open the shop once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local KeyHint = require(script.Parent.Parent.Primitives.KeyHint)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local ChatRoom = require(script.Parent.ChatRoom)
local HudLayout = require(script.Parent.HudLayout)
local PanelButtons = require(script.Parent.PanelButtons)

type ClientContext = ClientContext.ClientContext

local NAME = "ShopButton"
local PANEL: ClientContext.PanelName = "Shop"
local PLACE = Theme.Shop.Button
local TILE_SIZE = Theme.Sizes.ButtonTile.Size
local MARGIN = Theme.Panels.Buttons.Margin

local ShopButton = {}

-- Whether the player can buy the step of the Speed ladder after the one they are on.
local function nextStepOnSale(ctx: ClientContext): boolean
	local factor = Treadmill.Ladder[ctx.ShopControls.view().step + 2]
	return factor ~= nil and ctx.ShopControls.isForSale(`SpeedX{factor}`)
end

-- How far from the left edge of `layer` the second column goes, right of the buttons of the panels,
-- and how wide it may be to stay clear of the Sleep bars.
local function columnOf(layer: Instance, compact: boolean): (number, number)
	local left = PanelButtons.right(compact) + PLACE.Gap
	local width = HudLayout.sizeOf(layer).X
	-- A layer without a size yet has no room to measure.
	local room = if width == 0
		then math.huge
		else (width - HudLayout.stackWidth) / 2 - PLACE.Clear - left
	return left, room
end

-- How far from the left edge of `layer` the button goes, its size there and whether it is a whole
-- button and not a tile.
local function placeOf(layer: Instance, compact: boolean): (number, Vector2, boolean)
	local left, room = columnOf(layer, compact)
	local whole = not compact and room >= PLACE.Size.X
	local size = if whole
		then PLACE.Size
		else Vector2.new(
			math.clamp(math.floor(room), Theme.Sizes.MinTouch, TILE_SIZE.X),
			TILE_SIZE.Y
		)
	return left, size, whole
end

-- Puts the button in its place of `layer`, in `root`.
local function arrange(root: Frame, button: Button.Handle, layer: Instance, compact: boolean)
	local left, size, whole = placeOf(layer, compact)
	button.setTile(not whole)
	root.Position = UDim2.fromOffset(left, MARGIN)
	root.Size = UDim2.fromOffset(size.X, size.Y)
	button.instance.Size = UDim2.fromScale(1, 1)
end

-- Puts `piece` `row` rows under the button of the shop in `layer`, as large as `wanted` where there
-- is room and as a tile on a phone. It keeps its middle there, so a pulse grows it evenly.
function ShopButton.under(piece: GuiObject, layer: Instance, row: number, wanted: Vector2)
	local compact = HudLayout.isCompact(layer)
	local left, tile = placeOf(layer, compact)
	local _, room = columnOf(layer, compact)
	local size = if compact then tile else Vector2.new(math.min(wanted.X, room), wanted.Y)
	local step = Theme.Panels.Buttons.Gap
		+ (if compact then TILE_SIZE.Y else Theme.Sizes.Buttons.Stud.Size.Y)
	piece.AnchorPoint = Vector2.new(0.5, 0.5)
	piece.Size = UDim2.fromOffset(size.X, size.Y)
	piece.Position = UDim2.fromOffset(left + size.X / 2, MARGIN + row * step + size.Y / 2)
end

-- How far from the top of a phone's layer what goes under its tiles starts: those of the panels and, in the
-- same row as the last of them, the one of the cart or of a barrier.
function ShopButton.underTiles(): number
	return MARGIN + (Theme.Compact.CartRow + 1) * (TILE_SIZE.Y + Theme.Panels.Buttons.Gap)
end

-- How wide a piece at the top center of `layer` may be, up to `wanted`, to stay clear of the button
-- beside it and of the one of the cart under it, which may be wider: the one rule of what shares that
-- place (the toasts, the Second Chance and the hints).
function ShopButton.widthBeside(layer: Instance, wanted: number): number
	local width = HudLayout.sizeOf(layer).X
	if width == 0 then
		return wanted
	end
	local compact = HudLayout.isCompact(layer)
	local left, size = placeOf(layer, compact)
	local _, room = columnOf(layer, compact)
	local widest = if compact then size.X else math.max(size.X, math.min(Theme.Cart.Button.X, room))
	return math.min(wanted, width - 2 * (left + widest + PLACE.Clear))
end

-- Builds the screen under `parent`, the root of the HUD layer, and returns its handle.
function ShopButton.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	-- What pulses, so that the button keeps its own scale for the hover and the press.
	local holder = Layers.frame("Holder", root)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local button = Button.new(holder, {
		text = Copy.Hud.Panels.Shop,
		theme = "robux",
		style = "Glossy",
		icon = "Shop",
		onActivated = function()
			ctx.PanelControls.open(PANEL)
		end,
	})
	Layers.own(trove, button)
	button.instance.Name = "OpenShop"
	Layers.own(trove, KeyHint.new(button.instance, ctx, PANEL))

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
	HudLayout.follow(parent, trove, function(compact: boolean)
		arrange(root, button, parent, compact)
	end)
	root.Parent = ChatRoom.holder(parent, trove)
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return ShopButton
