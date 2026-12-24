--!strict
-- Kit: what the looks of every weather are made with: the shape of a layer and the curves and lights they
-- share (spec 007, W1). The textures ship inside Roblox.
local Ambience = require(script.Parent.Parent.Ambience)

type Light = Ambience.Ambience

-- Where a layer is born: round the player, a little ahead of the camera; on the ground at their feet; or
-- far ahead of the camera.
export type Where = "Around" | "Ground" | "Far"

export type Layer = {
	read Name: string,
	read Where: Where,
	read Texture: string,
	-- How many per second with the weather at its fullest, from each of so many emitters alike: a phone
	-- makes 100 at most from one.
	read Rate: number,
	read Copies: number,
	read Lifetime: NumberRange,
	read Color: ColorSequence,
	read Size: NumberSequence,
	-- How much it is stretched along its way: 0 is a square, below it a streak.
	read Stretch: number,
	-- Whether it lies on the ground, as a ring in a puddle, and does not look at the camera.
	read IsFlat: boolean,
	read Transparency: NumberSequence,
	-- The box it is born in, and the side of it that it leaves by.
	read Box: Vector3,
	-- How high over the ground the middle of its way is; what is born on the ground has none.
	read Height: number,
	read Face: Enum.NormalId,
	-- How far the box is turned, in degrees: a rain with wind, a snow that comes down sideways.
	read Tilt: number,
	read Speed: NumberRange,
	read Spread: number,
	read Pull: Vector3,
	read Spin: NumberRange,
	-- From 0, lit by the sun, to 1, a light of its own.
	read Glow: number,
	-- Whether a few of it are left with the effects at their lowest.
	read ShowsInLow: boolean,
}

export type Look = { read Light: Light, read Layers: { Layer } }

local Kit = {}

Kit.SQUARE = "rbxasset://textures/particles/SquareParticle.png"
Kit.SMOKE = "rbxasset://textures/particles/smoke_main.dds"
Kit.RING = "rbxasset://textures/particles/explosion01_shockwave_main.dds"

-- A colour that turns into another as it goes.
function Kit.fade(first: Color3, last: Color3): ColorSequence
	return ColorSequence.new(first, last)
end

-- Comes in, stays at `through` and goes out.
function Kit.through(least: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, least),
		NumberSequenceKeypoint.new(0.75, least),
		NumberSequenceKeypoint.new(1, 1),
	})
end

-- The light of `stage` with the numbers of `change` in the place of its own. Its sky and its hour stay:
-- a sky that changed would jump, and an hour that ran would swing the shadows.
function Kit.over(stage: string, change: { [string]: any }): Light
	-- Reason: a copy of a light with some of its own fields changed is a light.
	local light = table.clone(Ambience.Stages[stage]) :: any
	for field, value in change do
		light[field] = value
	end
	light.KeepsSky = true
	return table.freeze(light)
end

-- Returns a look of `light` and `layers`, frozen.
function Kit.look(light: Light, layers: { Layer }): Look
	for _, layer in layers do
		table.freeze(layer)
	end
	return table.freeze({ Light = light, Layers = table.freeze(layers) })
end

return Kit
