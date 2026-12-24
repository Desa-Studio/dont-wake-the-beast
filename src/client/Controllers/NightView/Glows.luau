--!strict
-- Glows: the soft light that breathes over each sleeping beast at night, on the nearest ones to the camera,
-- from a reserve (Config/NightLooks.Glow). Each is one particle at a time: no
-- lights, which a phone could not take so many of.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.NightLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type NearBeast = ClientContext.NearBeast
type Glow = {
	read holder: Attachment,
	read emitter: ParticleEmitter,
	-- The beast it lights; nil while it waits.
	id: string?,
	beast: NearBeast?,
}

local LOOK = Looks.Glow

local Glows = {}

local reserve: { Glow } = {}
local anchor: BasePart? = nil
-- The beasts to light that have no light yet, by id. Emptied and used again.
local wanted: { [string]: NearBeast } = {}

local function build(parent: BasePart): Glow
	local holder = Instance.new("Attachment")
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Glow"
	emitter.Enabled = false
	emitter.Texture = LOOK.Texture
	-- One goes out as the next one comes: it breathes and is never gone for long.
	emitter.Rate = 1.6 / LOOK.Seconds
	emitter.Lifetime = NumberRange.new(LOOK.Seconds)
	emitter.Speed = NumberRange.new(0)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, LOOK.Size * 0.7),
		NumberSequenceKeypoint.new(0.5, LOOK.Size),
		NumberSequenceKeypoint.new(1, LOOK.Size * 0.7),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, LOOK.Through),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.LockedToPart = true
	emitter.Parent = holder
	holder.Parent = parent
	return { holder = holder, emitter = emitter, id = nil, beast = nil }
end

-- Makes the reserve, whose lights hang from `parent`.
function Glows.build(parent: BasePart)
	anchor = parent
	for _ = 1, LOOK.Count do
		table.insert(reserve, build(parent))
	end
end

-- Hands `beasts`, as many as there are lights, to the lights: the one a beast has stays on it, and only a
-- light whose beast is gone goes to another. One that jumped would take the breath it is at along.
local function deal(beasts: { NearBeast })
	table.clear(wanted)
	for index = 1, math.min(#beasts, #reserve) do
		wanted[beasts[index].id] = beasts[index]
	end
	for _, glow in reserve do
		local id = glow.id
		glow.beast = if id then wanted[id] else nil
		if id and glow.beast then
			wanted[id] = nil
		else
			glow.id = nil
		end
	end
	for _, glow in reserve do
		if glow.id == nil then
			local id, beast = next(wanted)
			if id == nil then
				break
			end
			glow.id, glow.beast = id, beast
			wanted[id] = nil
		end
	end
end

-- Lights the nearest of `beasts` to `camera`, as many as there are lights, in `color`,
-- and puts out the rest.
function Glows.show(beasts: { NearBeast }, camera: Vector3, color: Color3)
	local home = anchor
	if home == nil then
		return
	end
	if #beasts > #reserve then
		table.sort(beasts, function(a: NearBeast, b: NearBeast): boolean
			return (a.position - camera).Magnitude < (b.position - camera).Magnitude
		end)
	end
	deal(beasts)
	for _, glow in reserve do
		local beast, emitter = glow.beast, glow.emitter
		emitter.Enabled = beast ~= nil
		if beast then
			glow.holder.Position = home.CFrame:PointToObjectSpace(beast.position)
			if emitter.Color.Keypoints[1].Value ~= color then
				emitter.Color = ColorSequence.new(color)
			end
		end
	end
end

-- Forgets the reserve; whoever owns the part they hang from takes them away.
function Glows.clear()
	table.clear(reserve)
	anchor = nil
end

return Glows
