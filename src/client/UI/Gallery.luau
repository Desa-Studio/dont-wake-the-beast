--!strict
-- Gallery: every piece of UI/Primitives in every state, to compare with the reference of the
-- kit and to check a change by eye. A development tool: App registers it only in Studio.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Assets = require(script.Parent.Assets)
local Theme = require(script.Parent.Theme)
local Button = require(script.Parent.Primitives.Button)
local Icon = require(script.Parent.Primitives.Icon)
local ItemSlot = require(script.Parent.Primitives.ItemSlot)
local Label = require(script.Parent.Primitives.Label)
local Layers = require(script.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Primitives.ProgressBar)
local Toast = require(script.Parent.Primitives.Toast)
local Window = require(script.Parent.Primitives.Window)

type ScreenHandle = ClientContext.ScreenHandle
type Trove = Packages.Trove

local WINDOW_SIZE = Vector2.new(1000, 580)
-- At the left of the counters and over the Energy Drink of a PC, where no button of the game goes.
local LAUNCHER_SIZE = UDim2.fromOffset(60, 56)
local LAUNCHER_PLACE = UDim2.new(1, -350, 0, 100)
local MARGIN = 12
local ICON_SIZE = 56
-- The themes each style was drawn for.
local STYLE_THEMES: { [string]: { string } } = {
	Stud = { "green", "red", "blue", "yellow", "purple", "gray" },
	Glossy = { "cash", "robux" },
	Chunky = { "orange", "close" },
}
local STYLES: { Theme.ButtonStyle } = { "Stud", "Glossy", "Chunky" }
local RARITIES = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Cosmic" }
local TONES: { ProgressBar.Tone } = { "calm", "warn", "danger" }
local TOAST_TONES: { Toast.Tone } = { "info", "good", "bad" }
local LABEL_SIZES: { Label.Size } = { "title", "body", "small" }

local Gallery = {}

local function nothing() end

local function listIn(parent: Instance, direction: Enum.FillDirection, wraps: boolean)
	local list = Instance.new("UIListLayout")
	list.FillDirection = direction
	list.Padding = UDim.new(0, MARGIN)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Wraps = wraps
	list.Parent = parent
end

-- A titled row that grows with what is put in it. Returns the row.
local function section(sections: Instance, trove: Trove, title: string): Frame
	local heading = Label.new(sections, { text = title, size = "body", align = "left" })
	Layers.own(trove, heading)
	local row = Instance.new("Frame")
	row.Name = title
	row.BackgroundTransparency = 1
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.Size = UDim2.fromScale(1, 0)
	listIn(row, Enum.FillDirection.Horizontal, true)
	row.Parent = sections
	return row
end

local function button(row: Instance, trove: Trove, props: Button.Props): Button.Handle
	local handle = Button.new(row, props)
	Layers.own(trove, handle)
	return handle
end

local function buildButtons(sections: Instance, trove: Trove)
	for _, style in STYLES do
		local row = section(sections, trove, `Button: {style}`)
		for _, theme in STYLE_THEMES[style] do
			button(
				row,
				trove,
				{ text = theme, theme = theme, style = style, onActivated = nothing }
			)
		end
	end
	local row = section(sections, trove, "Button: states (focus shows with a gamepad)")
	local function state(text: string, icon: string?): Button.Handle
		local props: Button.Props =
			{ text = text, theme = "blue", style = "Stud", icon = icon, onActivated = nothing }
		return button(row, trove, props)
	end
	state("Rest")
	state("Hover").hover(true)
	state("Pressed").press()
	state("Disabled").setDisabled(true)
	state("Icon", "Coin")
	state("Tile", "Cart").setTile(true)
	local off = state("Tile off", "Calm")
	off.setTile(true)
	off.setDisabled(true)
end

local function buildTexts(sections: Instance, trove: Trove)
	for _, size in LABEL_SIZES do
		local label = Label.new(sections, { text = `Label: {size}`, size = size, align = "left" })
		Layers.own(trove, label)
	end
	local row = section(sections, trove, "ProgressBar: calm, warn and danger")
	for index, tone in TONES do
		local bar = ProgressBar.new(row, { tone = tone })
		bar.setValue(1 - (index - 1) * 0.4)
		bar.setText(tone)
		Layers.own(trove, bar)
	end
