--!strict
-- CreatureSleeper: the body a creature sleeps in, for one that has it (decisions D121 and D122 of
-- spec 002): clones it into a drawing and gives it the size and the place of its breath.
-- CreatureDrawings owns the drawing, decides when that body shows and moves the parts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local CreaturePose = require(script.Parent.CreaturePose)
local CreatureTemplates = require(script.Parent.CreatureTemplates)

-- What a drawing says of its sleeping body: its parts, and the clip that says how it breathes.
export type Sleeper = {
	asleep: BasePart?,
	asleepGlow: BasePart?,
	clip: string,
	seconds: number,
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

-- Gives the body of `sleeper`, and what glows on it, the size of this instant of its breath, and
-- hands `send` the place of each. `origin` is where the creature's origin is. Returns the radius
-- of the snore bubble and, while there is one, where the snout is in the world.
function CreatureSleeper.breathe(
	sleeper: Sleeper,
	lying: Creature.Asleep,
	origin: CFrame,
	send: (part: BasePart, place: CFrame) -> ()
): (number, Vector3?)
	local breath = lying.Breaths[sleeper.clip]
	local growth = CreaturePose.growth(breath, sleeper.seconds)
	local body, glow = sleeper.asleep, sleeper.asleepGlow
	if body then
		body.Size = lying.Size * growth
		send(body, origin * CFrame.new(CreaturePose.grown(lying, lying.Offset, growth)))
	end
	if glow then
		glow.Size = lying.GlowSize * growth
		send(glow, origin * CFrame.new(CreaturePose.grown(lying, lying.GlowOffset, growth)))
	end
	local radius = CreaturePose.snore(breath, sleeper.seconds)
	return radius,
		if radius > 0 then origin * CreaturePose.grown(lying, lying.Snout, growth) else nil
end

return CreatureSleeper
