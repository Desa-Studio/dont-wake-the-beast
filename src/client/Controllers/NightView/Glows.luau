--!strict
-- Glows: the soft light that breathes over each sleeping beast at night, and over a stray by day too, on the
-- nearest ones to the camera, from a reserve (Config/NightLooks.Glow). Each is one particle at a time: no lights, which a phone could
-- not take so many of.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.NightLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type NearBeast = ClientContext.NearBeast
type Glow = { read holder: Attachment, read emitter: ParticleEmitter }

local LOOK = Looks.Glow

local Glows = {}

local reserve: { Glow } = {}
local anchor: BasePart? = nil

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
	return { holder = holder, emitter = emitter }
end

-- Makes the reserve, whose lights hang from `parent`.
function Glows.build(parent: BasePart)
	anchor = parent
	for _ = 1, LOOK.Count do
		table.insert(reserve, build(parent))
	end
end

-- Lights the nearest of `beasts` to `camera`, as many as there are lights, in `color`, a stray in its own,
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
	for index, glow in reserve do
		local beast = beasts[index]
		glow.emitter.Enabled = beast ~= nil
		if beast then
			glow.holder.Position = home.CFrame:PointToObjectSpace(beast.position)
			local wanted = if beast.stray then LOOK.Stray else color
			if glow.emitter.Color.Keypoints[1].Value ~= wanted then
				glow.emitter.Color = ColorSequence.new(wanted)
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
