--!strict
-- ShopButton: opens the shop from the HUD. It sits at the right of the buttons of the panels, at the
-- top, clear of the Sleep bars: a whole button, or a tile on a phone, as wide as the room there. It
-- pulses while the player can buy the next step of the Speed ladder, until they open the shop once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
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

-- Puts the button between the buttons of the panels and the Sleep bars of `layer`, in `root`.
local function arrange(root: Frame, button: Button.Handle, layer: Instance, compact: boolean)
	local left = PanelButtons.right(compact) + PLACE.Gap
	local width = HudLayout.sizeOf(layer).X
	local room = (width - HudLayout.stackWidth) / 2 - PLACE.Clear - left
	-- A layer without a size yet has no room to measure.
	local whole = not compact and (room >= PLACE.Size.X or width == 0)
	button.setTile(not whole)
	local size = if whole
		then PLACE.Size
		else Vector2.new(
			math.clamp(math.floor(room), Theme.Sizes.MinTouch, TILE_SIZE.X),
			TILE_SIZE.Y
		)
	root.Position = UDim2.fromOffset(left, MARGIN)
	root.Size = UDim2.fromOffset(size.X, size.Y)
	button.instance.Size = UDim2.fromScale(1, 1)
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
		text = "Shop",
		theme = "robux",
		style = "Glossy",
		icon = "Shop",
		onActivated = function()
			ctx.PanelControls.open(PANEL)
		end,
	})
	Layers.own(trove, button)
	button.instance.Name = "OpenShop"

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
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return ShopButton
