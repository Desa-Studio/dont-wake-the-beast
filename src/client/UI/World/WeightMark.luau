--!strict
-- WeightMark: one mark over a sleeping beast: a pill in a BillboardGui with an icon and a word, Easy,
-- Risky or Too heavy, or that it heard the player, whatever it weighs. It pops when it appears and when it says another thing, and pulses while it says
-- Too heavy. WeightIndicator decides what it says and over which beast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

-- What a mark says.
export type Indicator = MovementRules.Indicator | "heard"

local TEXTS = Copy.Hud.Marks
local MARK = Theme.Sizes.WeightMark
local COLORS = Theme.Colors
local TIMING = Theme.Motion

-- What a mark shows for each indicator: its icon in Assets, its text and its colors.
type Look = { read icon: string, read text: string, read colors: ColorSequence }

local LOOKS: { [Indicator]: Look } = {
	reach = table.freeze({ icon = "Reach", text = TEXTS.reach, colors = COLORS.Marks.reach }),
	tight = table.freeze({ icon = "Tight", text = TEXTS.tight, colors = COLORS.Marks.tight }),
	heavy = table.freeze({ icon = "Heavy", text = TEXTS.heavy, colors = COLORS.Marks.heavy }),
	heard = table.freeze({ icon = "Sound", text = TEXTS.heard, colors = COLORS.Marks.heard }),
}
table.freeze(LOOKS)

-- The billboard, what changes in it, the beast it is over with what it says of it, and the pulse it has
-- while that is heavy. `size` is the scale of the whole mark, and `scale`, the one that pulses.
export type Mark = {
	gui: BillboardGui,
	whole: Frame,
	size: UIScale,
	scale: UIScale,
	fill: UIGradient,
	text: Layers.Text,
	icons: { [string]: GuiObject },
	beast: string?,
	indicator: Indicator?,
	stopPulse: (() -> ())?,
	pop: Tween?,
}

local WeightMark = {}

-- The pill of a mark: a gradient under studs, an outline, an inner line and its text.
local function buildPanel(body: Frame): (UIGradient, Layers.Text)
	local panel = Layers.frame("Panel", body)
	Layers.corner(panel, MARK.Corner)
	local fill = Layers.paint(panel, COLORS.Marks.reach)
	Layers.stroke(panel, COLORS.StrokeDark, MARK.Stroke)
	Layers.studs(panel, true)
	Layers.line(panel, Theme.Sizes.Bevel.Inset, COLORS.White, Theme.Sizes.Bevel.Fade)
	local text = Layers.text(panel, {
		name = "Text",
		text = "",
		font = Theme.Fonts.Hud,
		size = MARK.Text,
		stroke = MARK.TextStroke,
		tint = COLORS.StrokeDark,
		extruded = true,
	})
	local left = MARK.Icon + MARK.Padding
	text.box.Position = UDim2.fromOffset(left, 0)
	text.box.Size = UDim2.new(1, -(left + MARK.Padding), 1, 0)
	return fill, text
end

-- The icons of a mark, stacked at its left as a tilted sticker; one shows at a time.
local function buildIcons(body: Frame, trove: Packages.Trove): { [string]: GuiObject }
	local holder = Layers.frame("Icons", body)
	holder.Size = UDim2.fromOffset(MARK.Icon, MARK.Icon)
	holder.AnchorPoint = Vector2.new(0, 0.5)
	holder.Position = UDim2.new(0, MARK.Padding / 2, 0.5, 0)
	holder.Rotation = MARK.Tilt
	holder.ZIndex = Layers.Z.Sticker
	local icons: { [string]: GuiObject } = {}
	for _, look in LOOKS do
		local icon = Icon.new(holder, { name = look.icon, size = MARK.Icon })
		Layers.own(trove, icon)
		icon.instance.Name = look.icon
		icon.instance.Visible = false
		icons[look.icon] = icon.instance
	end
	return icons
end

-- A new mark in `holder`, owned by `trove`, hidden until it is put over a beast.
function WeightMark.new(holder: ScreenGui, trove: Packages.Trove): Mark
	local gui: BillboardGui = trove:Add(Instance.new("BillboardGui"))
	gui.Name = "WeightMark"
	gui.LightInfluence = 0
	gui.MaxDistance = BeastLook.MarkDistance
	gui.Enabled = false
	local whole = Layers.frame("Whole", gui)
	whole.AnchorPoint = Vector2.new(0.5, 0.5)
	whole.Position = UDim2.fromScale(0.5, 0.5)
	whole.Size = UDim2.fromOffset(MARK.Size.X, MARK.Size.Y)
	local size = Instance.new("UIScale")
	size.Parent = whole
	local body = Layers.frame("Body", whole)
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = body
	local fill, text = buildPanel(body)
	local icons = buildIcons(body, trove)
	gui.Parent = holder
	return {
		gui = gui,
		whole = whole,
		size = size,
		scale = scale,
		fill = fill,
		text = text,
		icons = icons,
	}
end

-- How large a mark that says `indicator` is, in px at its full size.
function WeightMark.sizeOf(indicator: Indicator): Vector2
	return if indicator == "heard" then MARK.Heard else MARK.Size
end

-- Paints on `mark` what it says for `indicator`.
local function paint(mark: Mark, indicator: Indicator)
	local look, size = LOOKS[indicator], WeightMark.sizeOf(indicator)
	mark.whole.Size = UDim2.fromOffset(size.X, size.Y)
	mark.fill.Color = look.colors
	Layers.write(mark.text, look.text)
	for name, icon in mark.icons do
		icon.Visible = name == look.icon
	end
end

-- How many studs over the middle of its body the mark of `beast` floats: clear of its drawing.
function WeightMark.liftOf(beast: ClientContext.NearBeast): number
	return math.max(MARK.Lift, beast.top + BeastLook.MarkClear)
end

-- Puts `mark`, at `factor` times its size, over `beast` with the look of `indicator`, painted again only
-- when that changed.
function WeightMark.show(
	mark: Mark,
	beast: ClientContext.NearBeast,
	indicator: Indicator,
	factor: number
)
	if mark.gui.Adornee ~= beast.body then
		mark.gui.Adornee = beast.body
	end
	local size = WeightMark.sizeOf(indicator) * factor
	mark.gui.Size = UDim2.fromOffset(size.X, size.Y)
	-- Straight up in the world: StudsOffset would go up the screen, not where WeightIndicator looks.
	mark.gui.StudsOffsetWorldSpace = Vector3.new(0, WeightMark.liftOf(beast), 0)
	local isNew = mark.beast ~= beast.id or mark.indicator ~= indicator
	if mark.indicator ~= indicator then
		mark.indicator = indicator
		paint(mark, indicator)
	end
	mark.beast = beast.id
	if isNew then
		mark.size.Scale = factor * TIMING.PopScale
		local pop = TweenService:Create(mark.size, TIMING.Pop, { Scale = factor })
		mark.pop = pop
		pop:Play()
	elseif mark.pop == nil or mark.pop.PlaybackState == Enum.PlaybackState.Completed then
		mark.size.Scale = factor
	end
	Pulse.toggle(mark, mark.scale, indicator == "heavy")
	mark.gui.Enabled = true
end

-- Hides `mark`: the next beast it is put over takes its Adornee.
function WeightMark.hide(mark: Mark)
	mark.gui.Enabled = false
	mark.beast = nil
	WeightMark.rest(mark)
end

-- Takes `mark` out of the loop of Motion.
function WeightMark.rest(mark: Mark)
	Pulse.toggle(mark, mark.scale, false)
end

return WeightMark
