--!strict
-- HudPieces: where the HUD draws something now, for what floats over the world under it.
local HudPieces = {}

-- Whether `piece` draws something of its own, a sentence without a panel too, and does not only place
-- others.
local function draws(piece: GuiObject): boolean
	return piece:IsA("GuiButton")
		or piece.BackgroundTransparency < 1
		or piece:IsA("ImageLabel")
		or (piece:IsA("TextLabel") and piece.Text ~= "")
end

local function collect(parent: Instance, found: { Rect }, but: Instance?)
	for _, piece in parent:GetChildren() do
		if not piece:IsA("GuiObject") or not piece.Visible or piece == but then
			continue
		end
		if draws(piece) then
			-- What is inside is inside its place too, but for a sticker that sticks out a little.
			local from = piece.AbsolutePosition
			table.insert(found, Rect.new(from, from + piece.AbsoluteSize))
		else
			collect(piece, found, but)
		end
	end
end

-- The places on the screen, in real px, of every button, pill, bar, picture and text that shows under `root`,
-- without those of the screen `but`.
function HudPieces.places(root: Instance, but: Instance?): { Rect }
	local found: { Rect } = {}
	collect(root, found, but)
	return found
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
