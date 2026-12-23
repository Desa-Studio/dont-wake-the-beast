--!strict
-- CollectionFooter: the bottom of a page of the collection panel: what the page asks for over the bar
-- of how much of it the player has, and the button of its reward, which pulses while it can be
-- collected and bursts in sparks when it pays.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)
local CollectionBurst = require(script.Parent.CollectionBurst)
local PanelWindow = require(script.Parent.PanelWindow)

local FOOTER = Theme.Collection.Footer
local SIZES = Theme.Sizes

-- What the button does: go back to the game to catch, collect, wait for the server or go to the biomes.
export type Action = "catch" | "claim" | "claiming" | "biomes"

-- What the footer says. Without `have` there is no bar; without `action`, no button.
export type Offer = {
	read caption: string,
	read have: number?,
	read total: number?,
	read action: Action?,
	read text: string?,
	-- Whether the reward was collected, which takes the place of the button.
	read claimed: boolean?,
}

export type Handle = {
	read update: (offer: Offer) -> (),
	-- Gives the button `width` px.
	read place: (width: number) -> (),
	read burst: () -> (),
}

-- How the button is for each action: its theme and its sticker.
type Look = { read theme: string, read icon: string? }
local LOOKS: { [Action]: Look } = {
	catch = { theme = "green" },
	claim = { theme = "cash", icon = "Coin" },
	claiming = { theme = "gray" },
	biomes = { theme = "blue", icon = "Lock" },
}
for _, look in LOOKS do
	table.freeze(look)
end
table.freeze(LOOKS)

local CollectionFooter = {}

-- The sign that the reward was collected: a check and the word, on a plate.
local function buildClaimed(holder: Frame, trove: Packages.Trove): Frame
	local plate = Layers.frame("Claimed", holder)
	PanelWindow.dress(plate)
	local check = Icon.new(plate, { name = "Check", size = FOOTER.Check })
	Layers.own(trove, check)
	check.instance.AnchorPoint = Vector2.new(0, 0.5)
	check.instance.Position = UDim2.new(0, FOOTER.Gap, 0.5, 0)
	check.instance.ZIndex = Layers.Z.Icon
	local word = Label.new(plate, { text = Copy.Collection.Claimed, size = "body" })
	Layers.own(trove, word)
	local left = FOOTER.Check + 2 * FOOTER.Gap
	word.instance.AnchorPoint = Vector2.new(0, 0.5)
	word.instance.Position = UDim2.new(0, left, 0.5, 0)
	word.instance.Size = UDim2.new(1, -(left + FOOTER.Gap), 0, SIZES.Text.body.Height)
	word.instance.ZIndex = Layers.Z.Text
	return plate
end

-- The words over the bar, in `parent`.
local function buildWords(parent: Frame, trove: Packages.Trove): (Label.Handle, ProgressBar.Handle)
	local caption = Label.new(parent, { text = "", size = "small" })
	Layers.own(trove, caption)
	caption.instance.Name = "Caption"
	caption.instance.Size = UDim2.new(1, 0, 0, FOOTER.Caption)
	local bar = ProgressBar.new(parent, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.AnchorPoint = Vector2.new(0, 1)
	bar.instance.Position = UDim2.fromScale(0, 1)
	bar.instance.Size = UDim2.new(1, 0, 0, FOOTER.Bar)
	return caption, bar
end

-- What changes after the footer is built.
type Parts = {
	words: Frame,
	caption: Label.Handle,
	bar: ProgressBar.Handle,
	-- The place of the button at the right, which pulses as one, and what takes it.
	holder: Frame,
	scale: UIScale,
	button: Button.Handle,
	claimed: Frame,
	pulse: Pulse.Holder,
	width: number,
	action: Action?,
}

local function build(parent: Frame, onPress: () -> (), trove: Packages.Trove): Parts
	local words = Layers.frame("Words", parent)
	local caption, bar = buildWords(words, trove)
	local holder = Layers.frame("Reward", parent)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local button =
		Button.new(holder, { text = "", theme = "gray", style = "Glossy", onActivated = onPress })
	Layers.own(trove, button)
	button.instance.Name = "RewardButton"
	button.instance.Size = UDim2.fromScale(1, 1)
	return {
		words = words,
		caption = caption,
		bar = bar,
		holder = holder,
		scale = scale,
		button = button,
		claimed = buildClaimed(holder, trove),
		pulse = {},
		width = 0,
		action = nil,
	}
end

-- Gives the words what the button leaves of the footer.
local function arrange(parts: Parts)
	local taken = if parts.holder.Visible then parts.width + FOOTER.Gap else 0
	-- By its middle: it grows as much to each side when it pulses, and never over the bar.
	parts.holder.Position = UDim2.new(1, -parts.width / 2, 0.5, 0)
	parts.holder.Size = UDim2.new(0, parts.width, 1, 0)
	parts.words.Size = UDim2.new(1, -taken, 1, 0)
end

local function update(parts: Parts, offer: Offer)
	local have, total, action = offer.have, offer.total, offer.action
	parts.action = action
	parts.caption.setText(offer.caption)
	parts.bar.instance.Visible = have ~= nil
	if have and total then
		parts.bar.setValue(if total > 0 then have / total else 0)
		parts.bar.setText(`{have}/{total}`)
	end
	local claimed, button = offer.claimed == true, parts.button
	parts.claimed.Visible, button.instance.Visible = claimed, action ~= nil
	parts.holder.Visible = claimed or action ~= nil
	if action then
		button.setText(offer.text or "")
		button.setTheme(LOOKS[action].theme)
		button.setIcon(LOOKS[action].icon)
		button.setDisabled(action == "claiming")
	end
	Pulse.toggle(parts.pulse, parts.scale, action == "claim")
	arrange(parts)
end

-- Builds the footer in `parent`, which it fills, owned by `trove`. `onAction` is told of each press.
function CollectionFooter.new(
	parent: Frame,
	onAction: (action: Action) -> (),
	trove: Packages.Trove
): Handle
	local parts: Parts
	parts = build(parent, function()
		if parts.action then
			onAction(parts.action)
		end
	end, trove)
	trove:Add(function()
		Pulse.toggle(parts.pulse, parts.scale, false)
	end)
	return table.freeze({
		update = function(offer: Offer)
			update(parts, offer)
		end,
		place = function(width: number)
			parts.width = width
			arrange(parts)
		end,
		burst = CollectionBurst.new(parts.holder, trove),
	})
end

return CollectionFooter
