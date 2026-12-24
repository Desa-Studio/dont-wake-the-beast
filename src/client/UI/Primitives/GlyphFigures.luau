--!strict
-- GlyphFigures: what Glyph draws for the names of Assets.Icons whose image nobody uploaded yet: each
-- figure is a list of shapes, light with a thick dark outline, like the uploaded icons.

export type Look = "light" | "patch" | "ink"

-- One shape: its center and its size as shares of the side of the icon, how round its corners are
-- (0.5 makes a circle or a pill) and how many degrees it turns. A light one has the dark outline; a
-- patch is light without it, to cover the seam between two; ink is dark. One with `text` is letters.
export type Shape = {
	read look: Look,
	read text: string?,
	read x: number,
	read y: number,
	read w: number,
	read h: number,
	read round: number,
	read turn: number,
}

-- A shape from its place, which is x, y, width and height.
local function shapeOf(look: Look, place: { number }, round: number?, turn: number?): Shape
	return table.freeze({
		look = look,
		text = nil :: string?,
		x = place[1],
		y = place[2],
		w = place[3],
		h = place[4],
		round = round or 0,
		turn = turn or 0,
	})
end

local function light(place: { number }, round: number?, turn: number?): Shape
	return shapeOf("light", place, round, turn)
end

local function patch(place: { number }, round: number?, turn: number?): Shape
	return shapeOf("patch", place, round, turn)
end

local function ink(place: { number }, round: number?, turn: number?): Shape
	return shapeOf("ink", place, round, turn)
end

-- Text as large as fits in `place`: light with the outline, or ink.
local function letters(look: Look, place: { number }, text: string): Shape
	return table.freeze({
		look = look,
		text = text,
		x = place[1],
		y = place[2],
		w = place[3],
		h = place[4],
		round = 0,
		turn = 0,
	})
end

-- A star of ink, `size` wide.
local function star(x: number, y: number, size: number): Shape
	return letters("ink", { x, y, size, size }, "★")
end

-- A coin `size` wide: its edge, its rim and the face inside the rim.
local function coin(x: number, y: number, size: number): (Shape, Shape, Shape)
	local rim, face = size * 0.78, size * 0.64
	return light({ x, y, size, size }, 0.5),
		ink({ x, y, rim, rim }, 0.5),
		patch({ x, y, face, face }, 0.5)
end

-- A light of four points, `size` wide.
local function twinkle(x: number, y: number, size: number): { Shape }
	local thin, middle = size * 0.2, size * 0.4
	return {
		light({ x, y, thin, size }, 0.5),
		light({ x, y, size, thin }, 0.5),
		light({ x, y, middle, middle }, 0.12, 45),
		patch({ x, y, thin * 0.9, middle * 1.4 }, 0.5),
		patch({ x, y, middle * 1.4, thin * 0.9 }, 0.5),
	}
end

-- The steps of the Speed ladder marked with dashes: more of them would not be told apart.
local DASHED_STEPS = 4

-- What a step of the Speed ladder multiplies by, over a dash per step climbed or, past the fourth, a
-- star for each one more.
local function ladder(step: number, text: string): { Shape }
	local shapes = { letters("light", { 0.5, 0.36, 1.1, 0.8 }, text) }
	local hasStars = step > DASHED_STEPS
	local marks = if hasStars then step - DASHED_STEPS else step
	for index = 1, marks do
		local place = index - (marks + 1) / 2
		table.insert(
			shapes,
			if hasStars
				then letters("light", { 0.5 + place * 0.25, 0.81, 0.34, 0.34 }, "★")
				else light({ 0.5 + place * 0.2, 0.81, 0.1, 0.26 }, 0.4, 24)
		)
	end
	return shapes
end

-- A snowflake: three bars that cross and, on each of the six arms, two branches that open outwards.
local function snowflake(): { Shape }
	local shapes = {}
	for arm = 0, 300, 60 do
		for _, open in { -48, 48 } do
			local along, out = math.rad(arm), math.rad(arm + open)
			local x = 0.5 + 0.27 * math.sin(along) + 0.07 * math.sin(out)
			local y = 0.5 - 0.27 * math.cos(along) - 0.07 * math.cos(out)
			table.insert(shapes, light({ x, y, 0.06, 0.16 }, 0.5, arm + open))
		end
	end
	for bar = 0, 120, 60 do
		table.insert(shapes, light({ 0.5, 0.5, 0.08, 0.96 }, 0.5, bar))
	end
	-- Covers the outlines where the bars cross.
	for bar = 0, 120, 60 do
		table.insert(shapes, patch({ 0.5, 0.5, 0.08, 0.92 }, 0.5, bar))
	end
	return shapes
end

-- `shapes` with `more` over them.
local function over(shapes: { Shape }, ...: Shape): { Shape }
	for _, shape in { ... } do
		table.insert(shapes, shape)
	end
	return shapes
