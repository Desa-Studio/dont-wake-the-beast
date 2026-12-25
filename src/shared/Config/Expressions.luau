--!strict
-- Expressions: the four faces of a creature, drawn with plain blocks over its own mesh (spec 008, T11): a
-- globe, a pupil, two lids and a brow by eye. Lengths are shares of half the eye, its width or its height;
-- turns are degrees, and more than 0 brings the end by the snout down.

export type Name = "Asleep" | "Peek" | "Awake" | "Furious"

-- A face. `Lid` is how much of the eye the upper lid covers, from 0 to 1, `LidTurn` its turn, and `Low` how
-- much the lower one does.
export type Look = {
	read Open: boolean,
	read Lid: number,
	read LidTurn: number,
	read Low: number,
	read PupilWide: number,
	read PupilTall: number,
	-- How high the middle of the brow is, its turn and how many times as big as a calm one it is.
	read BrowUp: number,
	read BrowTurn: number,
	read BrowBig: number,
}

export type ExpressionsConfig = {
	read Looks: { [Name]: Look },
	-- The line two shut lids meet in, as a shallow V: how low it is and how its halves turn.
	read LashUp: number,
	read LashTurn: number,
	read Ink: Color3,
	-- How bright an open eye glows, of its colour: at 1 the glow eats its pupil and its brow.
	read GlowLevel: number,
	-- How long one face takes to become another.
	read BlendSeconds: number,
	-- Only the nearest creatures have a face, up to so many and so far from the camera.
	read Studs: number,
	read MaxShown: number,
	read LowMaxShown: number,
	-- How many places and how many studs past those limits one that has a face keeps it.
	read MarginShown: number,
	read MarginStuds: number,
}

local LOOKS: { [Name]: Look } = {
	Asleep = table.freeze({
		Open = false,
		Lid = 1,
		LidTurn = 0,
		Low = 0,
		PupilWide = 0,
		PupilTall = 0,
		BrowUp = 1.5,
		BrowTurn = -10,
		BrowBig = 0.85,
	}),
	Peek = table.freeze({
		Open = true,
		Lid = 0.4,
		LidTurn = 0,
		Low = 0.1,
		PupilWide = 0.42,
		PupilTall = 0.62,
		BrowUp = 1.45,
		BrowTurn = -12,
		BrowBig = 1,
	}),
	Awake = table.freeze({
		Open = true,
		Lid = 0,
		LidTurn = 0,
		Low = 0,
		PupilWide = 0.5,
		PupilTall = 0.72,
		BrowUp = 1.5,
		BrowTurn = -8,
		BrowBig = 1,
	}),
	Furious = table.freeze({
		Open = true,
		Lid = 0.34,
		LidTurn = 24,
		Low = 0.16,
		PupilWide = 0.15,
		PupilTall = 0.8,
		BrowUp = 0.98,
		BrowTurn = 25,
		BrowBig = 1.15,
	}),
}
table.freeze(LOOKS)

local Expressions: ExpressionsConfig = table.freeze({
	Looks = LOOKS,
	LashUp = -0.34,
	LashTurn = 16,
	Ink = Color3.fromRGB(14, 11, 13),
	GlowLevel = 0.6,
	BlendSeconds = 0.15,
	Studs = 60,
	MaxShown = 12,
	LowMaxShown = 6,
	MarginShown = 2,
	MarginStuds = 5,
})

return Expressions
