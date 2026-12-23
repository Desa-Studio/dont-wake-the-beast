--!strict
-- PanelButtons: the HUD buttons that open the pen, the upgrades, the rebirth, the biomes and the index
-- panels, a column at the left edge under Roblox's top bar, clear of the thumbstick that holds the
-- bottom-left corner on touch. On a phone, two columns of tiles with those of every trip; the others
-- wait inside More, with the settings (decision D103). The economy, the progress, the cart and the
-- biomes belong to them, so they also tell the player why the server refused a sale, a purchase, a
-- drink, the treadmill, a rebirth, the cart or a biome, as a bad toast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local KeyHint = require(script.Parent.Parent.Primitives.KeyHint)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)
local ChatRoom = require(script.Parent.ChatRoom)
local HudLayout = require(script.Parent.HudLayout)
local PanelMarks = require(script.Parent.PanelMarks)

type ClientContext = ClientContext.ClientContext

local NAME = "PanelButtons"
local STYLE: Theme.ButtonStyle = "Stud"
local BUTTON_SIZE = Theme.Sizes.Buttons[STYLE].Size
local TILE_SIZE = Theme.Sizes.ButtonTile.Size
local PLACE = Theme.Panels.Buttons
local TILE_COLUMNS = 2
-- What the player reads when the server refuses, by who asked and the code of the refusal.
local REFUSALS = Copy.Refusals
-- Any other refusal of a biome: its button was waiting, so it never goes back without a word.
local BIOME_FAILED = "That didn't work. Try again."

-- Each button, top to bottom: its name, label, icon, theme and the panel it opens. `on` is where it
-- shows: everywhere when absent.
type Spec = {
	read name: string,
	read text: string,
	read icon: string,
	read theme: string,
	read panel: ClientContext.PanelName,
	read on: ("phone" | "bigger")?,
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
	{
		name = "BiomesButton",
		text = Copy.Panels.Biomes,
		icon = "Meadow",
		theme = "yellow",
		panel = "Biomes",
		on = "bigger",
	},
	{
		name = "IndexButton",
		text = Copy.Panels.Index,
		icon = "Index",
		theme = "blue",
		panel = "Index",
		on = "bigger",
	},
	{
		name = "MoreButton",
		text = Copy.Panels.More,
		icon = "More",
		theme = "yellow",
		panel = "More",
		on = "phone",
	},
}
table.freeze(BUTTONS)
-- The panels that wait inside More, whose marks More shows.
local INSIDE_MORE: { ClientContext.PanelName } = { "Biomes", "Index", "Settings" }
table.freeze(INSIDE_MORE)

local PanelButtons = {}

-- Tells the player why the server refused, as a bad toast, when `texts` has words for `code`.
local function explain(texts: { [string]: string }, code: string)
	local text = texts[code]
	if text then
		Toast.show(text, "bad")
	end
end

-- Shows or hides the mark that says `panel` has something new, on its button and on More if it is
-- inside.
PanelButtons.setMark = PanelMarks.set

-- How far from the left edge of the HUD the piece at the right of the buttons goes, on a phone's
-- layer or on a bigger one.
function PanelButtons.right(compact: boolean): number
	local columns = if compact then TILE_COLUMNS else 1
	return PLACE.Margin + columns * ((if compact then TILE_SIZE.X else BUTTON_SIZE.X) + PLACE.Gap)
end

-- Puts the buttons that show in a column, or in two of tiles on a phone.
local function arrange(root: Frame, buttons: { Button.Handle }, compact: boolean)
	local size = if compact then TILE_SIZE else BUTTON_SIZE
	local columns = if compact then TILE_COLUMNS else 1
	local stepX, stepY = size.X + PLACE.Gap, size.Y + PLACE.Gap
	local count = 0
	for index, button in buttons do
		local on = BUTTONS[index].on
		local shows = on == nil or (on == "phone") == compact
		button.instance.Visible = shows
		if shows then
			local column, line = count % columns, count // columns
			button.setTile(compact)
			button.instance.Position = UDim2.fromOffset(column * stepX, line * stepY)
			count += 1
		end
	end
	root.Size = UDim2.fromOffset(columns * stepX, math.ceil(count / columns) * stepY)
end

-- Tells the player why the server refused what these panels and the cart ask for, and that a biome
-- they bought is open.
local function explainRefusals(ctx: ClientContext, trove: Packages.Trove)
	local function follow(refused: Packages.Signal<string>, texts: { [string]: string })
		trove:Connect(refused, function(code: string)
			explain(texts, code)
		end)
	end
	follow(ctx.EconomyControls.Refused, REFUSALS.Economy)
	follow(ctx.ProgressControls.Refused, REFUSALS.Progress)
	follow(ctx.CartControls.Refused, REFUSALS.Cart)
	trove:Connect(ctx.BiomeControls.Refused, function(code: string)
		Toast.show(REFUSALS.Biomes[code] or BIOME_FAILED, "bad")
	end)
	trove:Connect(ctx.BiomeControls.Bought, function(biome: string)
		Toast.show(`{biome} is open! Walk right in!`, "good")
	end)
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function PanelButtons.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.Position = UDim2.fromOffset(PLACE.Margin, PLACE.Margin)
	local buttons: { Button.Handle } = {}
	for _, spec in BUTTONS do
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
		local panels: { ClientContext.PanelName } = { spec.panel }
		if spec.panel == "More" then
			panels = INSIDE_MORE
		end
		PanelMarks.attach(button.instance, panels, trove)
		-- The gamepad has no button for each panel: it enters the menu at the first of them.
		local other: ClientContext.InterfaceAction? = if #buttons == 0 then "Menu" else nil
		Layers.own(trove, KeyHint.new(button.instance, ctx, spec.panel, other))
		table.insert(buttons, button)
	end
	explainRefusals(ctx, trove)
	HudLayout.follow(parent, trove, function(compact: boolean)
		arrange(root, buttons, compact)
	end)
	root.Parent = ChatRoom.holder(parent, trove)
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return PanelButtons
