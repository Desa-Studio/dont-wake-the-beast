--!strict
-- StrayMarks: the mist and the sparks round a beast that wandered into another biome, by day and at night,
-- so that it is told from afar from those that live there (spec 007, J1). From a reserve: there is one
-- stray in each biome, so few are ever in reach.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.NightLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type NearBeast = ClientContext.NearBeast
type Mark = { read part: Part, read emitters: { ParticleEmitter } }

local LOOK = Looks.Stray

local StrayMarks = {}

local reserve: { Mark } = {}

local function emitterOf(name: string, look: Looks.Mist, parent: Part): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Enabled = false
	emitter.Texture = look.Texture
	emitter.Color = ColorSequence.new(LOOK.Color)
	emitter.Rate = look.Rate
	emitter.Lifetime = NumberRange.new(look.Life)
	emitter.Speed = NumberRange.new(look.Speed)
	emitter.SpreadAngle = Vector2.new(6, 6)
	emitter.Size = look.Size
	emitter.Transparency = look.Transparency
	-- Little light of its own: on the snow one that shone would not be seen.
	emitter.LightEmission = LOOK.LightEmission
	emitter.LightInfluence = 0
	emitter.LockedToPart = true
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.ZOffset = look.Behind
	emitter.Parent = parent
	return emitter
end

-- Makes the reserve; `newPart` gives each mark an unseen part of the size it is asked for.
function StrayMarks.build(newPart: (name: string, size: Vector3) -> Part)
	for _ = 1, LOOK.Count do
		local part = newPart("Stray", LOOK.Box)
		table.insert(reserve, {
			part = part,
			emitters = {
				emitterOf("Sparks", LOOK.Sparks, part),
				emitterOf("Mist", LOOK.Mist, part),
			},
		})
	end
end

-- Marks the strays among `beasts` and puts out the marks nobody needs.
function StrayMarks.show(beasts: { NearBeast })
	local used = 0
	for _, beast in beasts do
		if beast.stray and used < #reserve then
			used += 1
			reserve[used].part.Position = beast.position
		end
	end
	for index, mark in reserve do
		for _, emitter in mark.emitters do
			emitter.Enabled = index <= used
		end
	end
end

-- Forgets the reserve; whoever owns the parts takes them away.
function StrayMarks.clear()
	table.clear(reserve)
end

return StrayMarks
