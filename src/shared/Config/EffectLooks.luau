--!strict
-- EffectLooks: how each thing worth celebrating looks: the particles and the figure of its burst,
-- how long it lasts and whether it shows in `Low` (decision D98), the flash of a rebirth and how
-- hard the camera shakes. Starting values, seen in Studio and not on a phone yet.

local ParticleSheets = require(script.Parent.ParticleSheets)

-- One emitter of a burst: a picture of our own, and the texture that ships inside Roblox that is seen
-- without it.
export type Particles = {
	read Sheet: ParticleSheets.Sheet?,
	read Texture: string,
	-- How many come out at once, and then how many per second for `EmitSeconds`. A phone makes 100
	-- per second at most from one emitter.
	read Burst: number,
	read Rate: number,
	read Color: ColorSequence,
	-- Whether it takes the colour the burst is played with.
	read Tinted: boolean?,
	read Lifetime: NumberRange,
	read Size: NumberSequence,
	read Transparency: NumberSequence?,
	read Speed: NumberRange,
	-- Degrees either way off straight up; 180 throws them all around.
	read Spread: number,
	read Acceleration: Vector3?,
	read Drag: number?,
	read Spin: NumberRange?,
	-- How much it shines on its own, from 0 to 1, and how much the light of the world colours it.
	read LightEmission: number,
	read LightInfluence: number,
}

-- What a burst moves besides its particles: Controllers/Effects/Figures has one of each.
export type FigureName = "Coins" | "Ring" | "Column" | "Bubble" | "Wave"

export type BurstLook = {
	read Seconds: number,
	read EmitSeconds: number,
	-- The least time between two of them.
	read GapSeconds: number,
	-- The box the particles come out of.
	read Area: Vector3,
	read Particles: { Particles },
	read Figure: FigureName?,
	-- Of a Wave: how far it runs over the ground and its color.
	read WaveStuds: number?,
	read WaveColor: Color3?,
	-- Whether its figure shows in `Low`, where no particle does.
	read ShowsInLow: boolean,
}

export type FlashLook = {
	read Color: Color3,
	-- How opaque it gets: never near a full white screen, some players are sensitive to light.
	read Opacity: number,
	read RiseSeconds: number,
	read FallSeconds: number,
	-- The least time from the start of one to that of the next.
	read GapSeconds: number,
}

-- How many times longer and wider than a bump of the way (Config/BeastLook) a shake is.
export type Shake = { read Seconds: number, read Studs: number }

export type EffectLooksConfig = {
	-- How many of each burst play at once.
	read Reserve: number,
	read Bursts: { [string]: BurstLook },
	-- A delivery from this rarity up takes its colour, and has so many times more papers.
	read RichRarity: string,
	read RichFactor: number,
	-- How high over the ground of the pen the papers start.
	read ConfettiHeight: number,
	-- How many times they fall for the very first beast of a player, and how long after each other.
	read FirstWaves: number,
	read FirstWaveSeconds: number,
	-- The fewest and the most coins that fly, and how many more for ten times the amount.
	read CoinsMin: number,
	read CoinsMax: number,
	read CoinsPerDigit: number,
	-- How long the place of a beast that lay near is remembered once it lies there no more: the
	-- news of its capture may come a little after it is gone.
	read PlaceSeconds: number,
	-- Where the arms hold a beast, from the root of the carrier, and how wide the bubble that wraps
	-- it is there and on a cart.
	read HeldOffset: Vector3,
	read BubbleArms: number,
	read BubbleCart: number,
	read Flash: FlashLook,
	read RamShake: Shake,
	read LostShake: Shake,
}

local SQUARE = "rbxasset://textures/particles/SquareParticle.png"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local RGB = Color3.fromRGB
local WHITE = Color3.fromRGB(255, 255, 255)
local STAR = Color3.fromRGB(255, 214, 64)
local GREEN = Color3.fromRGB(120, 255, 90)
local GOLD = Color3.fromRGB(255, 208, 84)

