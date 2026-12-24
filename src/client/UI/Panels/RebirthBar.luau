--!strict
-- RebirthBar: how much of what a rebirth asks for the player has: a bar after its icon, which is a check
-- once they have it all.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Shared.Infra.Format)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PanelMoves = require(script.Parent.PanelMoves)

local REBIRTH = ThemeWindows.Rebirth

export type Props = {
	read name: string,
	read icon: string,
	-- What the bar says, with a place for what the player has and one for what it asks.
	read text: string,
	-- 0 at the top of its parent, 1 at the bottom.
	read side: number,
}

export type Handle = {
	read update: (have: number, needed: number) -> (),
	-- Shakes the bar if the player lacks some of it.
	read shakeLack: () -> (),
}

local RebirthBar = {}

-- The icon `name` at the left of `row`.
local function buildIcon(row: Frame, name: string, trove: Packages.Trove): Frame
	local icon = Icon.new(row, { name = name, size = REBIRTH.BarIcon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = Vector2.new(0, 0.5)
	icon.instance.Position = UDim2.fromScale(0, 0.5)
	icon.instance.Rotation = Theme.Sizes.WindowIcon.Tilt
	return icon.instance
end

-- Builds the bar in `parent`, owned by `trove`.
function RebirthBar.new(parent: Frame, props: Props, trove: Packages.Trove): Handle
	local row = Layers.frame(props.name, parent)
	row.AnchorPoint = Vector2.new(0, props.side)
	row.Position = UDim2.fromScale(0, props.side)
	row.Size = UDim2.new(1, 0, 0, REBIRTH.Bar)
	local bar = ProgressBar.new(row, { tone = "calm" })
	Layers.own(trove, bar)
	local left = REBIRTH.BarIcon + REBIRTH.Gap
	bar.instance.Position = UDim2.fromOffset(left, 0)
	bar.instance.Size = UDim2.new(1, -left, 1, 0)
	local icon, check = buildIcon(row, props.icon, trove), buildIcon(row, "Check", trove)
	local lacks, shake = false, PanelMoves.shaker(row, trove)
	return table.freeze({
		shakeLack = function()
			if lacks then
				shake()
			end
		end,
		update = function(have: number, needed: number)
			lacks = have < needed
			bar.setValue(have / needed)
			bar.setText(string.format(props.text, Format.progress(have, needed)))
			check.Visible, icon.Visible = have >= needed, have < needed
		end,
	})
end

return RebirthBar
