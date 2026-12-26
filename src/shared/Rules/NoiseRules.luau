--!strict
-- NoiseRules: who hears a player who runs, as the server works it out for a place (Services/Beasts/Loose), and
-- how the wave that shows it goes (Config/Noise).
local Noise = require(script.Parent.Parent.Config.Noise)
local Trip = require(script.Parent.Parent.Config.Trip)

-- `Heard` when a sleeping beast hears them, `Quiet` when one is near and does not.
export type Level = "Quiet" | "Heard"

local NoiseRules = {}

-- How well who runs at `here` is heard by `beasts`, which sleep; nil when none is near enough to matter.
function NoiseRules.levelOf<T>(here: Vector3, beasts: { T & { read position: Vector3 } }): Level?
	local level: Level? = nil
	for _, beast in beasts do
		local way = beast.position - here
		local away = Vector2.new(way.X, way.Z).Magnitude
		if away <= Trip.NoticeDistance then
			return "Heard"
		elseif away <= Trip.NoticeDistance * Noise.NearFactor then
			level = "Quiet"
		end
	end
	return level
end

-- How far from `camera`, wherever it is, the beasts that matter to who runs at `here` may be: those are looked for
-- by how far they are from it.
function NoiseRules.reachFrom(camera: Vector3, here: Vector3): number
	-- A beast lies lower than the middle of who runs, by less than this.
	local lower = 10
	return (camera - here).Magnitude + Trip.NoticeDistance * Noise.NearFactor + lower
end

-- `seconds` into a wave, the share of its size it has and how much of it has faded, from 0 to 1.
function NoiseRules.wave(seconds: number): (number, number)
	local grown = 1 - (1 - math.clamp(seconds / Noise.GrowSeconds, 0, 1)) ^ 3
	local faded = math.clamp((seconds - Noise.FadeAt) / (Noise.Seconds - Noise.FadeAt), 0, 1)
	return Noise.From + (1 - Noise.From) * grown, faded
end

-- How wide the border of the line is on a screen `height` px tall (Config/Noise.Edge).
function NoiseRules.edgeOn(height: number): number
	return if height >= Noise.FineFrom then Noise.FineEdge else Noise.Edge
end

return NoiseRules
