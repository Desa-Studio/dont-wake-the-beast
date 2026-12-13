--!strict
-- PanelButtons: the HUD buttons that open the pen and the upgrades panels, a column at the left
-- edge under Roblox's top bar, clear of the thumbstick that holds the bottom-left corner on touch.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Button = require(script.Parent.Parent.Primitives.Button)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext

local NAME = "PanelButtons"
local STYLE: Theme.ButtonStyle = "Stud"
local BUTTON_SIZE = Theme.Sizes.Buttons[STYLE].Size
local PLACE = Theme.Panels.Buttons

-- Each button, top to bottom: its name, label, icon, theme and the panel it opens.
type Spec = {
	read name: string,
	read text: string,
	read icon: string,
	read theme: string,
	read panel: ClientContext.PanelName,
}

local BUTTONS: { Spec } = {
	{ name = "PenButton", text = "Pen", icon = "Paw", theme = "blue", panel = "Pen" },
	{
		name = "UpgradesButton",
		text = "Upgrades",
		icon = "Upgrades",
		theme = "green",
		panel = "Upgrades",
	},
}
table.freeze(BUTTONS)

local PanelButtons = {}

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function PanelButtons.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.Position = UDim2.fromOffset(PLACE.Margin, PLACE.Margin)
	root.Size = UDim2.fromOffset(BUTTON_SIZE.X, #BUTTONS * (BUTTON_SIZE.Y + PLACE.Gap))
	for index, spec in BUTTONS do
		local button = Button.new(root, {
			text = spec.text,
			theme = spec.theme,
			style = STYLE,
			icon = spec.icon,
			onActivated = function()
				ctx.PanelControls.open(spec.panel)
			end,
		})
		Layers.own(trove, button)
		button.instance.Name = spec.name
		button.instance.Position = UDim2.fromOffset(0, (index - 1) * (BUTTON_SIZE.Y + PLACE.Gap))
	end
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return PanelButtons
