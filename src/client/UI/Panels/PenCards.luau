--!strict
-- PenCards: what the grid of the pen panel holds: a card per beast, its slot over its name and what it
-- makes, with the stickers of its size and of its mutation; and at the end the place that the next
-- level of the Pen upgrade opens.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local ItemSlot = require(script.Parent.Parent.Primitives.ItemSlot)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local PanelWindow = require(script.Parent.PanelWindow)

local BEAST_ICON = "Paw"
local LOCK_ICON = "Lock"
local SMALL = Theme.Sizes.Text.small.Height
local TEXTS = Copy.Panels.Pen
-- After any beast.
local LAST = 10000

-- One beast of the grid: built for one kind of beast, and moved with `place` to its place in the pen.
export type Card = {
	entry: Economy.PenEntry,
	slot: ItemSlot.Handle,
	trove: Packages.Trove,
	place: (index: number) -> (),
}

local PenCards = {}

-- Places `slot` at the top of `card`, over `title`, in up to two lines, and `note`, owned by `trove`.
local function fill(
	card: Frame,
	slot: ItemSlot.Handle,
	words: { read title: string, read note: string },
	trove: Packages.Trove
)
	Layers.own(trove, slot)
	slot.instance.AnchorPoint = Vector2.new(0.5, 0)
	slot.instance.Position = UDim2.fromScale(0.5, 0)
	-- Two lines for the name: that of a mutation does not fit in one.
	local title = Label.new(card, { text = words.title, size = "small" })
	Layers.own(trove, title)
	title.instance.Position = UDim2.new(0, 0, 1, -3 * SMALL)
	title.instance.Size = UDim2.new(1, 0, 0, 2 * SMALL)
	local note = Label.new(card, { text = words.note, size = "small" })
	Layers.own(trove, note)
	note.instance.Position = UDim2.new(0, 0, 1, -SMALL)
end

-- The card of the beast `entry` in `grid`, without a place yet; picking it calls `choose` with the one it
-- has by then.
function PenCards.beast(
	grid: Instance,
	entry: Economy.PenEntry,
	choose: (index: number) -> ()
): Card
	local trove, place = Trove.new(), 0
	local card: Frame = trove:Add(Layers.frame("Beast", nil))
	local slot = ItemSlot.new(card, {
		icon = BEAST_ICON,
		rarity = BeastRegistry.get(entry.species).rarity,
		tag = PanelWindow.tagOf(entry),
		onActivated = function()
			choose(place)
		end,
	})
	PanelWindow.markMutation(slot.instance, entry, Theme.Panels.Gem, trove)
	local words = { title = PanelWindow.nameOf(entry), note = PanelWindow.rateOf(entry) }
	fill(card, slot, words, trove)
	card.Parent = grid
	return {
		entry = entry,
		slot = slot,
		trove = trove,
		place = function(index: number)
			if index ~= place then
				place = index
				card.LayoutOrder = index
				card.Name, slot.instance.Name = `Beast{index}`, `Slot{index}`
			end
		end,
	}
end

-- The places that `level` of the Pen upgrade opens, at the end of `grid` and owned by `trove`; picking
-- them calls `onPicked`.
function PenCards.locked(grid: Instance, level: number, onPicked: () -> (), trove: Packages.Trove)
	local card: Frame = trove:Add(Layers.frame("LockedPlace", nil))
	card.LayoutOrder = LAST
	local slot = ItemSlot.new(card, { icon = LOCK_ICON, onActivated = onPicked })
	slot.instance.Name = "LockedSlot"
	local words = {
		title = string.format(TEXTS.Locked, level),
		note = string.format(TEXTS.LockedSpaces, Upgrades.Pen.Step),
	}
	fill(card, slot, words, trove)
	card.Parent = grid
end

return PenCards
