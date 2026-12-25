--!strict
-- GiantEyeRules: what each cube of the eye of a giant shows as it opens (spec 007, G1). An eye is a patch of
-- the head of its mesh (Config/GiantEyes): one that shows nothing is the head, so its lid is the head too.
local GiantEyes = require(script.Parent.Parent.Config.GiantEyes)

export type Role = "White" | "Iris" | "Slit" | "Glint" | "Rim" | "Skin"
export type Cell = {
	-- Where it is from the middle of the eye, across and up.
	read across: number,
	read up: number,
	-- How far its face is behind the plane of the patch, and how deep it is to meet the ones behind it.
	read back: number,
	read deep: number,
	-- Whether the mesh has the shut eye painted there.
	read isMarked: boolean,
}

local DIGITS, MARKED = "0123456789abcdef", "ghijklmnopqrstuv"
local DOT = "."
-- The most a cube goes in to cover the side of the head beside it.
local MOST_DEEP = 7
-- In shares of the half height of the eye: the iris, how tall the slit is and how far down it shuts.
local IRIS, SLIT, SAG = 0.72, 0.9, 0.25
local RIM = 1.1
-- The spark, in cubes from the middle of the iris, and from how open it is seen.
local SPARK_FROM, SPARK_TO, SPARK_OPEN = 0.9, 2.1, 0.6

local GiantEyeRules = {}

-- How far back the head is at `column` of `row`, and whether the shut eye is painted there.
local function read(row: string?, column: number): (number?, boolean)
	local letter = if row then string.sub(row, column, column) else ""
	if letter == "" or letter == DOT then
		return nil, false
	end
	local marked = string.find(MARKED, letter, 1, true)
	local found = marked or string.find(DIGITS, letter, 1, true)
	return if found then found - 1 else nil, marked ~= nil
end

-- The cubes of `eye`, those where there is a face.
function GiantEyeRules.cells(eye: GiantEyes.Eye): { Cell }
	local cells: { Cell } = {}
	for index, row in eye.Rows do
		for column = 1, #row do
			local back, isMarked = read(row, column)
			if back == nil then
				continue
			end
			local deep = 0
			for _, beside in
				{
					{ index - 1, column },
					{ index + 1, column },
					{ index, column - 1 },
					{ index, column + 1 },
				}
			do
				-- Past the edge of the head it goes in a few cubes.
				local other = read(eye.Rows[beside[1]], beside[2]) or back + 3
				deep = math.max(deep, other - back)
			end
			table.insert(cells, {
				across = eye.Across + column - 1 - eye.Middle.X,
				up = eye.Up - index + 1 - eye.Middle.Y,
				back = back,
				deep = math.min(MOST_DEEP, deep + 1),
				isMarked = isMarked,
			})
		end
	end
	return cells
end

-- What is seen inside of an eye at `across` and `up` of the middle of its iris.
local function inside(across: number, up: number, tall: number, open: number): Role
	local round = tall * IRIS
	if across ^ 2 + up ^ 2 > round ^ 2 then
		return "White"
	elseif math.abs(across) <= 0.6 and math.abs(up) <= round * SLIT then
		return "Slit"
	end
	local isSpark = across <= -SPARK_FROM
		and across >= -SPARK_TO
		and up >= SPARK_FROM
		and up <= SPARK_TO
	return if isSpark and open > SPARK_OPEN then "Glint" else "Iris"
end

-- What `cell` shows of an eye of `half` its size that is `open` from 0 to 1 and looks `glance` cubes to a
-- side, or nil when it is the head.
function GiantEyeRules.roleOf(cell: Cell, half: Vector2, open: number, glance: number): Role?
	if open <= 0 then
		return nil
	end
	local tall = half.Y * open
	local up = cell.up + (half.Y - tall) * SAG
	if (cell.across / half.X) ^ 2 + (up / math.max(tall, 0.6)) ^ 2 <= 1 then
		return inside(cell.across - glance, up, half.Y, open)
	elseif (cell.across / (half.X + RIM)) ^ 2 + (up / (tall + RIM)) ^ 2 <= 1 then
		return "Rim"
	end
	-- The shut eye that the mesh has painted is covered with skin while it is open.
	return if cell.isMarked then "Skin" else nil
end

return GiantEyeRules
