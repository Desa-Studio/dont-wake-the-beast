--!strict
-- TreadmillEffects: what a treadmill lets out while somebody trains on it, from level 0 to 10 (spec 005): a
-- little more and a little richer each time, as much as eight of them at once can be drawn on a phone. And
-- the numbers of Speed by the head of the runner, how a new treadmill is put up and the eyes of the beast.
local EffectLooks = require(script.Parent.EffectLooks)

type Particles = EffectLooks.Particles

-- Where an emitter is: along both sides of the belt, round the runner, at the muzzle or over the back.
export type Place = "Sides" | "Runner" | "Muzzle" | "Back"

export type Emitter = { read Place: Place, read Look: Particles }

export type LevelEffects = {
	read Emitters: { Emitter },
	-- How bright the light at the head is, in the colour of its level; 0 for none. A white beast takes
	-- less, or it burns its face.
	read Light: number,
}

export type TreadmillEffectsConfig = {
	read Levels: { LevelEffects }, -- Levels[level + 1]
	-- How far the light reaches, in studs.
	read LightRange: number,
	-- What comes out of a new treadmill once it is up, in the colour of its level.
	read Celebrate: Particles,
	-- The numbers of Speed: one every `Every` seconds with all that was gained since the last, which goes
	-- up `Rise` studs in `Seconds`, at `Side` studs to one side of the head and then to the other.
	read Numbers: {
		read Every: number,
		read Seconds: number,
		read Rise: number,
		read Side: number,
		read Lift: number,
	},
	-- How long it takes to put a new treadmill up, and how long each part of it takes to grow.
	read MountSeconds: number,
	read GrowSeconds: number,
	-- Awake, which it is while somebody trains, the beast blinks for BlinkSeconds every BlinkEvery.
	read BlinkEvery: number,
	read BlinkSeconds: number,
	-- Where the player sees their training from: how far, how many degrees up, and how long the camera
	-- takes to get there.
	read Camera: { read Studs: number, read Pitch: number, read Seconds: number },
	-- From where the player sees their new treadmill being put up, and what they look at, both from the
	-- middle of its base; how long the camera takes to get there, the same as to come back; and how long
	-- it all lasts.
	read Reward: {
		read From: Vector3,
		read Look: Vector3,
		read Glide: number,
		read Seconds: number,
	},
}

local SQUARE = "rbxasset://textures/particles/SquareParticle.png"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local rgb = Color3.fromRGB

