--!strict
-- PanelButtons: the HUD buttons that open the pen, the upgrades and the rebirth panels, a column at
-- the left edge under Roblox's top bar, clear of the thumbstick that holds the bottom-left corner on
-- touch. The economy and the progress belong to them, so they also tell the player why the server
-- refused a sale, a purchase, a drink, the treadmill or a rebirth, as a bad toast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Button = require(script.Parent.Parent.Primitives.Button)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext

local NAME = "PanelButtons"
local STYLE: Theme.ButtonStyle = "Stud"
local BUTTON_SIZE = Theme.Sizes.Buttons[STYLE].Size
local PLACE = Theme.Panels.Buttons
-- What the player reads when the server refuses a sale or a purchase, by the code of the refusal.
local REFUSALS: { [string]: string } = {
	no_coins = "Not enough coins!",
	max_level = "Already maxed out!",
	needs_cart = "You need a cart for that.",
	no_such_beast = "That beast is gone. Try again.",
	too_far = "Go to your pen to choose.",
	still_full = "Still no room. Sell the new beast instead.",
	nothing_waiting = "That beast is gone.",
}
table.freeze(REFUSALS)
-- The same for the treadmill, the Energy Drink and the rebirth.
local PROGRESS_REFUSALS: { [string]: string } = {
	no_coins = "Not enough coins!",
	needs_coins = "Not enough coins!",
	needs_speed = "Train more Speed first.",
	carrying = "Drop off your beast first.",
	training = "Step off the treadmill first.",
	max_rebirths = "Max rebirths reached!",
	too_far = "Step onto your treadmill first.",
}
table.freeze(PROGRESS_REFUSALS)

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
	{
		name = "RebirthButton",
		text = "Rebirth",
		icon = "Rebirth",
		theme = "orange",
		panel = "Rebirth",
	},
}
table.freeze(BUTTONS)

local PanelButtons = {}

-- Tells the player why the server refused, as a bad toast, when `texts` has words for `code`.
local function explain(texts: { [string]: string }, code: string)
	local text = texts[code]
	if text then
		Toast.show(text, "bad")
	end
end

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
	trove:Connect(ctx.EconomyControls.Refused, function(code: string)
		explain(REFUSALS, code)
	end)
	trove:Connect(ctx.ProgressControls.Refused, function(code: string)
		explain(PROGRESS_REFUSALS, code)
	end)
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return PanelButtons
