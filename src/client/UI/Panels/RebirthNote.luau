--!strict
-- RebirthNote: what the window of the rebirth (RebirthPanel) says in the place of its bars: what else stands in the
-- way, or the warning that every coin goes and, over it, the biome that those coins nearly open (spec 012, AX).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext

local TEXTS = Copy.Panels.Rebirth
local NOTES = Theme.Colors.Notes
-- How much of the height the biome takes, over a warning of two lines.
local TIP_SHARE = 0.36

export type Handle = {
	-- Says `note`, with `tip` over it, or nothing.
	read set: (note: string?, tip: string?) -> (),
}

local RebirthNote = {}

-- What the coins of the player nearly open or can open now, nil when that is far.
function RebirthNote.tipOf(ctx: ClientContext): string?
	local view = ctx.GoalControls.biomeFirst()
	local biome = if view then view.goal.Biome else nil
	if view == nil or biome == nil then
		return nil
	elseif view.have >= view.need then
		return string.format(TEXTS.HasBiome, biome)
	end
	return string.format(TEXTS.NearBiome, Format.shortUp(view.need - view.have), biome)
end

-- Builds it in `bottom`, of `size`, owned by `trove`.
function RebirthNote.new(bottom: Frame, size: UDim2, trove: Packages.Trove): Handle
	local place = Layers.frame("Notes", bottom)
	place.Size = size
	local function line(name: string, fill: ColorSequence): Label.Handle
		local label = Label.new(place, { text = "", size = "body", fill = fill })
		Layers.own(trove, label)
		label.instance.Name = name
		return label
	end
	local tip, note = line("Tip", NOTES.good), line("Note", NOTES.bad)
	tip.instance.Size = UDim2.fromScale(1, TIP_SHARE)
	note.instance.AnchorPoint = Vector2.new(0, 1)
	note.instance.Position = UDim2.fromScale(0, 1)
	return table.freeze({
		set = function(text: string?, tipText: string?)
			place.Visible = text ~= nil
			note.setText(text or "")
			tip.instance.Visible = tipText ~= nil
			tip.setText(tipText or "")
			note.instance.Size = UDim2.fromScale(1, if tipText then 1 - TIP_SHARE else 1)
		end,
	})
end

return RebirthNote
