--!strict
-- SleepingBeast: a beast that sleeps, drawn with plain frames for FirstCover (T6 of spec 008): it is there from the
-- first frame, before any mesh or image comes. It breathes, and its "z" go up one after another.
local CoverLook = require(script.Parent.CoverLook)
local Shapes = require(script.Parent.Shapes)

local LOOK = CoverLook.Sleeper
local CENTER = Vector2.new(0.5, 0.5)
-- Its "z" go over it.
local BODY_Z, LETTER_Z = 2, 3

type Piece = CoverLook.SleeperPiece

local SleepingBeast = {}

local function buildPiece(parent: GuiObject, piece: Piece, order: number)
	local frame =
		Shapes.oval(piece.Name, piece.At, piece.Size, LOOK.Colors[piece.Color], piece.Round)
	frame.Rotation = piece.Turn or 0
	frame.ZIndex = order
	if piece.IsOutlined then
		Shapes.outline(frame, LOOK.Colors.Ink, LOOK.Outline)
	end
	frame.Parent = parent
end

-- A "z" of three bars, that no language has to translate.
local function buildLetter(parent: Frame): CanvasGroup
	local letter = Instance.new("CanvasGroup")
	letter.Name = "Snore"
	letter.BackgroundTransparency = 1
	letter.AnchorPoint = CENTER
	for index, piece in LOOK.Letter do
		buildPiece(letter, piece, index)
	end
	letter.Parent = parent
	return letter
end

-- Has `letter` be `share` of its way up.
local function float(letter: CanvasGroup, share: number)
	local at = LOOK.SnoreFrom:Lerp(LOOK.SnoreTo, share)
	local sway = math.sin(share * 2 * math.pi)
	letter.Position = UDim2.fromScale(at.X + sway * LOOK.Sway, at.Y)
	local size = LOOK.Snore * (LOOK.SnoreLeast + (1 - LOOK.SnoreLeast) * share)
	letter.Size = UDim2.fromScale(size, size)
	letter.Rotation = sway * LOOK.SnoreTurn
	-- It comes in at the nose and is gone at the end.
	letter.GroupTransparency = 1 - math.min(1, share / LOOK.SnoreIn, (1 - share) / LOOK.SnoreOut)
end

-- Builds the beast in `parent`, a square that places it, and returns what shows it so many seconds after it fell
-- asleep.
function SleepingBeast.new(parent: Frame): (seconds: number) -> ()
	local body = Shapes.frame("Beast", parent)
	-- From the ground, which is where it breathes from.
	body.AnchorPoint = Vector2.new(0.5, 1)
	body.Position = UDim2.fromScale(0.5, 1)
	body.Size = UDim2.fromScale(1, 1)
	body.ZIndex = BODY_Z
	local breath = Instance.new("UIScale")
	breath.Name = "Breath"
	breath.Parent = body
	for index, piece in LOOK.Pieces do
		buildPiece(body, piece, index)
	end
	local letters: { CanvasGroup } = {}
	for _ = 1, LOOK.Snores do
		local letter = buildLetter(parent)
		letter.ZIndex = LETTER_Z
		table.insert(letters, letter)
	end
	local function step(seconds: number)
		breath.Scale = 1 + LOOK.Breath * math.sin(2 * math.pi * seconds / LOOK.BreathSeconds)
		for index, letter in letters do
			-- Spread along the way from the first frame, so it never starts without one.
			float(letter, (seconds / LOOK.SnoreSeconds + index / LOOK.Snores) % 1)
		end
	end
	step(0)
	return step
end

return SleepingBeast