end

local function buildSlots(sections: Instance, trove: Trove)
	local row = section(sections, trove, "ItemSlot: plain, selected, and one per rarity")
	local plain = ItemSlot.new(row, { icon = "Paw", onActivated = nothing })
	Layers.own(trove, plain)
	local selected = ItemSlot.new(row, { icon = "Coin", onActivated = nothing })
	selected.setSelected(true)
	selected.setQuantity(12)
	Layers.own(trove, selected)
	for index, rarity in RARITIES do
		local slot = ItemSlot.new(row, { icon = "Paw", rarity = rarity, onActivated = nothing })
		slot.setQuantity(index)
		Layers.own(trove, slot)
	end
end

local function buildIcons(sections: Instance, trove: Trove)
	local row = section(sections, trove, "Icon: every name of Assets.Icons")
	local names = {}
	for name in Assets.Icons do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		local icon = Icon.new(row, { name = name, size = ICON_SIZE })
		Layers.own(trove, icon)
	end
end

local function buildToasts(sections: Instance, trove: Trove)
	local row = section(sections, trove, "Toast: press to show one")
	for _, tone in TOAST_TONES do
		button(row, trove, {
			text = tone,
			theme = "gray",
			style = "Chunky",
			onActivated = function()
				Toast.show(`A toast of tone {tone}`, tone)
			end,
		})
	end
end

-- The scrolling list of sections inside the body of the window.
local function buildSections(body: Instance): ScrollingFrame
	local sections = Instance.new("ScrollingFrame")
	sections.Name = "Sections"
	sections.BackgroundTransparency = 1
	sections.BorderSizePixel = 0
	sections.Position = UDim2.fromOffset(MARGIN, MARGIN)
	sections.Size = UDim2.new(1, -2 * MARGIN, 1, -2 * MARGIN)
	sections.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sections.CanvasSize = UDim2.new()
	sections.ScrollingDirection = Enum.ScrollingDirection.Y
	sections.ScrollBarThickness = MARGIN / 2
	listIn(sections, Enum.FillDirection.Vertical, false)
	sections.Parent = body
	return sections
end

-- Puts every piece in its section.
local function fill(sections: ScrollingFrame, trove: Trove)
	buildButtons(sections, trove)
	buildTexts(sections, trove)
	buildSlots(sections, trove)
	buildIcons(sections, trove)
	buildToasts(sections, trove)
end

local function buildRoot(): Frame
	local root = Instance.new("Frame")
	root.Name = "Gallery"
	-- Under every panel and toast of its layer: an open panel covers the launcher.
	root.ZIndex = -1
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	return root
end

-- Builds the gallery under `parent`: a small button at the top that opens a window with every
-- piece, which its close button closes. Closed by default, so it stays out of the way of play.
function Gallery.build(parent: Instance, ctx: ClientContext.ClientContext): ScreenHandle
	local trove = Trove.new()
	local root = trove:Add(buildRoot())

	-- The launcher hides while the window is open: drawn after it, it would sit on top of it.
	local launcher: Button.Handle
	local window = Window.new(root, {
		title = "Gallery",
		header = "purple",
		icon = "Index",
		size = WINDOW_SIZE,
		onClose = function()
			launcher.instance.Visible = true
		end,
	})
	Layers.own(trove, window)
	fill(buildSections(window.body), trove)

	launcher = button(root, trove, {
		text = "Gallery",
		theme = "purple",
		style = "Stud",
		onActivated = function()
			launcher.instance.Visible = false
			window.open()
		end,
	})
	launcher.instance.Name = "Launcher"
	launcher.instance.Position = LAUNCHER_PLACE
	launcher.instance.Size = LAUNCHER_SIZE
	trove:Connect(ctx.Input.InterfaceBegan, function(action: ClientContext.InterfaceAction)
		-- It is no panel, so nobody else closes it with the key that goes back.
		if action == "Back" and not launcher.instance.Visible then
			window.close()
			launcher.instance.Visible = true
		end
	end)
	root.Parent = parent

	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return Gallery
