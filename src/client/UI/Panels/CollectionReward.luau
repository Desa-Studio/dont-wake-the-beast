--!strict
-- CollectionReward: the coins that a new species or a new mutation left on its card of the collection
-- panel: a green sign that pulses until it is collected, gray while the server answers, and that bursts in
-- sparks when it pays (spec 007). The card is what the player presses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Face = require(script.Parent.Parent.Primitives.Face)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local CollectionBurst = require(script.Parent.CollectionBurst)

local FIND = Theme.Collection.Find
local OUTLINE = Theme.Sizes.Outline
local READY, WAITING = Theme.ButtonThemes.cash, Theme.ButtonThemes.gray

export type Handle = {
	-- Shows `coins`, or nothing with 0; gray while a claim `isWaiting`.
	read update: (coins: number, isWaiting: boolean) -> (),
	read burst: () -> (),
}

local CollectionReward = {}

-- The sign: an outline, the face of the button that collects the reward of a biome, a coin and the words.
local function buildSign(holder: Frame, trove: Packages.Trove): (Frame, Face.Parts, Label.Handle)
	local sign = Layers.frame("Find", holder)
	sign.AnchorPoint = Vector2.new(0.5, 1)
	sign.Position = UDim2.new(0.5, 0, 1, -FIND.Low)
	sign.Size = UDim2.new(1, 0, 0, FIND.Height)
	sign.BackgroundTransparency = 0
	sign.BackgroundColor3 = READY.Outline
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(FIND.Width, FIND.Height)
	limit.Parent = sign
	Layers.corner(sign, FIND.Corner + OUTLINE)
	local face = Face.new(sign, Theme.Sizes.Buttons.Glossy.Face, READY)
	face.group.Position = UDim2.fromOffset(OUTLINE, OUTLINE)
	face.group.Size = UDim2.new(1, -2 * OUTLINE, 1, -2 * OUTLINE)
	local coin = Icon.new(sign, { name = "Coin", size = FIND.Icon })
	Layers.own(trove, coin)
	coin.instance.AnchorPoint = Vector2.new(0, 0.5)
	coin.instance.Position = UDim2.new(0, -FIND.Over, 0.5, 0)
	coin.instance.ZIndex = Layers.Z.Icon
	local words = Label.new(sign, { text = "", size = "body" })
	Layers.own(trove, words)
	local left = FIND.Icon - FIND.Over + FIND.Gap
	words.instance.AnchorPoint = Vector2.new(0, 0.5)
	words.instance.Position = UDim2.new(0, left, 0.5, 0)
	words.instance.Size = UDim2.new(1, -left - 2 * OUTLINE, 1, -2 * OUTLINE)
	words.instance.ZIndex = Layers.Z.Text
	return sign, face, words
end

-- Builds the sign in `parent`, over its feet, hidden and owned by `trove`.
function CollectionReward.new(parent: Frame, trove: Packages.Trove): Handle
	local holder = Layers.frame("FindHolder", parent)
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = Layers.Z.Sticker
	local sign, face, words = buildSign(holder, trove)
	sign.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = sign
	local pulse: Pulse.Holder = {}
	trove:Add(function()
		Pulse.toggle(pulse, scale, false)
	end)
	return table.freeze({
		update = function(coins: number, isWaiting: boolean)
			sign.Visible = coins > 0
			if coins > 0 then
				words.setText(string.format(Copy.Home.Find.Coins, Format.short(coins)))
				Face.recolor(face, if isWaiting then WAITING else READY)
			end
			Pulse.toggle(pulse, scale, coins > 0 and not isWaiting)
		end,
		burst = function()
			-- Made when it pays: most cards never do while they show.
			CollectionBurst.new(holder, trove)()
		end,
	})
end

return CollectionReward
