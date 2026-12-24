--!strict
-- NightLooks: what the night looks like in the world, besides its light (Config/Ambience): the edge of the
-- dark and of the dawn that crosses the map, the fireflies round the player and the glow of each sleeping
-- beast (spec 007, J1). Controllers/NightView draws it. The textures ship inside Roblox.

-- The edge that crosses the map: a strip on the ground, `Deep` studs along the way, and a veil that
-- stands on it, `Tall` studs.
export type Edge = {
	read Color: ColorSequence,
	-- The least transparency of the strip and of the veil.
	read Strip: number,
	read Veil: number,
	-- How much it shines on its own, from 0 to 1.
	read Glow: number,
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
	-- The glow of a sleeping beast: one breath of light every `Seconds`, `Size` studs wide, over the
	-- `Count` nearest within `Reach` studs of the camera.
	read Glow: {
		read Texture: string,
		read Color: Color3,
		read Golden: Color3,
		-- That of a beast that wandered into another biome, by day too.
		read Stray: Color3,
		read Count: number,
		read Reach: number,
		read Seconds: number,
		read Size: number,
		read Through: number,
	},
	-- How many times deeper the giants breathe in the middle of the night.
	read DeepBreath: number,
}

local RGB = Color3.fromRGB

local NightLooks: NightLooksConfig = table.freeze({
	Dark = table.freeze({
		Color = ColorSequence.new(RGB(58, 36, 120), RGB(26, 16, 66)),
		Strip = 0.35,
		Veil = 0.45,
		Glow = 0,
	}),
	Dawn = table.freeze({
		Color = ColorSequence.new(RGB(255, 226, 140), RGB(255, 170, 84)),
		Strip = 0.3,
		Veil = 0.55,
		Glow = 0.6,
	}),
	Deep = 70,
	Tall = 60,
	Lift = 0.6,
	Fireflies = table.freeze({
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(RGB(230, 255, 150), RGB(190, 160, 255)),
		Golden = ColorSequence.new(RGB(255, 246, 180), RGB(255, 196, 60)),
		Rate = 10,
		Size = 0.45,
		Life = 5,
		Speed = 1.8,
		Box = Vector3.new(90, 16, 90),
	}),
	Glow = table.freeze({
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = RGB(190, 176, 255),
		Golden = RGB(255, 214, 110),
		Stray = RGB(90, 255, 220),
		Count = 12,
		Reach = 260,
		Seconds = 3,
		Size = 9,
		Through = 0.6,
	}),
	DeepBreath = 2.2,
})

return NightLooks
