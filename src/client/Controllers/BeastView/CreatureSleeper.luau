--!strict
-- CreatureSleeper: the body a creature sleeps in, for one that has it (decisions D121 and D122 of
-- spec 002): clones it into a drawing and gives it the size and the place of its breath.
-- CreatureDrawings owns the drawing, decides when that body shows and moves the parts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local CreaturePose = require(script.Parent.CreaturePose)
local CreatureTemplates = require(script.Parent.CreatureTemplates)

-- What a drawing says of its sleeping body: its parts, the clip that says how it breathes, and the
-- height and the origin it was last written with; no height has it written whatever it is.
export type Sleeper = {
	asleep: BasePart?,
	asleepGlow: BasePart?,
	-- The mesh of a body that is painted: it takes a scale, and not the size of its part.
	asleepCoat: SpecialMesh?,
	clip: string,
	seconds: number,
	-- How many times its size at rest the drawing is.
	scale: number,
	writtenHeight: number?,
	writtenOrigin: CFrame?,
}

local CreatureSleeper = {}

-- The sleeping body of `creature` cloned under `model` at rest, and what glows on it; nothing for
-- a creature that sleeps with its pieces.
function CreatureSleeper.build(
	model: Model,
	creature: Creature.Creature,
	made: CreatureTemplates.Templates,
	origin: CFrame
): (BasePart?, BasePart?)
	local lying = creature.Asleep
	if lying == nil or made.asleep == nil then
		return nil, nil
	end
	local body = made.asleep:Clone()
	body.Size = lying.Size
	body.CFrame = origin * CFrame.new(lying.Offset)
	body.Parent = model
	local glow = if made.asleepGlow then made.asleepGlow:Clone() else nil
	if glow then
		glow.Size = lying.GlowSize
		glow.CFrame = origin * CFrame.new(lying.GlowOffset)
		glow.Parent = model
	end
	return body, glow
end

-- Whether the body of `sleeper` has to be written at `height`, being `rest` studs tall at rest: it
-- was hidden, its origin moved, or its height did by enough to matter since it was last written. A
-- frame that falls exactly at rest writes the rest height; any other leaves it within a step of it.
local function isDue(sleeper: Sleeper, height: number, rest: number, origin: CFrame): boolean
	local written = sleeper.writtenHeight
	if written == nil or sleeper.writtenOrigin ~= origin then
		return true
	end
	return math.abs(height - written) >= CreatureView.BreathStep
		or (height == rest and written ~= rest)
end

-- Gives the body of `sleeper`, and what glows on it, the size of this instant of its breath, and
-- hands `send` the place of each, when they are due. `origin` is where the creature's origin is.
-- Returns the radius of the snore bubble and, while there is one, where the snout is in the world.
function CreatureSleeper.breathe(
	sleeper: Sleeper,
	lying: Creature.Asleep,
	origin: CFrame,
	send: (part: BasePart, place: CFrame) -> ()
): (number, Vector3?)
	local breath, scale = lying.Breaths[sleeper.clip], sleeper.scale
	local growth = CreaturePose.growth(breath, sleeper.seconds)
	local restHeight = lying.Size.Y * scale
	local height = restHeight * growth.Y
	if isDue(sleeper, height, restHeight, origin) then
		sleeper.writtenHeight, sleeper.writtenOrigin = height, origin
		local body, glow, coat = sleeper.asleep, sleeper.asleepGlow, sleeper.asleepCoat
		if body then
			if coat then
				coat.Scale = growth * scale
			else
				body.Size = lying.Size * growth * scale
			end
			local at = CreaturePose.grown(lying, lying.Offset, growth) * scale
			send(body, origin * CFrame.new(at))
		end
		if glow then
			glow.Size = lying.GlowSize * growth * scale
			local at = CreaturePose.grown(lying, lying.GlowOffset, growth) * scale
			send(glow, origin * CFrame.new(at))
		end
	end
	-- One that would pass the most a bubble gets grows slower, not up to there and no more.
	local most = breath.Bubble * scale
	local kept = if most > CreatureView.BubbleMost then CreatureView.BubbleMost / most else 1
	local radius = CreaturePose.snore(breath, sleeper.seconds) * scale * kept
	if radius <= 0 then
		return 0, nil
	end
	return radius, origin * (CreaturePose.grown(lying, lying.Snout, growth) * scale)
end

return CreatureSleeper
