--!strict
-- WonderLooks: how the beasts worth running for look (spec 007, J4), the bigger the rarer: the pillar of
-- light over one that sleeps far away, its gleam from near, the sky of a Shadow, the star that falls, the
-- trail of one in somebody's arms and its aura in a pen. Seen in Studio; not on a phone yet.
local Wonder = require(script.Parent.Parent.Types.Wonder)

-- A flat band of light that always faces the camera. Some of them, one over the other, look like a round
-- beam with soft edges, without a texture.
export type Ribbon = {
	read Width: number,
	-- How clear it is, from 0 to 1, and how much it adds to what is behind it.
	read Clear: number,
	read Glow: number,
	read Color: Color3,
}

export type PillarLook = {
	read Height: number,
	-- From the widest to the core. `Low` shows the last two.
	read Ribbons: { Ribbon },
}

-- The specks that come out of a beast.
export type SpeckLook = {
	read Texture: string,
	read Rate: number,
	read Color: ColorSequence,
	read Size: NumberSequence,
	read Lifetime: NumberRange,
	read Speed: NumberRange,
	read Glow: number,
	read Rise: number,
	-- How many studs nearer to the camera they are drawn: what is born on a beast hides in it.
	read Over: number,
}

export type AuraLook = {
	read Pillar: PillarLook,
	read Specks: { SpeckLook },
}

export type OmenLook = {
	read Seconds: number,
	-- When the sky is dark, when a ring starts to close on where the bolt will fall, when it falls, how long
	-- it is seen and when the light starts to come back.
	read DarkAt: number,
	read GatherAt: number,
	read GatherStuds: number,
	read StrikeAt: number,
	read BoltSeconds: number,
	-- When the pillar opens, in what is left of the bolt.
	read PillarAt: number,
	read DawnAt: number,
	-- What the whole picture takes while it is dark: how much darker, how gray and which tint. The tint does
	-- the most, since it multiplies: taking light away leaves the shade of a dark place black.
	read Dark: number,
	read Gray: number,
	read Tint: Color3,
	-- How much of that the bolt gives back for an instant, as slow as a Flash comes: never brighter than the
	-- picture was, and none in `Low`.
	read Relief: number,
	-- How much of all that is left at night, which is dark enough by itself: the player and what they carry
	-- are always seen.
	read AtNight: number,
	read BoltHeight: number,
	read BoltJoints: number,
	read BoltStray: number,
	read BoltBranches: number,
	read Bolt: { Ribbon },
	-- The wave over the ground: how far it goes, in how long and how thick it is.
	read WaveStuds: number,
	read WaveSeconds: number,
	read WaveWidth: number,
	read WaveColors: { Color3 },
	-- How near who sees it feels it: the camera shakes less the farther, and past this nothing flashes nor
	-- shakes.
	read NearStuds: number,
	read Shake: { read Seconds: number, read Studs: number },
}

-- A ring that closes on a beast before it bursts: from how far to how near, in how long, and when it hits.
export type ArrivalLook = {
	read FromStuds: number,
	read ToStuds: number,
	read Width: number,
	read Color: Color3,
	read CloseSeconds: number,
	read StrikeAt: number,
}

export type StarLook = {
	-- Where it comes from, from the beast it falls on: high and to a side, farther into the map, so that who
	-- looks at the biomes sees it all the way.
	read From: Vector3,
	-- How much it speeds up on its way, and how high over the straight line it goes halfway.
	read Haste: number,
	read Arc: number,
	-- The head, in studs, and how long its tail is, in seconds of its way.
	read Head: number,
	read TailSeconds: number,
	read Tail: { Ribbon },
	read Specks: SpeckLook,
	-- The ring that closes on where it will fall, and the ball of light it ends in, over the beast, which
	-- changes behind it: how wide each is and how long it takes.
	read GatherStuds: number,
	read GatherSeconds: number,
	read BallStuds: number,
	read BallSeconds: number,
	read Shake: { read Seconds: number, read Studs: number },
	-- How near it has to fall to be felt.
	read ShakeStuds: number,
}

export type TrailLook = { read Color: ColorSequence, read Width: number, read Seconds: number }

