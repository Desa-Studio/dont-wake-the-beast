--!strict
-- Letters: the big blocky Z that float out of who sleeps in a bed, one after another, and get bigger as they
-- rise (Config/Bed.Letters).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bed = require(ReplicatedStorage.Shared.Config.Bed)

-- One stroke of a Z that is one stud high: its size, its middle and its turn, in degrees.
type Stroke = { read size: Vector3, read at: CFrame }
type Letter = { read parts: { Part } }

export type Letters = { read letters: { Letter }, read from: CFrame, seconds: number }

local LOOK = Bed.Letters
local THICK = 0.24
local STROKES: { Stroke } = {
	{ size = Vector3.new(0.86, THICK, THICK), at = CFrame.new(0, 0.38, 0) },
	-- Who looks from the pen sees +X on their left: the Z is written the other way round.
	{
		size = Vector3.new(0.92, THICK, THICK),
		at = CFrame.Angles(0, 0, math.rad(-48)),
	},
	{ size = Vector3.new(0.86, THICK, THICK), at = CFrame.new(0, -0.38, 0) },
}
table.freeze(STROKES)
-- How much of its way a letter takes to come out and to go.
local EDGE = 0.18
local SWAYS = 1.5

local Letters = {}

local function buildLetter(parent: Instance): Letter
	local parts = {}
	for _ = 1, #STROKES do
		local part = Instance.new("Part")
		part.Name = "Z"
		part.Material = Enum.Material.Neon
		part.Color = LOOK.Color
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Parent = parent
		table.insert(parts, part)
	end
	return { parts = parts }
end

-- Puts each letter where it is now.
local function show(letters: Letters)
	for index, letter in letters.letters do
		local done = (letters.seconds / LOOK.Seconds + index / LOOK.Count) % 1
		local out = math.min(1, done / EDGE, (1 - done) / EDGE)
		local size = math.max(0.05, LOOK.Size * (0.45 + 0.55 * done) * out)
		local sway = math.sin(done * SWAYS * 2 * math.pi)
		-- Towards the feet of the bed, clear of the moon.
		local at = letters.from
			* CFrame.new(-LOOK.Drift * done + 0.35 * sway, LOOK.Rise * done, 0)
			* CFrame.Angles(0, 0, math.rad(10 * sway))
		for stroke, part in letter.parts do
			local look = STROKES[stroke]
			part.Size = look.size * size
			part.CFrame = at * CFrame.new(look.at.Position * size) * look.at.Rotation
		end
	end
end

-- The letters that come out of `from`, in `parent`, which takes them along when it goes.
function Letters.new(from: CFrame, parent: Instance): Letters
	local list = {}
	for _ = 1, LOOK.Count do
		table.insert(list, buildLetter(parent))
	end
	local letters: Letters = { letters = list, from = from, seconds = 0 }
	show(letters)
	return letters
end

-- Moves them on by `seconds`.
function Letters.step(letters: Letters, seconds: number)
	letters.seconds += seconds
	show(letters)
end

return Letters
