--!strict
-- GiantLooks: what a giant that wakes up looks like in the world (spec 007, G1): its eyes, its nose, how
-- it breathes, the lights where it is calmed, its birds, the light of the place and what crosses the map
-- at its two endings. Controllers/GiantView draws it. The textures ship inside Roblox.
local Ambience = require(script.Parent.Ambience)

-- An eye over the shut one that its mesh has painted: where its middle is and which way it looks.
export type Eye = { read At: Vector3, read Look: Vector3 }

export type Face = {
	-- Every piece of Config/MapPieces it is made of: they breathe as one.
	read Pieces: { string },
	read Eyes: { Eye },
	-- How wide and how tall an eye is.
	read EyeSize: Vector2,
	read Lid: Color3,
	read Iris: Color3,
	-- Where its breath comes out, and which way.
	read Nose: Vector3,
	read Blow: Vector3,
	-- Where its birds fly up from.
	read Crown: Vector3,
}

-- How it breathes: how many times as deep and as fast as asleep.
export type Pace = { read Depth: number, read Pace: number }

-- What crosses the map, both ways from the giant: a strip on the ground, a veil that stands on it and
-- what flies round each player as it goes by.
export type Wave = {
	read Colors: ColorSequence,
	read Strip: number,
	read Veil: number,
	read Glow: number,
	-- How fast it leaves the giant, in studs per second, and how much faster it gets each second: slow
	-- where it is born, so that it is seen to come, and soon at the far end. How deep and tall it is.
	read Speed: number,
	read Push: number,
	read Deep: number,
	read Tall: number,
	-- The low edge it has at the front: how tall, under the camera of a player, how much is seen through
	-- its foot and its color.
	read Crest: number,
	read CrestFade: number,
	read CrestColor: Color3,
	-- The light of the place as it goes by, how much of it at most and how long it takes to go.
	read Light: Ambience.Ambience,
	read Share: number,
	read LightSeconds: number,
	read Flying: Flying,
}

-- What flies round a player: how many come in a second and for how long, how big they are and how fast.
export type Flying = {
	read Texture: string,
	read Colors: ColorSequence,
	read Rate: number,
	read Seconds: number,
	read Life: number,
	read Size: number,
	read Speed: NumberRange,
	read Pull: Vector3,
	read Spin: number,
	read Glow: number,
}

export type GiantLooksConfig = {
	read Faces: { [string]: Face },
	read Stirring: Pace,
	-- With its eye wide open.
	read Awake: Pace,
	-- The yawn: how much taller it gets, as a share, and how long it takes.
	read Yawn: { read Push: number, read Seconds: number },
	-- The sneeze: how far it draws back while its nose itches, how far it goes forth and how long that takes.
	read Sneeze: { read Back: number, read Forth: number, read Seconds: number },
	-- The lights where it is calmed: a ring on the ground and a beam that stands on it, `Tall` studs, as
	-- wide as `Slim` of how far the camera is, within two limits.
	read Spots: {
		read Color: Color3,
		read Held: Color3,
		read Ring: number,
		read RingFade: number,
		read Tall: number,
		read Slim: number,
		read Wide: NumberRange,
		read Fade: number,
		read BreatheSeconds: number,
	},
	read Birds: {
		read Count: number,
		read Colors: { Color3 },
		read Wing: Vector3,
		read Seconds: number,
		read Rise: number,
		read Away: number,
		read Flaps: number,
	},
	-- The breath that comes out of its nose, and the dust that the ground lets go of round it.
	read Steam: Flying,
	read Dust: Flying,
	-- The light of the place while it wakes up, and how much of it there is at most.
	read Light: Ambience.Ambience,
	read LightShare: number,
	-- How often the ground beats while it stirs and while it wakes up, how far that is felt and how hard,
	-- in times a bump of the way.
	read Beat: {
		read StirSeconds: number,
		read WakeSeconds: number,
		read Reach: number,
		read Studs: number,
		read Seconds: number,
	},
	read SneezeShake: { read Studs: number, read Seconds: number },
	-- By how it ended (Types/Giant.Ending).
	read Waves: { [string]: Wave },
}

local RGB = Color3.fromRGB
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SQUARE = "rbxasset://textures/particles/SquareParticle.png"

local function eye(at: Vector3, look: Vector3): Eye
	return table.freeze({ At = at, Look = look.Unit })
end

-- The light of a stage with some of its numbers changed: a look has to have them all. The sky and the hour
-- stay those of the place.
local function light(changes: { [string]: unknown }): Ambience.Ambience
	local look = table.clone(Ambience.Stages.Meadow) :: any
	for key, value in changes do
		look[key] = value
	end
	look.KeepsSky = true
	return table.freeze(look)
end

