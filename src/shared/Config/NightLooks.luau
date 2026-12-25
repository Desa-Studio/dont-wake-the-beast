--!strict
-- NightLooks: what the night looks like in the world, besides its light (Config/Ambience): the edge of the
-- dark and of the dawn that crosses the map, the fireflies round the player and the glow of each sleeping
-- beast (spec 007, J1). Controllers/NightView draws it. The textures ship inside Roblox.

-- The edge that crosses the map: a strip on the ground, `Deep` studs along the way, and a veil that
-- stands on it, `Tall` studs.
export type Edge = {
	read Color: ColorSequence,
	-- The least transparency of the strip and of the veil, which goes through the camera of everybody: it
	-- covers no more than a flash may (Config/EffectLooks.Flash).
	read Strip: number,
	read Veil: number,
	-- How much it shines on its own, from 0 to 1.
	read Glow: number,
}

-- One of the things that rain over a pen.
export type Rain = {
	read Texture: string,
	read Color: ColorSequence,
	read Rate: number,
	read Life: number,
	read Size: number,
	read Speed: number,
	read Spin: number,
	read LightEmission: number,
}

-- One of the two things round a stray. `Behind`: how far behind the beast it is drawn.
export type Mist = {
	read Texture: string,
	read Rate: number,
	read Life: number,
	read Speed: number,
	read Size: NumberSequence,
	read Transparency: NumberSequence,
	read Behind: number,
}

export type NightLooksConfig = {
	read Dark: Edge,
	read Dawn: Edge,
	read Deep: number,
	read Tall: number,
	-- How far over the ground the strip goes.
	read Lift: number,
	-- The fireflies: per second in the warning and at night, and the box round the player they come out of.
	read Fireflies: {
		read Texture: string,
		read Color: ColorSequence,
		read Golden: ColorSequence,
		read Rate: number,
		read Size: number,
		read Life: number,
		read Speed: number,
		read Box: Vector3,
	},
	-- The stars that twinkle, over those of the sky, which are one pixel wide: from a box `Height` studs over
	-- the player, each `Size` studs give or take `Spread`.
	read Stars: {
		read Texture: string,
		read Color: ColorSequence,
		read Golden: ColorSequence,
		read Rate: number,
		-- How many come out at once when the dark falls.
		read First: number,
		read Life: number,
		read Size: number,
		read Spread: number,
		read Height: number,
		read Box: Vector3,
	},
	-- The glow of a sleeping beast: one breath of light every `Seconds`, `Size` studs wide, over the
	-- `Count` nearest within `Reach` studs of the camera.
	read Glow: {
		read Texture: string,
		read Color: Color3,
		read Golden: Color3,
		read Count: number,
		read Reach: number,
		read Seconds: number,
		read Size: number,
		read Through: number,
	},
	-- What tells a beast that wandered into another biome, by day and at night, on the `Count` in reach.
	read Stray: {
		read Color: Color3,
		read LightEmission: number,
		read Count: number,
		read Box: Vector3,
		read Sparks: Mist,
		read Mist: Mist,
	},
	-- The gold over the pen a Legendary got home to: from a box `Height` studs up, for `Seconds`.
	read Shower: {
		read Box: Vector3,
		read Height: number,
		read Seconds: number,
		read Rains: { Rain },
		-- The column of light it falls through, from the ground up.
		read Ray: {
			read Color: ColorSequence,
			read Wide: number,
			read Tall: number,
			read Transparency: NumberSequence,
			read LightEmission: number,
		},
	},
	-- How many times deeper the giants breathe in the middle of the night.
	read DeepBreath: number,
}

local RGB = Color3.fromRGB

-- The values one after the other, evenly over the life of a particle.
local function sequence(...: number): NumberSequence
	local points, values = {}, { ... }
	for index, value in values do
		table.insert(points, NumberSequenceKeypoint.new((index - 1) / (#values - 1), value))
	end
	return NumberSequence.new(points)
end

local NightLooks: NightLooksConfig = table.freeze({
	Dark = table.freeze({
		Color = ColorSequence.new(RGB(58, 36, 120), RGB(26, 16, 66)),
		Strip = 0.35,
		Veil = 0.62,
		Glow = 0,
	}),
	Dawn = table.freeze({
		Color = ColorSequence.new(RGB(255, 226, 140), RGB(255, 170, 84)),
		Strip = 0.3,
		Veil = 0.7,
		Glow = 0.3,
	}),
	Deep = 70,
	Tall = 60,
	Lift = 0.6,
	Fireflies = table.freeze({
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(RGB(230, 255, 150), RGB(190, 160, 255)),
		Golden = ColorSequence.new(RGB(255, 246, 180), RGB(255, 196, 60)),
		Rate = 7,
		Size = 0.45,
		Life = 5,
		Speed = 1.8,
		Box = Vector3.new(90, 16, 90),
	}),
	-- About 56 in the sky at once: with the rest of the night they stay under the 150 particles a phone can
	-- take, so they are few and large.
	Stars = table.freeze({
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(RGB(255, 250, 225)),
		Golden = ColorSequence.new(RGB(255, 226, 130)),
		Rate = 14,
		First = 14,
		Life = 5,
		Size = 12,
		Spread = 5,
		Height = 190,
		Box = Vector3.new(900, 120, 900),
	}),
	Glow = table.freeze({
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = RGB(190, 176, 255),
		Golden = RGB(255, 214, 110),
		Count = 12,
		Reach = 260,
		Seconds = 3,
		Size = 9,
		Through = 0.6,
	}),
	Stray = table.freeze({
		Color = RGB(40, 235, 205),
		LightEmission = 0.35,
		Count = 2,
		Box = Vector3.new(6, 1, 6),
		Sparks = table.freeze({
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Rate = 10,
			Life = 1.7,
			Speed = 6,
			Size = sequence(0, 1.9, 0),
			Transparency = sequence(0, 0),
			Behind = 0,
		}),
		Mist = table.freeze({
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Rate = 1.4,
			Life = 2.2,
			Speed = 0,
			Size = sequence(8, 12),
			Transparency = sequence(1, 0.25, 1),
			Behind = -2,
		}),
	}),
	-- Big and high enough to be read from the plaza, over the arches; about 200 in the air at most.
	Shower = table.freeze({
		Box = Vector3.new(30, 10, 22),
		Height = 58,
		Seconds = 4,
		Rains = table.freeze({
			table.freeze({
				Texture = "rbxasset://textures/particles/SquareParticle.png",
				Color = ColorSequence.new(RGB(255, 222, 70)),
				Rate = 28,
				Life = 3.6,
				Size = 2.8,
				Speed = 18,
				Spin = 360,
				LightEmission = 0.25,
			}),
			table.freeze({
				Texture = "rbxasset://textures/particles/sparkles_main.dds",
				Color = ColorSequence.new(RGB(255, 240, 170)),
				Rate = 28,
				Life = 3.6,
				Size = 4.5,
				Speed = 16,
				Spin = 120,
				LightEmission = 0.8,
			}),
		}) :: { Rain },
		Ray = table.freeze({
			Color = ColorSequence.new(RGB(255, 226, 120), RGB(255, 190, 50)),
			Wide = 18,
			Tall = 130,
			Transparency = sequence(0.35, 0.6, 1),
			LightEmission = 0.5,
		}),
	}),
	DeepBreath = 2.2,
})

return NightLooks
