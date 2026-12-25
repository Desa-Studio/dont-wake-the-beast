--!strict
-- Sign: what the Dream Bed of a plot says over itself: how long who sleeps has left, that it is up or how it
-- grew; and the player's own, while it is empty, that it wants somebody (Config/Copy/Dreams).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bed = require(ReplicatedStorage.Shared.Config.Bed)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BedRules = require(ReplicatedStorage.Shared.Rules.BedRules)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pill = require(script.Parent.Parent.Parent.UI.World.Pill)

export type Sign = {
	read pill: Pill.Pill,
	-- The bed, and what the sign hangs from.
	read bed: CFrame,
	read anchor: Part,
	isUnder: boolean,
	-- Whether it tells of one that is up: it hangs low then.
	isUp: boolean,
	-- What it says now.
	said: string?,
}

-- The bed the sign is over.
export type View = {
	read nap: BedRules.Nap?,
	read state: BedRules.State,
	-- How long the nap has left, in seconds.
	read left: number,
	read isOwn: boolean,
	-- Whether nobody new may sleep in it.
	read isClosed: boolean,
	-- The size of the one that grows on the bed right now, nil while none does.
	read grew: string?,
	read isHidden: boolean,
}

local TEXTS = Copy.Dreams
local SIZE = Vector2.new(350, 42)
local SCALE = 0.6
local ASLEEP = ColorSequence.new(Color3.fromRGB(160, 132, 255), Color3.fromRGB(86, 62, 196))
local UP = ColorSequence.new(Color3.fromRGB(255, 220, 96), Color3.fromRGB(244, 150, 30))
local LARGE = "Large"
-- A sign that would move less than this part of where it is stays.
local STILL = 1e-4

local Sign = {}

-- A sign of the bed at `bed`, in `parent`, that does not show yet; `trove` takes it down.
function Sign.new(bed: CFrame, parent: Instance, trove: Packages.Trove): Sign
	local anchor = Pill.anchor("BedSign", bed * CFrame.new(Bed.SignOver))
	anchor.Parent = parent
	local pill = Pill.new({
		name = "BedSign",
		icon = "Sleep",
		size = SIZE,
		scale = SCALE,
		reach = Bed.SignStuds,
		colors = ASLEEP,
	}, anchor)
	pill.gui.Enabled = false
	trove:Add(function()
		pill.destroy()
	end)
	return { pill = pill, bed = bed, anchor = anchor, isUnder = false, isUp = false, said = nil }
end

-- What the sign over `view` says, nil for nothing.
local function wordsOf(view: View): string?
	if view.grew then
		return if view.grew == LARGE then TEXTS.GrewBig else TEXTS.Grew
	elseif view.nap == nil then
		if not view.isOwn then
			return nil
		end
		return if view.isClosed then TEXTS.SignClosed else TEXTS.Empty
	elseif view.state == "Awake" then
		return TEXTS.Up
	end
	local form = if view.nap.grown == LARGE then TEXTS.SignBig else TEXTS.Sign
	return string.format(form, Format.wait(math.max(0, view.left)))
end

-- Hangs `sign` where a camera at `camera` sees it. News of who is up hangs low from any distance: over the bed, the
-- line of goals covers it for who has just come back.
function Sign.hang(sign: Sign, camera: Vector3)
	local distance = (camera - sign.bed.Position).Magnitude
	local reach = Bed.SignNear + if sign.isUnder then Bed.SignSlack else 0
	local isUnder = sign.isUp or distance < reach
	sign.isUnder = isUnder
	local at = if isUnder
		then BedRules.signUnder(sign.bed, camera)
		else sign.bed:PointToWorldSpace(Bed.SignOver)
	if not at:FuzzyEq(sign.anchor.Position, STILL) then
		sign.anchor.Position = at
	end
end

-- Has `sign` say what `view` asks for.
function Sign.show(sign: Sign, view: View)
	local words, gui = wordsOf(view), sign.pill.gui
	sign.isUp = view.grew ~= nil or view.state == "Awake"
	gui.Enabled = words ~= nil and not view.isHidden
	gui.MaxDistance = if view.isOwn then Bed.OwnSignStuds else Bed.SignStuds
	if words and words ~= sign.said then
		sign.said = words
		sign.pill.write(words)
		sign.pill.paint(if sign.isUp then UP else ASLEEP)
	end
end

return Sign