local function sequence(...: number): NumberSequence
	local points, values = {}, { ... }
	for index, value in values do
		table.insert(points, NumberSequenceKeypoint.new((index - 1) / (#values - 1), value))
	end
	return NumberSequence.new(points)
end

-- One colour of the papers. They flutter down over the pen.
local function paper(color: Color3, tinted: boolean): Particles
	return table.freeze({
		Texture = SQUARE,
		Burst = 5,
		Rate = 12,
		Color = ColorSequence.new(color),
		Tinted = tinted,
		Lifetime = NumberRange.new(0.6, 0.85),
		Size = sequence(0.9, 0.9, 0),
		Speed = NumberRange.new(8, 24),
		Spread = 50,
		Acceleration = Vector3.new(0, -26, 0),
		Drag = 1.5,
		Spin = NumberRange.new(-420, 420),
		LightEmission = 0,
		LightInfluence = 0.2,
	})
end

-- Yellow stars that jump out.
local function stars(count: number, speed: number, seconds: number, size: number): Particles
	return table.freeze({
		Texture = SPARKLE,
		Burst = count,
		Rate = 0,
		Color = ColorSequence.new(STAR),
		Lifetime = NumberRange.new(seconds),
		Size = sequence(0, size, size, 0),
		Speed = NumberRange.new(speed),
		Spread = 180,
		Drag = 3,
		Spin = NumberRange.new(-200, 200),
		LightEmission = 0.6,
		LightInfluence = 0,
	})
end

-- Sparks that rise along the character.
local function sparks(color: Color3, rate: number, speed: number): Particles
	return table.freeze({
		Texture = SPARKLE,
		Burst = 0,
		Rate = rate,
		Color = ColorSequence.new(color),
		Lifetime = NumberRange.new(0.4),
		Size = sequence(0.6, 0),
		Speed = NumberRange.new(speed),
		Spread = 8,
		LightEmission = 0.8,
		LightInfluence = 0,
	})
end

local CLOUD: Particles = table.freeze({
	Texture = SMOKE,
	Burst = 9,
	Rate = 0,
	Color = ColorSequence.new(WHITE),
	Lifetime = NumberRange.new(0.35, 0.5),
	Size = sequence(1.4, 3.2, 3.6),
	Transparency = sequence(0.1, 0.35, 1),
	Speed = NumberRange.new(4, 8),
	Spread = 180,
	Drag = 5,
	Spin = NumberRange.new(-60, 60),
	LightEmission = 0.2,
	LightInfluence = 0.3,
})

-- What jumps out of a mutated beast: its glints in `color`, `size` studs at most.
local function glints(
	color: Color3,
	count: number,
	speed: number,
	size: number,
	sheet: ParticleSheets.Sheet?
): Particles
	return table.freeze({
		Sheet = sheet,
		Texture = SPARKLE,
		Burst = count,
		Rate = 0,
		Color = ColorSequence.new(WHITE, color),
		Lifetime = NumberRange.new(0.5, 0.95),
		Size = sequence(0, size, size * 0.7, 0),
		Speed = NumberRange.new(speed * 0.5, speed),
		Spread = 180,
		Acceleration = Vector3.new(0, -12, 0),
		Drag = 2.5,
		Spin = NumberRange.new(-220, 220),
		LightEmission = 1,
		LightInfluence = 0,
	})
end

-- The dark smoke round what is violet.
local INK: Particles = table.freeze({
	Sheet = ParticleSheets.Smoke,
	Texture = SMOKE,
	Burst = 12,
	Rate = 0,
	Color = ColorSequence.new(Color3.fromRGB(62, 14, 120), Color3.fromRGB(20, 4, 48)),
	Lifetime = NumberRange.new(0.5, 0.9),
	Size = sequence(2.5, 7, 8),
	Transparency = sequence(0, 0.1, 1),
	Speed = NumberRange.new(8, 16),
	Spread = 180,
	Drag = 4,
	Spin = NumberRange.new(-80, 80),
	LightEmission = 0,
	LightInfluence = 0,
})

-- The burst of a mutation: the rarer, the bigger and the longer.
local function mutation(
	color: Color3,
	seconds: number,
	studs: number,
	particles: { Particles }
): BurstLook
	return table.freeze({
		Seconds = seconds,
		EmitSeconds = 0.1,
		GapSeconds = 0,
		Area = Vector3.new(4, 2, 4),
		Particles = table.freeze(particles),
		Figure = "Wave" :: FigureName,
		WaveStuds = studs,
		WaveColor = color,
		ShowsInLow = true,
	})
end

-- What a beast throws up as it comes out of the ground: a puff of its earth and two colours of what grows on
-- it, or flies over it.
local function sprout(earth: Color3, one: Color3, other: Color3): BurstLook
	local function bits(color: Color3): Particles
		local look = table.clone(paper(color, false)) :: any
		look.Rate, look.Size = 0, sequence(0.7, 0.7, 0)
		return table.freeze(look)
	end
	local puff = table.clone(CLOUD) :: any
	puff.Color, puff.LightEmission, puff.LightInfluence = ColorSequence.new(earth), 0, 1
	puff.Speed = NumberRange.new(8, 13)
	return table.freeze({
		Seconds = 1,
		EmitSeconds = 0.1,
		GapSeconds = 0,
		Area = Vector3.new(3, 0.4, 3),
		Particles = table.freeze({ table.freeze(puff), bits(one), bits(other) }),
		ShowsInLow = false,
	})
end

local ICE = Color3.fromRGB(110, 220, 255)
local VIOLET = Color3.fromRGB(168, 84, 255)

local NONE: { Particles } = {}
table.freeze(NONE)

local BURSTS: { [string]: BurstLook } = {
	Poof = table.freeze({
		Seconds = 0.5,
		EmitSeconds = 0.1,
		GapSeconds = 0,
		Area = Vector3.new(2.5, 1, 2.5),
		Particles = table.freeze({ CLOUD, stars(3, 16, 0.5, 2.2) }),
		ShowsInLow = false,
	}),
	Confetti = table.freeze({
		Seconds = 1.2,
		EmitSeconds = 0.35,
		GapSeconds = 0,
		Area = Vector3.new(20, 3, 12),
		Particles = table.freeze({
			paper(Color3.fromRGB(255, 92, 138), true),
			paper(Color3.fromRGB(64, 178, 255), true),
			paper(Color3.fromRGB(116, 224, 72), true),
			paper(Color3.fromRGB(255, 208, 48), false),
		}),
		ShowsInLow = false,
	}),
	CoinFly = table.freeze({
		Seconds = 0.6,
		EmitSeconds = 0,
		-- The server tells of the coins twice a second while the player stands on the plate.
		GapSeconds = 3,
		Area = Vector3.one,
		-- The plate throws sparks of its own (PenView/PlateFlash).
		Particles = NONE,
		Figure = "Coins" :: FigureName,
		ShowsInLow = false,
	}),
	Glow = table.freeze({
		Seconds = 0.8,
		EmitSeconds = 0.4,
		-- Several marks of Speed may be passed at once.
		GapSeconds = 0.3,
		Area = Vector3.new(3.5, 1, 3.5),
		Particles = table.freeze({ sparks(GREEN, 30, 9) }),
		Figure = "Ring" :: FigureName,
		ShowsInLow = true,
	}),
	Rebirth = table.freeze({
		Seconds = 1.5,
		EmitSeconds = 1,
		GapSeconds = 0,
		Area = Vector3.new(6, 1, 6),
		Particles = table.freeze({ sparks(GOLD, 40, 26) }),
		Figure = "Column" :: FigureName,
		ShowsInLow = true,
	}),
	Rescue = table.freeze({
		Seconds = 0.8,
		EmitSeconds = 0.3,
		GapSeconds = 0,
		Area = Vector3.new(5, 3, 5),
		Particles = table.freeze({ sparks(WHITE, 20, 5) }),
		Figure = "Bubble" :: FigureName,
		ShowsInLow = true,
	}),
	-- A wild beast rams the player: before, only a bar told.
	Hit = table.freeze({
		Seconds = 0.5,
		EmitSeconds = 0.1,
		GapSeconds = 0.3,
		Area = Vector3.one,
		Particles = table.freeze({ stars(6, 20, 0.5, 1.8) }),
		ShowsInLow = false,
	}),
	-- Somebody gets a mutated beast, or a star makes one (spec 007, J4).
	GoldenBurst = mutation(GOLD, 1, 12, { glints(GOLD, 18, 30, 2.4, ParticleSheets.Star) }),
	CrystalBurst = mutation(ICE, 1.2, 20, { glints(ICE, 28, 42, 3, ParticleSheets.Shard) }),
	ShadowBurst = mutation(VIOLET, 1.4, 30, { INK, glints(VIOLET, 36, 54, 3.4) }),
	-- A beast is born in front of the player, in each biome (Config/Births).
	MeadowSprout = sprout(RGB(205, 180, 130), RGB(255, 140, 190), RGB(255, 236, 110)),
	SwampSprout = sprout(RGB(120, 108, 76), RGB(120, 190, 80), RGB(190, 220, 130)),
	CanyonSprout = sprout(RGB(214, 130, 84), RGB(255, 180, 96), RGB(150, 84, 56)),
	FrostSprout = sprout(RGB(232, 244, 255), WHITE, RGB(160, 214, 255)),
	VolcanoSprout = sprout(RGB(96, 84, 88), RGB(255, 128, 48), RGB(255, 206, 84)),
	-- The star itself, over which goes the burst of what it made.
	StarFall = mutation(GOLD, 1.3, 46, { glints(STAR, 40, 80, 5) }),
}
table.freeze(BURSTS)

local EffectLooks: EffectLooksConfig = table.freeze({
	Reserve = 4,
	Bursts = BURSTS,
	RichRarity = "Rare",
	RichFactor = 2,
	ConfettiHeight = 7,
	FirstWaves = 4,
	FirstWaveSeconds = 0.6,
	CoinsMin = 5,
	CoinsMax = 12,
	CoinsPerDigit = 2,
	PlaceSeconds = 2,
	HeldOffset = Vector3.new(0, 0.6, -1.8),
	BubbleArms = 7.5,
	BubbleCart = 11,
	Flash = table.freeze({
		Color = WHITE,
		Opacity = 0.4,
		RiseSeconds = 0.12,
		FallSeconds = 0.6,
		GapSeconds = 2,
	}),
	RamShake = table.freeze({ Seconds = 1.5, Studs = 2.2 }),
	LostShake = table.freeze({ Seconds = 1.5, Studs = 1.5 }),
})

return EffectLooks