local FACES: { [string]: Face } = {
	Tortoise = table.freeze({
		Pieces = { "Tortoise" },
		Eyes = {
			eye(Vector3.new(-30, 31, 68), Vector3.new(-0.45, 0, -1)),
			eye(Vector3.new(-10, 31, 68), Vector3.new(0.45, 0, -1)),
		},
		EyeSize = Vector2.new(8, 7),
		Lid = RGB(165, 141, 88),
		Iris = RGB(255, 186, 48),
		Nose = Vector3.new(-20, 23, 63),
		Blow = Vector3.new(0, -0.15, -1),
		Crown = Vector3.new(-20, 74, 108),
	}),
	Bull = table.freeze({
		Pieces = { "Bull" },
		Eyes = {
			eye(Vector3.new(-109, 18, -295.5), Vector3.new(1, 0, -0.75)),
			eye(Vector3.new(-109, 18, -268.5), Vector3.new(1, 0, 0.75)),
		},
		EyeSize = Vector2.new(9, 7),
		Lid = RGB(150, 112, 82),
		Iris = RGB(255, 150, 40),
		Nose = Vector3.new(-97, 11, -282),
		Blow = Vector3.new(1, -0.1, 0),
		Crown = Vector3.new(-160, 60, -295),
	}),
	Crocodile = table.freeze({
		Pieces = { "CrocodileHead", "CrocodileBody" },
		Eyes = { eye(Vector3.new(129.5, 34, -633.5), Vector3.new(-1, 0.1, 0.35)) },
		EyeSize = Vector2.new(11, 9),
		Lid = RGB(140, 187, 116),
		Iris = RGB(255, 214, 60),
		Nose = Vector3.new(142, 21, -574),
		Blow = Vector3.new(-0.5, 0.1, 1),
		Crown = Vector3.new(146, 44, -690),
	}),
	Dragon = table.freeze({
		Pieces = { "DragonHead", "DragonBody", "DragonWing" },
		Eyes = {
			eye(Vector3.new(-127, 16, -1209), Vector3.new(1, 0.1, -0.8)),
			eye(Vector3.new(-127, 16, -1186), Vector3.new(1, 0.1, 0.8)),
		},
		EyeSize = Vector2.new(9, 7),
		Lid = RGB(201, 88, 58),
		Iris = RGB(255, 226, 80),
		Nose = Vector3.new(-105, 11, -1194),
		Blow = Vector3.new(1, 0, 0),
		Crown = Vector3.new(-170, 78, -1200),
	}),
	PolarBear = table.freeze({
		Pieces = { "PolarBear" },
		Eyes = {
			eye(Vector3.new(-104, 21, -1465), Vector3.new(1, 0.1, -0.35)),
			eye(Vector3.new(-104, 21, -1445), Vector3.new(1, 0.1, 0.35)),
		},
		EyeSize = Vector2.new(8, 7),
		Lid = RGB(236, 238, 248),
		Iris = RGB(90, 176, 255),
		Nose = Vector3.new(-98, 16, -1455),
		Blow = Vector3.new(1, -0.1, 0),
		Crown = Vector3.new(-150, 54, -1468),
	}),
	Salamander = table.freeze({
		Pieces = { "Salamander" },
		Eyes = {
			eye(Vector3.new(125.2, 20.5, -1839.6), Vector3.new(0.1, 0.2, 1)),
			eye(Vector3.new(109.8, 20.5, -1860.7), Vector3.new(-1, 0.2, -0.3)),
		},
		EyeSize = Vector2.new(9, 7),
		Lid = RGB(240, 170, 60),
		Iris = RGB(120, 255, 140),
		Nose = Vector3.new(101, 13, -1839),
		Blow = Vector3.new(-0.82, 0.1, 0.57),
		Crown = Vector3.new(138, 28, -1895),
	}),
}
for _, face in FACES do
	table.freeze(face.Pieces)
	table.freeze(face.Eyes)
end
table.freeze(FACES)

local CALMED: Wave = table.freeze({
	Colors = ColorSequence.new(RGB(255, 206, 110), RGB(255, 132, 84)),
	Strip = 0.45,
	Veil = 0.7,
	Glow = 0.1,
	Speed = 24,
	Push = 120,
	Deep = 90,
	Tall = 70,
	Crest = 12,
	CrestFade = 0.6,
	CrestColor = RGB(255, 190, 80),
	Light = light({
		Brightness = 3.1,
		Ambient = Color3.new(0.6, 0.48, 0.4),
		OutdoorAmbient = Color3.new(0.66, 0.52, 0.44),
		Shift = Color3.new(0.2, 0.12, 0),
		Air = RGB(255, 214, 170),
		Decay = RGB(255, 190, 150),
		Tint = RGB(255, 236, 206),
	}),
	Share = 0.65,
	LightSeconds = 5,
	Flying = table.freeze({
		Texture = SPARKLE,
		Colors = ColorSequence.new(RGB(255, 246, 196), RGB(255, 190, 120)),
		Rate = 40,
		Seconds = 1.6,
		Life = 3.4,
		Size = 0.7,
		Speed = NumberRange.new(1, 4),
		Pull = Vector3.new(0, 1.2, 0),
		Spin = 20,
		Glow = 0.8,
	}),
})

