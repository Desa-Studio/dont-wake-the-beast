--!strict
-- ParticleSheets: the pictures of our own that particles play, of sixteen frames each (spec 007, V1): drawn by
-- vfxlab/textures.py. The one place with their ids.
export type Sheet = {
	-- Nil for one that is not uploaded: the texture that ships inside Roblox is seen in its place.
	read Texture: string?,
	read Mode: Enum.ParticleFlipbookMode,
	-- How many frames it plays per second; one that plays once takes the whole life of its particle.
	read PerSecond: NumberRange,
	read StartsAnywhere: boolean,
	-- How it is turned when it is born and how fast it turns, in degrees.
	read Rotation: NumberRange,
	read Spin: NumberRange,
}

export type ParticleSheetsConfig = {
	read Star: Sheet,
	read Shard: Sheet,
	read Smoke: Sheet,
	read Ring: Sheet,
}

local ANY_TURN = NumberRange.new(0, 360)

-- One that plays once, from its first frame to its last.
local function once(id: string, rotation: NumberRange, spin: NumberRange): Sheet
	return table.freeze({
		Texture = "rbxassetid://" .. id,
		Mode = Enum.ParticleFlipbookMode.OneShot,
		PerSecond = NumberRange.new(1),
		StartsAnywhere = false,
		Rotation = rotation,
		Spin = spin,
	})
end

local ParticleSheets: ParticleSheetsConfig = table.freeze({
	-- A glint of gold that opens and shuts.
	Star = once("79582284851765", ANY_TURN, NumberRange.new(-60, 60)),
	-- A shard of ice that turns on itself.
	Shard = table.freeze({
		Texture = "rbxassetid://127091406897100",
		Mode = Enum.ParticleFlipbookMode.Loop,
		PerSecond = NumberRange.new(10, 16),
		StartsAnywhere = true,
		Rotation = ANY_TURN,
		Spin = NumberRange.new(-90, 90),
	}),
	-- A puff that is eaten away. Its light comes from above: it is hardly turned.
	Smoke = once("113611738404008", NumberRange.new(-20, 20), NumberRange.new(-15, 15)),
	-- A ring of three strokes that thins and lets go.
	Ring = once("111536831701835", ANY_TURN, NumberRange.new(60)),
})

return ParticleSheets