export type WonderLooksConfig = {
	-- Farther than this from the camera, what stands far is drawn at this distance and as much smaller: the
	-- engine draws no beam past some 550 studs, and on the screen it is the same.
	read FarStuds: number,
	-- How long a pillar takes to open and to close, how many times its width it opens with, and how much
	-- it breathes and how fast, in radians per second.
	read OpenSeconds: number,
	read CloseSeconds: number,
	read Overshoot: number,
	read Breath: number,
	read BreathSpeed: number,
	-- A pillar this far is twice as wide as from near, up to `MaxGrowth` times: a thread is not seen on a
	-- phone. Nearer than `ClearStuds` it hangs up to `ClearLift` studs over the beast, which must be seen.
	read GrowStuds: number,
	read MaxGrowth: number,
	read ClearStuds: number,
	read ClearLift: number,
	-- The most pillars at once: those that came less than `NewSeconds` ago, then the rarest and the nearest.
	read NewSeconds: number,
	read MaxPillars: number,
	read Pillars: { [Wonder.Kind | "Star"]: PillarLook },
	-- How near a mutated beast that sleeps gleams, and how many at once: the nearest ones.
	read GleamStuds: number,
	read MaxGleams: number,
	read Gleams: { [string]: { SpeckLook } },
	read Omen: OmenLook,
	read Arrival: ArrivalLook,
	read Star: StarLook,
	read Trails: { [string]: TrailLook },
	read MaxTrails: number,
	read Auras: { [string]: AuraLook },
	-- The most auras of one pen, the rarest first, and in all.
	read MaxPenAuras: number,
	read MaxAuras: number,
}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local rgb = Color3.fromRGB
local frozen = table.freeze
local WHITE = rgb(255, 255, 255)
-- Of each: the deep edge, the body and the core.
local GOLD =
	frozen({ Deep = rgb(214, 104, 0), Body = rgb(255, 172, 30), Core = rgb(255, 250, 220) })
local ICE = frozen({ Deep = rgb(16, 92, 214), Body = rgb(96, 214, 255), Core = rgb(235, 251, 255) })
local VIOLET =
	frozen({ Deep = rgb(46, 8, 96), Body = rgb(158, 66, 255), Core = rgb(242, 218, 255) })

