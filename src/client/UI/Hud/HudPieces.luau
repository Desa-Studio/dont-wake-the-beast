--!strict
-- HudPieces: where the HUD draws something now, for what floats over the world under it.
local HudPieces = {}

-- What a screen of the HUD wears that comes and goes over the others, as the pin of Hud/BeastArrow.
local FLOATS = "Floats"
-- Where Roblox puts its jump button under the PlayerGui, and how much wider than its corner that of the
-- thumbstick is, which it does not say.
local JUMP_PATH = { "TouchGui", "TouchControlFrame", "JumpButton" }
table.freeze(JUMP_PATH)
local STICK = 1.3
local THUMB_GAP = 8

-- Whether `piece` draws something of its own, a sentence without a panel too, and does not only place
-- others.
local function draws(piece: GuiObject): boolean
	return piece:IsA("GuiButton")
		or piece.BackgroundTransparency < 1
		or piece:IsA("ImageLabel")
		or (piece:IsA("TextLabel") and piece.Text ~= "")
end

local function collect(parent: Instance, found: { Rect })
	for _, piece in parent:GetChildren() do
		if not piece:IsA("GuiObject") or not piece.Visible or piece:GetAttribute(FLOATS) then
			continue
		end
		if draws(piece) then
			-- What is inside is inside its place too, but for a sticker that sticks out a little.
			local from = piece.AbsolutePosition
			table.insert(found, Rect.new(from, from + piece.AbsoluteSize))
		else
			collect(piece, found)
		end
	end
end

-- The places on the screen, in real px, of every button, pill, bar, picture and text that shows under `root`,
-- without those of a screen that floats over the rest.
function HudPieces.places(root: Instance): { Rect }
	local found: { Rect } = {}
	collect(root, found)
	return found
end

-- Has `screen` count as nothing for what stays clear of the HUD: it is the one that goes round the others.
function HudPieces.float(screen: GuiObject)
	screen:SetAttribute(FLOATS, true)
end

-- Roblox's jump button under `guiRoot`, or nil while it is not drawn.
function HudPieces.jumpButton(guiRoot: Instance?): GuiObject?
	local found: Instance? = guiRoot
	for _, name in JUMP_PATH do
		found = found and found:FindFirstChild(name)
	end
	return if found and found:IsA("GuiObject") and found.Visible then found else nil
end

-- The corners of `hud` where the thumbs are on a touch screen, in real px: that of the jump button and, as
-- far from its own edge, that of the thumbstick. None without a jump button.
function HudPieces.thumbs(guiRoot: Instance?, hud: GuiObject): { Rect }
	local jump = HudPieces.jumpButton(guiRoot)
	if jump == nil then
		return {}
	end
	local from, to = hud.AbsolutePosition, hud.AbsolutePosition + hud.AbsoluteSize
	local top, left = jump.AbsolutePosition.Y - THUMB_GAP, jump.AbsolutePosition.X - THUMB_GAP
	if top >= to.Y or left >= to.X then
		return {}
	end
	return {
		Rect.new(left, top, to.X, to.Y),
		Rect.new(from.X, top, from.X + (to.X - left) * STICK, to.Y),
	}
end

-- Whether a box of `size` around `middle` touches any of `places`.
function HudPieces.covers(places: { Rect }, middle: Vector2, size: Vector2): boolean
	local from, to = middle - size / 2, middle + size / 2
	for _, place in places do
		if
			from.X < place.Max.X
			and place.Min.X < to.X
			and from.Y < place.Max.Y
			and place.Min.Y < to.Y
		then
			return true
		end
	end
	return false
end

-- Whether the HUD under `root` is gone for a moment, as during the film of a Legendary: what floats over
-- the world goes with it.
function HudPieces.isAway(root: Instance): boolean
	return root:IsA("GuiObject") and not root.Visible
end

return HudPieces
