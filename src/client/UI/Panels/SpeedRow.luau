--!strict
-- SpeedRow: the one row of the Speed ladder in the shop (decision D139): the step after the one the
-- player has, with its button, over a track with every step, where those the player has are lit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ShopConfig = require(ReplicatedStorage.Shared.Config.Shop)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local ShopRows = require(script.Parent.ShopRows)

local GROUP = "Speed"
local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local TIMING = Theme.Motion
local TRACK = Theme.Shop.Track
local TEXTS = Copy.Panels.Shop
-- The first multiplier of the ladder is that of who bought no step.
local TOP_STEP = #Treadmill.Ladder - 1

export type Handle = {
	-- Writes the row for a player who has `step` steps, with what the next one offers.
	read update: (step: number, offer: ShopRows.Offer) -> (),
}

-- One step of the track: what lights it, what marks it as the one to buy, and what makes it spring.
type Cell = { lit: Frame, next: Frame, number: Label.Handle, pop: UIScale, popIn: Tween }

local SpeedRow = {}

-- The cell of `step` in `track`: a dark slot with its number, and over it the light of a step the
-- player has.
local function buildCell(track: Frame, step: number, trove: Packages.Trove): Cell
	local slot = Layers.frame(`Step{step}`, track)
	-- Placed by its center, around which it springs.
	slot.AnchorPoint = Vector2.new(0.5, 0.5)
	slot.Position = UDim2.fromScale((step - 0.5) / TOP_STEP, 0.5)
	slot.Size = UDim2.new(1 / TOP_STEP, -TRACK.Gap, 1, 0)
	slot.BackgroundTransparency = 0
	slot.BackgroundColor3 = COLORS.Slot
	Layers.corner(slot, TRACK.Corner)
	Layers.stroke(slot, COLORS.SlotStroke, TRACK.Stroke)
	Layers.studs(slot, false)
	local lit = Layers.frame("Lit", slot)
	lit.ZIndex = Layers.Z.Line
	Layers.corner(lit, TRACK.Corner)
	Layers.paint(lit, Theme.Shop.Scenes[GROUP])
	Layers.studs(lit, true)
	Layers.line(lit, TRACK.Stroke, COLORS.White, SIZES.Bevel.Fade)
	local next = Layers.frame("Next", slot)
	next.ZIndex = Layers.Z.Line
	Layers.corner(next, TRACK.Corner)
	Layers.stroke(next, COLORS.Highlight, TRACK.Next)
	local number = Label.new(slot, { text = `x{ShopRules.speedMultiplier(step)}`, size = "small" })
	Layers.own(trove, number)
	number.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	number.instance.Position = UDim2.fromScale(0.5, 0.5)
	number.instance.ZIndex = Layers.Z.Text
	local pop = Instance.new("UIScale")
	pop.Parent = slot
	local popIn: Tween = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 }))
	return { lit = lit, next = next, number = number, pop = pop, popIn = popIn }
end

-- The track at the bottom of `card`; returns what writes it for a player who has `step` steps.
local function buildTrack(card: Frame, trove: Packages.Trove): (step: number) -> ()
	local track = Layers.frame("Track", card)
	track.AnchorPoint = Vector2.new(0.5, 1)
	track.Position = UDim2.new(0.5, 0, 1, -TRACK.Bottom)
	track.Size = UDim2.new(1, -2 * TRACK.Bottom, 0, TRACK.Height)
	track.ZIndex = Layers.Z.Text
	local cells: { Cell } = {}
	for step = 1, TOP_STEP do
		cells[step] = buildCell(track, step, trove)
	end
	local last: number? = nil
	return function(step: number)
		-- Nothing springs the first time.
		local before = last or step
		last = step
		for index, cell in cells do
			local has = index <= step
			cell.lit.Visible, cell.next.Visible = has, index == step + 1
			cell.number.setFill(if index > step + 1 then TRACK.Off else nil)
			-- A step that arrives while the player is here springs.
			if has and index > before then
				cell.pop.Scale = TIMING.Toast.InScale
				cell.popIn:Play()
			end
		end
	end
end

-- What the row says it does for a player who has `step` steps.
local function effectOf(step: number, nextStep: ShopConfig.Product): string
	if step == 0 then
		return nextStep.EffectText
	elseif step == TOP_STEP then
		return TEXTS.TopStep
	end
	local now, after = ShopRules.speedMultiplier(step), ShopRules.speedMultiplier(step + 1)
	return string.format(TEXTS.Step, now, after)
end

-- Builds the row in `list`, at `order`, owned by `trove`, and returns its handle. `onBuy` buys the step
-- the row shows.
function SpeedRow.new(list: Instance, order: number, onBuy: () -> (), trove: Packages.Trove): Handle
	local first = ShopConfig.Products[assert(ShopRules.keyOf(1), "the Speed ladder has no step")]
	local row = ShopRows.new(list, {
		key = GROUP,
		name = first.DisplayName,
		effect = first.EffectText,
		loud = false,
		icon = first.Icon,
		group = GROUP,
		order = order,
		foot = TRACK.Top + TRACK.Height + TRACK.Bottom,
		onBuy = onBuy,
	}, trove)
	local showTrack = buildTrack(row.card, trove)
	local last: number? = nil
	return table.freeze({
		update = function(step: number, offer: ShopRows.Offer)
			-- After the last step the row stays on it.
			local key = ShopRules.keyOf(math.min(step + 1, TOP_STEP))
			local item = if key then ShopConfig.Products[key] else first
			row.setName(item.DisplayName)
			row.setIcon(item.Icon)
			row.setEffect(effectOf(step, item))
			row.update(offer)
			showTrack(step)
			if last and step > last then
				row.pop()
			end
			last = step
		end,
	})
end

return SpeedRow
