--!strict
-- ParticleSheets: the pictures of our own that particles play, of sixteen frames each (spec 007, V1): drawn by
-- vfxlab/textures.py. The one place with their ids.
export type Sheet = {
	-- Nil until it is uploaded: the texture that ships inside Roblox is seen meanwhile.
	read Texture: string?,
	read Mode: Enum.ParticleFlipbookMode,
	-- How many frames it plays per second; one that plays once takes the whole life of its particle.
	read PerSecond: NumberRange,
	read StartsAnywhere: boolean,
	-- How it is turned when it is born and how fast it turns, in degrees.
	read Rotation: NumberRange,
	read Spin: NumberRange,
}

return table.freeze({})