local function sequence(...: number): NumberSequence
	local points, values = {}, { ... }
	for index, value in values do
		table.insert(points, NumberSequenceKeypoint.new((index - 1) / (#values - 1), value))
	end
	return NumberSequence.new(points)
end

local function ribbon(width: number, clear: number, glow: number, color: Color3): Ribbon
	return frozen({ Width = width, Clear = clear, Glow = glow, Color = color })
end

-- A pillar `width` wide: a saturated edge that does not add to what is behind it, or it would be lost in a
-- clear sky, a body that adds a little and a white core.
local function light(height: number, width: number, tones: typeof(GOLD)): PillarLook
	return frozen({
		Height = height,
		Ribbons = frozen({
			ribbon(width, 0.9, 0, tones.Deep),
			ribbon(width * 0.84, 0.84, 0, tones.Deep),
			ribbon(width * 0.68, 0.74, 0.1, tones.Deep),
			ribbon(width * 0.52, 0.6, 0.3, tones.Body),
			ribbon(width * 0.36, 0.45, 0.5, tones.Body),
			ribbon(width * 0.18, 0.15, 1, tones.Core),
		}),
	})
end

-- A pillar of dark light: an ink round it that takes light away, so that it stands out in any sky.
local function dark(height: number, width: number): PillarLook
	return frozen({
		Height = height,
		Ribbons = frozen({
			ribbon(width, 0.82, 0, VIOLET.Deep),
			ribbon(width * 0.84, 0.72, 0, VIOLET.Deep),
			ribbon(width * 0.68, 0.55, 0, VIOLET.Deep),
			ribbon(width * 0.5, 0.45, 0.3, VIOLET.Body),
			ribbon(width * 0.34, 0.4, 0.5, VIOLET.Body),
			ribbon(width * 0.16, 0.1, 1, VIOLET.Core),
		}),
	})
end

local function sparkles(color: Color3, rate: number, size: number, rise: number): SpeckLook
	return frozen({
		Texture = SPARKLE,
		Rate = rate,
		Color = ColorSequence.new(WHITE, color),
		Size = sequence(0, size, size * 0.6, 0),
		Lifetime = NumberRange.new(0.7, 1.2),
		Speed = NumberRange.new(0.8, 2),
		Glow = 0.6,
		Over = 2.5,
		Rise = rise,
	})
end

local WISPS: SpeckLook = frozen({
	Texture = SMOKE,
	Rate = 6,
	Color = ColorSequence.new(rgb(96, 44, 160), rgb(26, 10, 48)),
	Size = sequence(1.6, 3, 4),
	Lifetime = NumberRange.new(1.2, 1.8),
	Speed = NumberRange.new(1, 2.4),
	Glow = 0,
	Over = 0.5,
	Rise = 1.6,
})

local PILLARS: { [Wonder.Kind | "Star"]: PillarLook } = {
	Golden = light(160, 5, GOLD),
	Crystal = light(420, 10, ICE),
	Shadow = dark(640, 15),
	Legendary = light(520, 13, GOLD),
	-- Where the star is about to fall: a thread.
	Star = light(300, 3, GOLD),
}
frozen(PILLARS)

local GLEAMS: { [string]: { SpeckLook } } = {
	Golden = frozen({ sparkles(GOLD.Body, 9, 2.8, 1.5) }),
	Crystal = frozen({ sparkles(ICE.Body, 11, 2.6, 1.8) }),
	Shadow = frozen({ WISPS, sparkles(VIOLET.Body, 9, 2.4, 2.2) }),
}
frozen(GLEAMS)

local TRAILS: { [string]: TrailLook } = {
	Golden = frozen({
		Color = ColorSequence.new(GOLD.Core, GOLD.Deep),
		Width = 1.6,
		Seconds = 0.45,
	}),
	Crystal = frozen({
		Color = ColorSequence.new(ICE.Core, ICE.Deep),
		Width = 1.9,
		Seconds = 0.55,
	}),
	Shadow = frozen({
		Color = ColorSequence.new(VIOLET.Body, VIOLET.Deep),
		Width = 2.3,
		Seconds = 0.7,
	}),
}
frozen(TRAILS)

local AURAS: { [string]: AuraLook } = {
	Golden = frozen({
		Pillar = light(7, 2.6, GOLD),
		Specks = frozen({ sparkles(GOLD.Body, 5, 2.6, 2) }),
	}),
	Crystal = frozen({
		Pillar = light(12, 2.8, ICE),
		Specks = frozen({ sparkles(ICE.Body, 6, 2.3, 2.5) }),
	}),
	Shadow = frozen({
		Pillar = dark(17, 3.2),
		Specks = frozen({ WISPS, sparkles(VIOLET.Body, 4, 2, 3) }),
	}),
}
frozen(AURAS)

local OMEN: OmenLook = frozen({
	Seconds = 3.8,
	DarkAt = 1,
	GatherAt = 0.6,
	GatherStuds = 16,
	StrikeAt = 1.2,
	BoltSeconds = 0.5,
	PillarAt = 1.5,
	DawnAt = 2.6,
	Dark = -0.08,
	Gray = -0.35,
	Tint = rgb(122, 98, 188),
	Relief = 0.45,
	AtNight = 0.2,
	BoltHeight = 620,
	BoltJoints = 14,
	BoltStray = 26,
	BoltBranches = 3,
	Bolt = frozen({
		ribbon(9, 0.55, 0, VIOLET.Deep),
		ribbon(5.5, 0.2, 0.6, VIOLET.Body),
		ribbon(2.8, 0, 1, WHITE),
	}),
	WaveStuds = 90,
	WaveSeconds = 1.2,
	WaveWidth = 6,
	WaveColors = frozen({ VIOLET.Body, VIOLET.Deep }),
	NearStuds = 300,
	Shake = frozen({ Seconds = 2.4, Studs = 1.4 }),
})

local STAR: StarLook = frozen({
	From = Vector3.new(-400, 290, -170),
	Haste = 1.7,
	Arc = 90,
	Head = 34,
	TailSeconds = 0.9,
	Tail = frozen({
		ribbon(20, 0.72, 1, GOLD.Deep),
		ribbon(11, 0.55, 1, GOLD.Body),
		ribbon(4, 0.05, 1, GOLD.Core),
	}),
	Specks = frozen({
		Texture = SPARKLE,
		Rate = 45,
		Color = ColorSequence.new(WHITE, GOLD.Body),
		Size = sequence(5, 3, 0),
		Lifetime = NumberRange.new(0.6, 1.3),
		Speed = NumberRange.new(2, 10),
		Glow = 1,
		Over = 0,
		Rise = 0,
	}),
	GatherStuds = 18,
	GatherSeconds = 1.2,
	BallStuds = 11,
	BallSeconds = 0.5,
	Shake = frozen({ Seconds = 1.6, Studs = 1.4 }),
	ShakeStuds = 120,
})

local WonderLooks: WonderLooksConfig = frozen({
	FarStuds = 400,
	OpenSeconds = 0.45,
	CloseSeconds = 0.35,
	Overshoot = 1.9,
	Breath = 0.08,
	BreathSpeed = 2.2,
	GrowStuds = 420,
	MaxGrowth = 2.4,
	ClearStuds = 45,
	ClearLift = 7,
	NewSeconds = 5,
	MaxPillars = 8,
	Pillars = PILLARS,
	GleamStuds = 70,
	MaxGleams = 6,
	Gleams = GLEAMS,
	Omen = OMEN,
	Arrival = frozen({
		FromStuds = 13,
		ToStuds = 2.5,
		Width = 1.6,
		Color = ICE.Deep,
		CloseSeconds = 0.4,
		StrikeAt = 0.5,
	}),
	Star = STAR,
	Trails = TRAILS,
	MaxTrails = 8,
	Auras = AURAS,
	MaxPenAuras = 3,
	MaxAuras = 12,
})

return WonderLooks
