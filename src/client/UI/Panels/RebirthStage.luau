--!strict
-- RebirthStage: what a rebirth is for, at a glance: the treadmill the player has, an arrow and, larger and
-- golden, the one they get, with how much faster it trains and what comes with some: a cart, or the pajamas
-- of the first one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Pajamas = require(ReplicatedStorage.Shared.Config.Pajamas)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Motion = require(script.Parent.Parent.Motion)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local CollectionGem = require(script.Parent.CollectionGem)
local PanelCards = require(script.Parent.PanelCards)
local PanelMoves = require(script.Parent.PanelMoves)
local RebirthDrawing = require(script.Parent.RebirthDrawing)

type ClientContext = ClientContext.ClientContext

local STAGE = ThemeWindows.Rebirth
local SMALL = Theme.Sizes.Text.small.Height
local TEXTS = Copy.Panels.Rebirth
local CENTER = Vector2.new(0.5, 0.5)

export type Handle = {
	-- What is drawn of both cards, for them to come in.
	read faces: { Frame },
	-- Shows the treadmill of `level`, the next one and whether a cart comes with it.
	read update: (level: number, cart: boolean) -> (),
	read shake: () -> (),
}

local RebirthStage = {}

-- A treadmill in `face`, from `aside` of its width to its right edge, and its level in the corner; returns
-- what says of which level it is and what turns it.
local function buildTreadmill(
	face: Frame,
	aside: number,
	ctx: ClientContext,
	trove: Packages.Trove
): RebirthDrawing.Handle
	local room = Layers.frame("Room", face)
	room.Position = UDim2.fromScale(aside, 0)
	room.Size = UDim2.fromScale(1 - aside, 1)
	room.ZIndex = Layers.Z.Line
	local drawing = RebirthDrawing.new(room, ctx, trove)
	local title = Label.new(face, { text = "", size = "body", align = "left" })
	Layers.own(trove, title)
	title.instance.Name = "Level"
	title.instance.Position = UDim2.fromOffset(1.5 * STAGE.Gap, STAGE.Gap / 2)
	title.instance.Size = UDim2.new(1, -2 * STAGE.Gap, 0, STAGE.Title)
	title.instance.ZIndex = Layers.Z.Text
	return table.freeze({
		show = function(level: number)
			title.setText(string.format(TEXTS.Level, level))
			drawing.show(level)
		end,
		sway = drawing.sway,
	})
end

-- A pill at the left of `face`, `above` pills from its foot, with a text after `icon`.
local function buildGain(
	face: Frame,
	props: { read name: string, read icon: string, read above: number },
	trove: Packages.Trove
): (Frame, Label.Handle)
	local pill = PanelCards.pill(face, props.name)
	pill.AnchorPoint = Vector2.new(0, 1)
	pill.Position =
		UDim2.new(0, STAGE.Gap, 1, -(STAGE.Gap + props.above * (STAGE.Pill + STAGE.Gap / 2)))
	pill.Size = UDim2.fromOffset(STAGE.Gain, STAGE.Pill)
	local icon = Icon.new(pill, { name = props.icon, size = STAGE.Pill })
	Layers.own(trove, icon)
	icon.instance.Rotation = Theme.Sizes.WindowIcon.Tilt
	icon.instance.ZIndex = Layers.Z.Icon
	local label = Label.new(
		pill,
		{ text = "", size = "small", align = "left", fill = Theme.Colors.Notes.good }
	)
	Layers.own(trove, label)
	local left = STAGE.Pill + STAGE.Gap
	label.instance.AnchorPoint = Vector2.new(0, 0.5)
	label.instance.Position = UDim2.new(0, left, 0.5, 0)
	label.instance.Size = UDim2.new(1, -(left + STAGE.Gap / 2), 0, SMALL)
	return pill, label
end

-- The arrow from one card to the other, which beats, with its middle `at` px after the first one.
local function buildArrow(stage: Frame, trove: Packages.Trove)
	-- The icon of the upgrades is an arrow up.
	local arrow = Icon.new(stage, { name = "Upgrades", size = STAGE.ArrowIcon })
	Layers.own(trove, arrow)
	arrow.instance.Name = "Arrow"
	arrow.instance.AnchorPoint = CENTER
	arrow.instance.Position = UDim2.new(STAGE.Now, STAGE.Arrow / 2, 0.5, 0)
	arrow.instance.Rotation = 90
	arrow.instance.ZIndex = Layers.Z.Sticker
	local scale = Instance.new("UIScale")
	scale.Parent = arrow.instance
	local stopPulse = Motion.pulse(scale)
	trove:Add(function()
		stopPulse()
	end)
end

-- How many times as fast as the treadmill of `level` the next one trains: "1.5".
local function fasterThan(level: number): string
	local now, next = Treadmill.Levels[level + 1], Treadmill.Levels[level + 2]
	return (
		string.gsub(string.format("%.1f", next.SpeedPerSecond / now.SpeedPerSecond), "%.0$", "")
	)
end

-- Builds both cards in `stage`, which they fill, owned by `trove`, and returns their handle.
function RebirthStage.new(stage: Frame, ctx: ClientContext, trove: Packages.Trove): Handle
	local now = PanelCards.new(stage, "Now", UDim2.fromScale(STAGE.Now, 1), STAGE.NowFace)
	local nextSize = UDim2.new(1 - STAGE.Now, -STAGE.Arrow, 1, 0)
	local next = PanelCards.new(stage, "Upcoming", nextSize, STAGE.NextFace)
	next.place.AnchorPoint = Vector2.new(1, 0)
	next.place.Position = UDim2.fromScale(1, 0)
	local rays = Layers.frame("Rays", next.face)
	rays.ClipsDescendants = true
	CollectionGem.rays(
		rays,
		{ color = Theme.Colors.White, share = STAGE.Rays, fade = STAGE.RaysFade },
		trove
	)
	local current = buildTreadmill(now.face, 0, ctx, trove)
	local upcoming = buildTreadmill(next.face, STAGE.Aside, ctx, trove)
	if ctx.deps.frame then
		trove:Connect(ctx.deps.frame, function(step: number)
			debug.profilebegin("RebirthStage")
			current.sway(step)
			upcoming.sway(step)
			debug.profileend()
		end)
	end
	buildArrow(stage, trove)
	local _, faster = buildGain(next.face, { name = "Faster", icon = "Speed", above = 0 }, trove)
	local cart, cartText =
		buildGain(next.face, { name = "CartReward", icon = "Cart", above = 1 }, trove)
	cartText.setText(TEXTS.Cart)
	-- In the place of the cart: that rebirth gives none.
	local pajamas, pajamasText =
		buildGain(next.face, { name = "PajamasReward", icon = "Pajamas", above = 1 }, trove)
	pajamasText.setText(TEXTS.Pajamas)
	return table.freeze({
		faces = table.freeze({ now.face, next.face }),
		update = function(level: number, hasCart: boolean)
			current.show(level)
			upcoming.show(level + 1)
			faster.setText(string.format(TEXTS.Faster, fasterThan(level)))
			cart.Visible = hasCart
			pajamas.Visible = level + 1 == Pajamas.Rebirths
		end,
		shake = PanelMoves.shaker(next.face, trove),
	})
end

return RebirthStage
