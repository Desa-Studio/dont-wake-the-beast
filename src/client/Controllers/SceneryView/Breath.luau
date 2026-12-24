--!strict
-- Breath: the giants of the map breathe, near the player, each piece stretched up and down with its feet
-- where they are (Config/Scenery.Breath). At night they sleep deeper, and the one that wakes up breathes as
-- GiantView says (spec 007). SceneryView moves it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NightLooks = require(ReplicatedStorage.Shared.Config.NightLooks)
local Config = require(ReplicatedStorage.Shared.Config.Scenery)
local AmbienceRules = require(ReplicatedStorage.Shared.Rules.AmbienceRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local NightTypes = require(ReplicatedStorage.Shared.Types.Night)
local WorldViews = require(ReplicatedStorage.Shared.Types.WorldViews)

-- A part of a giant as it is when it does not breathe, from the origin of its piece.
type Still = { read part: BasePart, read size: Vector3, read at: CFrame }
type Giant = {
	read name: string,
	read origin: CFrame,
	read parts: { Still },
	-- How much taller it is now, as a share.
	rise: number,
}

local Breath = {}

local giants: { [Instance]: Giant } = {}
-- How far the breath of each piece has gone, from 0 to 1. It goes on for those out of sight too: the
-- pieces of one giant come at different times, and have to breathe as one.
local phases: { [string]: number } = {}
local stirs: { [string]: WorldViews.Stir } = {}

-- Draws `giant` with `rise` more of its height, its feet where they are.
local function stretch(giant: Giant, rise: number)
	giant.rise = rise
	local tall = Vector3.new(1, 1 + rise, 1)
	for _, still in giant.parts do
		still.part.Size = still.size * tall
		still.part.CFrame = giant.origin * CFrame.new(still.at.Position * tall) * still.at.Rotation
	end
end

-- Has `instance` breathe from now on, if it is a piece that does.
function Breath.follow(instance: Instance)
	if not instance:IsA("Model") or Config.Breath[instance.Name] == nil then
		return
	end
	local origin, parts = instance.WorldPivot, {}
	for _, child in instance:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(parts, {
				part = child,
				size = child.Size,
				at = origin:ToObjectSpace(child.CFrame),
			})
		end
	end
	giants[instance] = { name = instance.Name, origin = origin, parts = parts, rise = 0 }
end

-- Lets go of `instance`, out of sight and not gone: it comes back as tall as it was made.
function Breath.forget(instance: Instance)
	local giant = giants[instance]
	if giant then
		stretch(giant, 0)
		giants[instance] = nil
	end
end

-- Leaves every giant as tall as it was made.
function Breath.rest()
	for _, giant in giants do
		stretch(giant, 0)
	end
end

-- Moves the breath of every giant on by `seconds` and draws those near `place`.
function Breath.step(place: Vector3, seconds: number, moment: NightTypes.Moment)
	for name, breath in Config.Breath do
		local stir = stirs[name]
		local pace = if stir then stir.pace else 1
		phases[name] = ((phases[name] or 0) + seconds * pace / breath.Seconds) % 1
	end
	for _, giant in giants do
		if (giant.origin.Position - place).Magnitude <= Config.BreathReach then
			local breath, stir = Config.Breath[giant.name], stirs[giant.name]
			local dark = NightRules.darkness(moment, AmbienceRules.along(giant.origin.Position.Z))
			local depth = if stir then stir.depth else math.lerp(1, NightLooks.DeepBreath, dark)
			local swell = 0.5 - 0.5 * math.cos(phases[giant.name] * 2 * math.pi)
			stretch(giant, breath.Rise * swell * depth + if stir then stir.push else 0)
		end
	end
end

-- Makes the pieces `names` breathe as `stir` says, or as they sleep without it.
function Breath.stir(names: { string }, stir: WorldViews.Stir?)
	for _, name in names do
		stirs[name] = stir
	end
end

-- How far over its place at rest what is at `height` of the piece `name` is now, in studs, or nil while it
-- is not drawn.
function Breath.liftOf(name: string, height: number): number?
	for _, giant in giants do
		if giant.name == name then
			return giant.rise * (height - giant.origin.Y)
		end
	end
	return nil
end

return Breath