local SNEEZED: Wave = table.freeze({
	Colors = ColorSequence.new(RGB(206, 170, 110), RGB(140, 106, 64)),
	Strip = 0.3,
	Veil = 0.65,
	Glow = 0,
	Speed = 90,
	Push = 220,
	Deep = 60,
	Tall = 46,
	Crest = 14,
	CrestFade = 0.6,
	CrestColor = RGB(150, 116, 72),
	Light = light({
		Brightness = 2.2,
		Ambient = Color3.new(0.46, 0.44, 0.38),
		OutdoorAmbient = Color3.new(0.52, 0.48, 0.4),
		Density = 0.44,
		Haze = 2.6,
		Air = RGB(218, 200, 162),
		Decay = RGB(196, 176, 134),
		Tint = RGB(255, 247, 228),
	}),
	Share = 0.65,
	LightSeconds = 4,
	Flying = table.freeze({
		-- Leaves: blocks, as everything in this map.
		Texture = SQUARE,
		Colors = ColorSequence.new({
			ColorSequenceKeypoint.new(0, RGB(126, 196, 70)),
			ColorSequenceKeypoint.new(0.5, RGB(236, 170, 50)),
			ColorSequenceKeypoint.new(1, RGB(200, 96, 40)),
		}),
		Rate = 52,
		Seconds = 1.5,
		Life = 3.6,
		Size = 0.8,
		Speed = NumberRange.new(4, 14),
		Pull = Vector3.new(0, -3.5, 0),
		Spin = 260,
		Glow = 0,
	}),
})

local WAVES: { [string]: Wave } = { Calmed = CALMED, Sneezed = SNEEZED }
table.freeze(WAVES)

local GiantLooks: GiantLooksConfig = table.freeze({
	Faces = FACES,
	Stirring = table.freeze({ Depth = 1.8, Pace = 2 }),
	Awake = table.freeze({ Depth = 3, Pace = 3 }),
	Yawn = table.freeze({ Push = 0.085, Seconds = 3.4 }),
	Sneeze = table.freeze({ Back = 0.05, Forth = 0.09, Seconds = 0.9 }),
	Spots = table.freeze({
		Color = RGB(120, 255, 170),
		Held = RGB(255, 240, 150),
		Ring = 0.7,
		RingFade = 0.1,
		Tall = 90,
		Slim = 0.022,
		Wide = NumberRange.new(1.4, 9),
		Fade = 0.62,
		BreatheSeconds = 3,
	}),
	Birds = table.freeze({
		Count = 12,
		Colors = table.freeze({ RGB(255, 255, 255), RGB(70, 78, 104), RGB(255, 206, 92) }),
		Wing = Vector3.new(3.4, 0.3, 1.7),
		Seconds = 7,
		Rise = 70,
		Away = 170,
		Flaps = 3,
	}),
	Steam = table.freeze({
		Texture = SMOKE,
		Colors = ColorSequence.new(RGB(255, 255, 255), RGB(226, 236, 246)),
		Rate = 14,
		Seconds = 0.9,
		Life = 1.8,
		Size = 7,
		Speed = NumberRange.new(12, 20),
		Pull = Vector3.new(0, 4, 0),
		Spin = 40,
		Glow = 0.1,
	}),
	Dust = table.freeze({
		Texture = SMOKE,
		Colors = ColorSequence.new(RGB(214, 194, 152), RGB(170, 150, 112)),
		Rate = 26,
		Seconds = 0.5,
		Life = 1.6,
		Size = 6,
		Speed = NumberRange.new(4, 9),
		Pull = Vector3.new(0, 3, 0),
		Spin = 30,
		Glow = 0,
	}),
	Light = light({
		Brightness = 1.7,
		Ambient = Color3.new(0.5, 0.34, 0.34),
		OutdoorAmbient = Color3.new(0.58, 0.38, 0.34),
		Shift = Color3.new(0.16, 0.06, 0),
		Density = 0.34,
		Haze = 1.8,
		Air = RGB(255, 170, 110),
		Decay = RGB(214, 120, 96),
		Tint = RGB(255, 212, 176),
	}),
	LightShare = 0.75,
	Beat = table.freeze({
		StirSeconds = 2.4,
		WakeSeconds = 4.5,
		Reach = 420,
		Studs = 0.9,
		Seconds = 1.2,
	}),
	SneezeShake = table.freeze({ Studs = 2, Seconds = 1.6 }),
	Waves = WAVES,
})

return GiantLooks