end

-- Each figure, from the back to the front, by the name of its icon.
local FIGURES: { [string]: { Shape } } = {
	-- A wagon with its pole, its slats and two wheels.
	Cart = {
		light({ 0.13, 0.34, 0.3, 0.08 }, 0.5, 40),
		light({ 0.55, 0.46, 0.7, 0.36 }, 0.15),
		ink({ 0.38, 0.45, 0.045, 0.2 }, 0.5),
		ink({ 0.55, 0.45, 0.045, 0.2 }, 0.5),
		ink({ 0.72, 0.45, 0.045, 0.2 }, 0.5),
		light({ 0.36, 0.74, 0.28, 0.28 }, 0.5),
		light({ 0.75, 0.74, 0.28, 0.28 }, 0.5),
		ink({ 0.36, 0.74, 0.09, 0.09 }, 0.5),
		ink({ 0.75, 0.74, 0.09, 0.09 }, 0.5),
	},
	-- A flower with a leaf.
	Meadow = {
		light({ 0.5, 0.77, 0.08, 0.36 }, 0.5),
		light({ 0.65, 0.78, 0.26, 0.13 }, 0.5, -28),
		light({ 0.5, 0.18, 0.27, 0.27 }, 0.5),
		light({ 0.7, 0.32, 0.27, 0.27 }, 0.5),
		light({ 0.62, 0.54, 0.27, 0.27 }, 0.5),
		light({ 0.38, 0.54, 0.27, 0.27 }, 0.5),
		light({ 0.3, 0.32, 0.27, 0.27 }, 0.5),
		ink({ 0.5, 0.38, 0.22, 0.22 }, 0.5),
	},
	-- Two cattails over a pool.
	Swamp = {
		light({ 0.36, 0.55, 0.07, 0.62 }, 0.5),
		light({ 0.64, 0.62, 0.07, 0.5 }, 0.5),
		light({ 0.36, 0.27, 0.19, 0.38 }, 0.5),
		light({ 0.64, 0.41, 0.19, 0.34 }, 0.5),
		light({ 0.5, 0.85, 0.86, 0.2 }, 0.5),
		ink({ 0.38, 0.85, 0.2, 0.045 }, 0.5),
		ink({ 0.68, 0.85, 0.12, 0.045 }, 0.5),
	},
	-- Two mesas on the ground.
	Canyon = {
		light({ 0.74, 0.7, 0.28, 0.32 }),
		light({ 0.74, 0.51, 0.38, 0.13 }, 0.25),
		light({ 0.35, 0.58, 0.4, 0.56 }),
		light({ 0.35, 0.25, 0.52, 0.16 }, 0.25),
		ink({ 0.35, 0.47, 0.24, 0.045 }, 0.5),
		ink({ 0.35, 0.62, 0.24, 0.045 }, 0.5),
		light({ 0.5, 0.87, 0.92, 0.13 }, 0.5),
	},
	Frost = snowflake(),
	-- A volcano that drips lava, with a plume of smoke.
	Volcano = {
		light({ 0.5, 0.33, 0.12, 0.24 }, 0.3),
		light({ 0.68, 0.13, 0.24, 0.2 }, 0.5),
		light({ 0.48, 0.19, 0.28, 0.24 }, 0.5),
		light({ 0.34, 0.66, 0.2, 0.46 }, 0.1, 27),
		light({ 0.66, 0.66, 0.2, 0.46 }, 0.1, -27),
		patch({ 0.5, 0.67, 0.34, 0.4 }),
		patch({ 0.37, 0.69, 0.2, 0.36 }, 0.1, 27),
		patch({ 0.63, 0.69, 0.2, 0.36 }, 0.1, -27),
		ink({ 0.43, 0.57, 0.07, 0.24 }, 0.5),
		ink({ 0.57, 0.59, 0.07, 0.32 }, 0.5),
		light({ 0.5, 0.45, 0.36, 0.1 }, 0.5),
		light({ 0.5, 0.87, 0.92, 0.13 }, 0.5),
	},
	-- A medal: a star of eight points, made of two squares, around a gem.
	Legendary = {
		light({ 0.5, 0.5, 0.58, 0.58 }, 0.08),
		light({ 0.5, 0.5, 0.58, 0.58 }, 0.08, 45),
		ink({ 0.5, 0.5, 0.36, 0.36 }, 0.5),
		light({ 0.5, 0.5, 0.2, 0.2 }, 0.5),
	},
	-- A shopping bag with a star.
	Shop = over({
		light({ 0.5, 0.26, 0.46, 0.42 }, 0.5),
		ink({ 0.5, 0.27, 0.24, 0.22 }, 0.5),
		light({ 0.5, 0.62, 0.8, 0.62 }, 0.1),
	}, star(0.5, 0.62, 0.5)),
	-- An open book with a star and lines of text.
	Index = over({
		light({ 0.28, 0.5, 0.46, 0.7 }, 0.1, 5),
		light({ 0.72, 0.5, 0.46, 0.7 }, 0.1, -5),
		ink({ 0.5, 0.52, 0.045, 0.7 }, 0.5),
		ink({ 0.73, 0.35, 0.26, 0.055 }, 0.5, -5),
		ink({ 0.73, 0.5, 0.26, 0.055 }, 0.5, -5),
		ink({ 0.73, 0.65, 0.26, 0.055 }, 0.5, -5),
	}, star(0.27, 0.5, 0.46)),
	-- A gear of eight teeth.
	Settings = {
		light({ 0.5, 0.5, 0.2, 0.94 }, 0.2),
		light({ 0.5, 0.5, 0.2, 0.94 }, 0.2, 45),
		light({ 0.5, 0.5, 0.2, 0.94 }, 0.2, 90),
		light({ 0.5, 0.5, 0.2, 0.94 }, 0.2, 135),
		light({ 0.5, 0.5, 0.66, 0.66 }, 0.5),
		ink({ 0.5, 0.5, 0.28, 0.28 }, 0.5),
	},
	-- A speaker and two waves.
	Sound = {
		light({ 0.38, 0.33, 0.36, 0.15 }, 0.2, -36),
		light({ 0.38, 0.67, 0.36, 0.15 }, 0.2, 36),
		light({ 0.5, 0.5, 0.14, 0.72 }, 0.3),
		light({ 0.2, 0.5, 0.28, 0.34 }, 0.2),
		patch({ 0.36, 0.5, 0.26, 0.27 }),
		light({ 0.72, 0.5, 0.1, 0.36 }, 0.5),
		light({ 0.9, 0.5, 0.1, 0.62 }, 0.5),
	},
	-- Two notes under one beam.
	Music = {
		light({ 0.37, 0.48, 0.1, 0.62 }, 0.2),
		light({ 0.8, 0.4, 0.1, 0.62 }, 0.2),
		light({ 0.585, 0.17, 0.53, 0.19 }, 0.2, -11),
		light({ 0.25, 0.77, 0.34, 0.26 }, 0.5, -14),
		light({ 0.68, 0.69, 0.34, 0.26 }, 0.5, -14),
	},
	-- A big twinkle and two small ones.
	Sparkles = over(
		over(twinkle(0.4, 0.56, 0.84), table.unpack(twinkle(0.83, 0.2, 0.36))),
		table.unpack(twinkle(0.86, 0.83, 0.28))
	),
	-- Four tiles, the last one round.
	More = {
		light({ 0.28, 0.28, 0.38, 0.38 }, 0.2),
		light({ 0.72, 0.28, 0.38, 0.38 }, 0.2),
		light({ 0.28, 0.72, 0.38, 0.38 }, 0.2),
		light({ 0.72, 0.72, 0.38, 0.38 }, 0.5),
	},
	SpeedX2 = ladder(1, "x2"),
	SpeedX4 = ladder(2, "x4"),
	SpeedX8 = ladder(3, "x8"),
	SpeedX16 = ladder(4, "x16"),
	SpeedX32 = ladder(5, "x32"),
	SpeedX64 = ladder(6, "x64"),
	SpeedX128 = ladder(7, "x128"),
	SpeedX256 = ladder(8, "x256"),
	-- A coin behind another one that says 2x.
	DoubleCoins = over(
		over({ coin(0.67, 0.33, 0.56) }, coin(0.4, 0.6, 0.7)),
		letters("ink", { 0.4, 0.6, 0.46, 0.36 }, "2x")
	),
	-- A magnet that pulls a coin.
	AutoCollect = over(
		over({
			light({ 0.24, 0.38, 0.22, 0.42 }, 0.05),
			light({ 0.76, 0.38, 0.22, 0.42 }, 0.05),
			light({ 0.5, 0.2, 0.74, 0.27 }, 0.45),
			patch({ 0.24, 0.32, 0.18, 0.1 }),
			patch({ 0.76, 0.32, 0.18, 0.1 }),
			ink({ 0.24, 0.45, 0.22, 0.045 }),
			ink({ 0.76, 0.45, 0.22, 0.045 }),
		}, coin(0.5, 0.74, 0.44)),
		star(0.5, 0.74, 0.4)
	),
	-- A crown with a ball on each point and a gem.
	Vip = {
		light({ 0.2, 0.48, 0.2, 0.44 }, 0.2, -20),
		light({ 0.8, 0.48, 0.2, 0.44 }, 0.2, 20),
		light({ 0.5, 0.42, 0.22, 0.54 }, 0.2),
		light({ 0.5, 0.7, 0.76, 0.36 }, 0.1),
		ink({ 0.5, 0.79, 0.76, 0.045 }),
		light({ 0.5, 0.14, 0.17, 0.17 }, 0.5),
		light({ 0.12, 0.26, 0.17, 0.17 }, 0.5),
		light({ 0.88, 0.26, 0.17, 0.17 }, 0.5),
		ink({ 0.5, 0.65, 0.11, 0.11 }, 0.1, 45),
	},
	-- A tied sack with a star.
	CoinsSmall = over({
		light({ 0.5, 0.17, 0.42, 0.2 }, 0.3),
		light({ 0.5, 0.64, 0.82, 0.62 }, 0.45),
		light({ 0.5, 0.3, 0.36, 0.1 }, 0.5),
	}, star(0.5, 0.64, 0.46)),
	-- An open chest full of coins.
	CoinsMedium = over(
		over({ light({ 0.5, 0.24, 0.78, 0.32 }, 0.4) }, coin(0.32, 0.4, 0.3)),
		light({ 0.68, 0.4, 0.3, 0.3 }, 0.5),
		ink({ 0.68, 0.4, 0.23, 0.23 }, 0.5),
		patch({ 0.68, 0.4, 0.19, 0.19 }, 0.5),
		light({ 0.5, 0.7, 0.88, 0.42 }, 0.12),
		ink({ 0.22, 0.7, 0.045, 0.42 }),
		ink({ 0.78, 0.7, 0.045, 0.42 }),
		light({ 0.5, 0.55, 0.2, 0.24 }, 0.25)
	),
	-- The door of a safe with its wheel.
	CoinsLarge = {
		light({ 0.26, 0.88, 0.18, 0.14 }, 0.2),
		light({ 0.74, 0.88, 0.18, 0.14 }, 0.2),
		light({ 0.5, 0.47, 0.86, 0.78 }, 0.12),
		ink({ 0.5, 0.47, 0.68, 0.6 }, 0.08),
		patch({ 0.5, 0.47, 0.6, 0.52 }, 0.06),
		ink({ 0.5, 0.47, 0.44, 0.07 }, 0.5, 30),
		ink({ 0.5, 0.47, 0.44, 0.07 }, 0.5, 90),
		ink({ 0.5, 0.47, 0.44, 0.07 }, 0.5, 150),
		ink({ 0.5, 0.47, 0.28, 0.28 }, 0.5),
		patch({ 0.5, 0.47, 0.15, 0.15 }, 0.5),
	},
	-- A note of the lullaby and a plus.
	CalmRefill = {
		light({ 0.6, 0.23, 0.38, 0.17 }, 0.3, 24),
		light({ 0.42, 0.42, 0.11, 0.66 }, 0.2),
		light({ 0.29, 0.74, 0.38, 0.29 }, 0.5, -14),
		light({ 0.73, 0.71, 0.42, 0.42 }, 0.5),
		ink({ 0.73, 0.71, 0.24, 0.075 }, 0.5),
		ink({ 0.73, 0.71, 0.075, 0.24 }, 0.5),
	},
	-- A hammer.
	InstantRepair = {
		light({ 0.4, 0.62, 0.17, 0.8 }, 0.4, 45),
		light({ 0.63, 0.35, 0.62, 0.32 }, 0.2, 45),
		ink({ 0.76, 0.48, 0.045, 0.32 }, 0, 45),
	},
	-- A box with its lid, a ribbon and a bow.
	Gift = {
		light({ 0.36, 0.17, 0.3, 0.2 }, 0.5, 28),
		light({ 0.64, 0.17, 0.3, 0.2 }, 0.5, -28),
		light({ 0.5, 0.67, 0.74, 0.54 }, 0.08),
		light({ 0.5, 0.36, 0.88, 0.22 }, 0.15),
		ink({ 0.5, 0.67, 0.14, 0.52 }),
		ink({ 0.5, 0.36, 0.14, 0.2 }),
		light({ 0.5, 0.21, 0.15, 0.15 }, 0.5),
	},
	-- A heart and a plus.
	SecondChance = {
		light({ 0.29, 0.36, 0.44, 0.44 }, 0.5),
		light({ 0.63, 0.36, 0.44, 0.44 }, 0.5),
		light({ 0.46, 0.5, 0.46, 0.46 }, 0.06, 45),
		patch({ 0.29, 0.36, 0.42, 0.42 }, 0.5),
		patch({ 0.63, 0.36, 0.42, 0.42 }, 0.5),
		light({ 0.76, 0.74, 0.38, 0.38 }, 0.5),
		ink({ 0.76, 0.74, 0.22, 0.07 }, 0.5),
		ink({ 0.76, 0.74, 0.07, 0.22 }, 0.5),
	},
}
table.freeze(FIGURES)

return FIGURES
