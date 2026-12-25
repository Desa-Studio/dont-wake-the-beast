--!strict
-- SleepingBeast: a beast that sleeps, drawn with plain frames for LoadingCover (T6 of spec 008): it is there from the
-- first frame, before any mesh or image comes. It breathes, and its "z" go up one after another.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

local LOOK = Theme.Sleeper
local CENTER = Vector2.new(0.5, 0.5)

type Piece = Theme.SleeperPiece

export type Handle = {
	read instance: Frame,
	-- Shows it `seconds` after it fell asleep.
	read step: (seconds: number) -> (),
}

local SleepingBeast = {}

local function buildPiece(parent: Frame, piece: Piece, order: number)
	local frame = Layers.frame(piece.Name, nil)
	frame.AnchorPoint = CENTER
	frame.Position = UDim2.fromScale(piece.At.X, piece.At.Y)
	frame.Size = UDim2.fromScale(piece.Size.X, piece.Size.Y)
	frame.Rotation = piece.Turn or 0
	frame.BackgroundTransparency = 0
	frame.BackgroundColor3 = LOOK.Colors[piece.Color]
	frame.ZIndex = order
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(piece.Round or 1, 0)
	corner.Parent = frame
	if piece.IsOutlined then
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = LOOK.Outline
		stroke.Color = LOOK.Colors.Ink
		stroke.Parent = frame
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
		-- Reason: a CanvasGroup holds frames as a Frame does.
		buildPiece(letter :: any, piece, index)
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

-- Builds the beast in `parent`, a square that places it; `trove` owns it.
function SleepingBeast.new(parent: Frame, trove: Packages.Trove): Handle
	local body: Frame = trove:Add(Layers.frame("Beast", nil))
	-- From the ground, which is where it breathes from.
	body.AnchorPoint = Vector2.new(0.5, 1)
	body.Position = UDim2.fromScale(0.5, 1)
	body.Size = UDim2.fromScale(1, 1)
	body.ZIndex = Layers.Z.Icon
	local breath = Instance.new("UIScale")
	breath.Parent = body
	for index, piece in LOOK.Pieces do
		buildPiece(body, piece, index)
	end
	body.Parent = parent
	local letters: { CanvasGroup } = {}
	for _ = 1, LOOK.Snores do
		local letter: CanvasGroup = trove:Add(buildLetter(parent))
		letter.ZIndex = Layers.Z.Sticker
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
	return table.freeze({ instance = body, step = step })
end

return SleepingBeast
