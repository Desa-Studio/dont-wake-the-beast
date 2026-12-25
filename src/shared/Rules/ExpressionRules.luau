--!strict
-- ExpressionRules: where each block of a face goes over an eye, for the looks of Config/Expressions, and what is
-- between two of them. A place is along the skin to the snout, up along it and out of it.
local Config = require(script.Parent.Parent.Config.Expressions)

export type Part = "Globe" | "Pupil" | "Lid" | "Low" | "Brow"
-- A block: its middle, half its size and its turn in degrees, the end by the snout down.
export type Block = { read At: Vector3, read Half: Vector3, read Turn: number }

-- How far a globe stands out of the skin, of half its height.
local DEEP = 0.36

local ExpressionRules = {}

local function lerp(a: number, b: number, share: number): number
	return a + (b - a) * share
end

local function block(at: Vector3, half: Vector3, turn: number): Block
	return { At = at, Half = half, Turn = turn }
end

-- What is `share` of the way from the look `a` to `b`, from 0 to 1. A shut eye opens from under its lid.
function ExpressionRules.between(a: Config.Look, b: Config.Look, share: number): Config.Look
	if share >= 1 then
		return b
	end
	-- Shut, the lid is another block: what opens or shuts is always the open eye.
	local open = if a.Open then a else b
	local other = if b.Open then b else a
	local from, to = if a.Open then a.Lid else 1, if b.Open then b.Lid else 1
	return {
		Open = open.Open or other.Open,
		Lid = lerp(from, to, share),
		LidTurn = lerp(a.LidTurn, b.LidTurn, share),
		Low = lerp(a.Low, b.Low, share),
		PupilWide = lerp(open.PupilWide, other.PupilWide, share),
		PupilTall = lerp(open.PupilTall, other.PupilTall, share),
		BrowUp = lerp(a.BrowUp, b.BrowUp, share),
		BrowTurn = lerp(a.BrowTurn, b.BrowTurn, share),
		BrowBig = lerp(a.BrowBig, b.BrowBig, share),
	}
end

local function browOf(look: Config.Look, w: number, h: number, deep: number): Block
	local big = look.BrowBig
	return block(
		Vector3.new(w * 0.02, h * look.BrowUp, deep * 0.3),
		Vector3.new(w * 1.35 * big, h * 0.36 * big, deep * 1.15),
		look.BrowTurn
	)
end

-- The blocks of an eye shut: its lid whole and the line of the lashes in two halves.
local function shut(look: Config.Look, w: number, h: number, deep: number): { [Part]: Block }
	local up, half = h * Config.LashUp, Vector3.new(w * 0.58, h * 0.1, deep * 0.55)
	return {
		Globe = block(Vector3.zero, Vector3.new(w * 1.12, h * 0.95, deep), 0),
		Lid = block(Vector3.new(-w / 2, up, deep * 0.7), half, Config.LashTurn),
		Low = block(Vector3.new(w / 2, up, deep * 0.7), half, -Config.LashTurn),
		Brow = browOf(look, w, h, deep),
	}
end

-- The blocks of `look` over an eye of `half` its width and height. One that is not there does not show.
function ExpressionRules.blocks(look: Config.Look, half: Vector2): { [Part]: Block }
	local w, h = half.X, half.Y
	local deep = DEEP * h
	if not look.Open then
		return shut(look, w, h, deep)
	end
	local lid, low = look.Lid, look.Low
	local blocks: { [Part]: Block } = {
		Globe = block(Vector3.zero, Vector3.new(w, h, deep), 0),
		Pupil = block(
			Vector3.new(w * 0.08, -h * lid * 0.35, deep * 0.62),
			Vector3.new(w * look.PupilWide, h * look.PupilTall, deep * 0.55),
			0
		),
		Brow = browOf(look, w, h, deep),
	}
	if lid > 0 then
		blocks.Lid = block(
			Vector3.new(0, h * (1.04 - lid), deep * 0.3),
			Vector3.new(w * 1.04, h * (lid + 0.04), deep * 0.95),
			look.LidTurn
		)
	end
	if low > 0 then
		blocks.Low = block(
			Vector3.new(0, -h * (1.04 - low), deep * 0.25),
			Vector3.new(w * 0.98, h * (low + 0.04), deep * 0.9),
			-look.LidTurn * 0.3
		)
	end
	return blocks
end

-- The face of a beast: `wanted` when it goes with how it is, lying asleep or up, or else the plain one.
function ExpressionRules.of(lies: boolean, wanted: Config.Name?): Config.Name
	if lies then
		return if wanted == "Peek" then "Peek" else "Asleep"
	end
	return if wanted == "Furious" then "Furious" else "Awake"
end

return ExpressionRules