local function sequence(...: number): NumberSequence
	local points, values = {}, { ... }
	for index, value in values do
		table.insert(points, NumberSequenceKeypoint.new((index - 1) / (#values - 1), value))
	end
	return NumberSequence.new(points)
end

-- Little squares, as the beasts are made of, that float up and turn: dust, leaves, snow, embers.
local function flecks(color: Color3, to: Color3, rate: number, size: number, up: number): Particles
	return table.freeze({
		Texture = SQUARE,
		Burst = 0,
		Rate = rate,
		Color = ColorSequence.new(color, to),
		Lifetime = NumberRange.new(0.9, 1.4),
		Size = sequence(size, size, 0),
		Speed = NumberRange.new(up * 0.6, up),
		Spread = 25,
		Acceleration = Vector3.new(0, 0, 3),
		Drag = 1,
		Spin = NumberRange.new(-180, 180),
		LightEmission = 0.3,
		LightInfluence = 0.2,
	})
end

-- Four-pointed stars that light up and go out.
local function stars(color: Color3, rate: number, size: number): Particles
	return table.freeze({
		Texture = SPARKLE,
		Burst = 0,
		Rate = rate,
		Color = ColorSequence.new(color),
		Lifetime = NumberRange.new(0.5, 0.8),
		Size = sequence(0, size, 0),
		Speed = NumberRange.new(0.5, 2),
		Spread = 180,
		Spin = NumberRange.new(-90, 90),
		LightEmission = 0.9,
		LightInfluence = 0,
	})
end

-- Puffs that swell and vanish: breath and smoke.
local function puffs(color: Color3, rate: number, size: number, up: number): Particles
	return table.freeze({
		Texture = SMOKE,
		Burst = 0,
		Rate = rate,
		Color = ColorSequence.new(color),
		Lifetime = NumberRange.new(0.8, 1.2),
		Size = sequence(size * 0.4, size),
		Transparency = sequence(0.5, 0.75, 1),
		Speed = NumberRange.new(up),
		Spread = 20,
		Drag = 1,
		Spin = NumberRange.new(-40, 40),
		LightEmission = 0.2,
		LightInfluence = 0.5,
	})
end

-- Lines of light that rush by the runner, towards the back of the belt.
local function trails(color: Color3, rate: number): Particles
	return table.freeze({
		Texture = SPARKLE,
		Burst = 0,
		Rate = rate,
		Color = ColorSequence.new(color),
		Lifetime = NumberRange.new(0.5, 0.7),
		Size = sequence(0.2, 0.9, 0),
		Speed = NumberRange.new(1),
		Spread = 10,
		Acceleration = Vector3.new(0, 1, 26),
		LightEmission = 1,
		LightInfluence = 0,
	})
end

local function on(place: Place, look: Particles): Emitter
	return table.freeze({ Place = place, Look = look })
end

local function level(light: number, ...: Emitter): LevelEffects
	return table.freeze({ Light = light, Emitters = table.freeze({ ... }) })
end

local WHITE = rgb(255, 255, 255)
local GOLD = rgb(255, 214, 64)
local LEVELS: { LevelEffects } = {
	level(0, on("Sides", flecks(rgb(214, 180, 130), rgb(170, 140, 100), 4, 0.3, 3))),
	level(0, on("Sides", flecks(rgb(150, 220, 80), rgb(80, 160, 50), 6, 0.35, 4))),
	level(0, on("Sides", flecks(rgb(150, 255, 120), rgb(60, 200, 90), 8, 0.4, 5))),
	level(
		0,
		on("Sides", flecks(GOLD, rgb(230, 80, 60), 6, 0.35, 5)),
		on("Runner", stars(GOLD, 4, 1.2))
	),
	level(
		0.6,
		on("Sides", flecks(rgb(120, 140, 240), rgb(70, 80, 180), 6, 0.4, 5)),
		on("Runner", stars(rgb(255, 240, 160), 6, 1.3))
	),
	level(
		0.7,
		on("Sides", flecks(WHITE, rgb(170, 225, 255), 10, 0.35, 5)),
		on("Runner", stars(rgb(160, 235, 255), 4, 1.3)),
		on("Muzzle", puffs(WHITE, 2, 2.4, 5))
	),
	level(
		0.8,
		on("Sides", flecks(rgb(170, 255, 60), rgb(60, 180, 40), 12, 0.4, 6)),
		on("Runner", stars(rgb(190, 255, 90), 5, 1.4)),
		on("Muzzle", puffs(rgb(150, 230, 80), 2, 2, 4))
	),
	level(
		1,
		on("Sides", trails(rgb(90, 225, 255), 16)),
		on("Runner", stars(rgb(150, 240, 255), 8, 1.5)),
		on("Back", flecks(rgb(120, 235, 255), rgb(40, 120, 255), 6, 0.5, 6))
	),
	level(
		1.2,
		on("Sides", flecks(rgb(255, 170, 50), rgb(230, 50, 20), 14, 0.4, 8)),
		on("Runner", stars(rgb(255, 180, 70), 5, 1.5)),
		on("Back", flecks(rgb(255, 120, 30), rgb(120, 20, 10), 6, 0.6, 9)),
		on("Muzzle", puffs(rgb(90, 80, 85), 3, 2.6, 5))
	),
	level(
		1.4,
		on("Sides", trails(rgb(190, 110, 255), 14)),
		on("Runner", stars(rgb(220, 160, 255), 8, 1.6)),
		on("Back", flecks(rgb(200, 110, 255), rgb(90, 20, 190), 12, 0.7, 10)),
		on("Muzzle", puffs(rgb(150, 90, 220), 3, 2.6, 5))
	),
	level(
		0.7,
		on("Sides", trails(rgb(255, 220, 90), 7)),
		on("Sides", trails(rgb(110, 235, 255), 7)),
		on("Runner", stars(rgb(255, 245, 200), 10, 1.8)),
		on("Back", flecks(GOLD, rgb(255, 120, 200), 14, 0.6, 10)),
		on("Muzzle", puffs(rgb(255, 235, 170), 3, 2.8, 6))
	),
}
table.freeze(LEVELS)

local TreadmillEffects: TreadmillEffectsConfig = table.freeze({
	Levels = LEVELS,
	LightRange = 14,
	Celebrate = table.freeze({
		Texture = SPARKLE,
		Burst = 26,
		Rate = 0,
		Color = ColorSequence.new(WHITE),
		Tinted = true,
		Lifetime = NumberRange.new(0.5, 0.9),
		Size = sequence(0, 2.2, 0),
		Speed = NumberRange.new(10, 20),
		Spread = 180,
		Drag = 3,
		Spin = NumberRange.new(-200, 200),
		LightEmission = 0.7,
		LightInfluence = 0,
	}),
	Numbers = table.freeze({ Every = 0.9, Seconds = 1.2, Rise = 2.2, Side = 3.6, Lift = 1.6 }),
	MountSeconds = 1.5,
	GrowSeconds = 0.55,
	BlinkEvery = 3.4,
	BlinkSeconds = 0.14,
	Camera = table.freeze({ Studs = 21, Pitch = -10, Seconds = 0.6 }),
	Reward = table.freeze({
		From = Vector3.new(9, 9, 13.5),
		Look = Vector3.new(1.5, 5, -1),
		Glide = 0.4,
		Seconds = 2.2,
	}),
})

return TreadmillEffects
