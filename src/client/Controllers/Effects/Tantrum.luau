--!strict
-- Tantrum: what a beast that gets away awake throws around where its body is, from a reserve: steam while it
-- lasts, and dust each time it hits the ground (spec 007, A1). The gesture of its drawing is BeastView's and
-- the only half that shows in `Low`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Tantrums = require(ReplicatedStorage.Shared.Config.Tantrums)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local TantrumRules = require(ReplicatedStorage.Shared.Rules.TantrumRules)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)

-- What one tantrum throws, how long it has been at it and how many of its beats it has played; without a
-- plan it waits in the reserve.
type Entry = {
	read spot: Part,
	read steam: ParticleEmitter,
	read dust: ParticleEmitter,
	plan: TantrumRules.Plan?,
	seconds: number,
	beats: number,
}

local DUST = Tantrums.Dust

local Tantrum = {}

local parent: Instance? = nil
local entries: { Entry } = {}
local detail: Creature.Detail = "High"

local function steamOf(spot: Part): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Steam"
	emitter.Enabled = false
	emitter.Rate = DUST.SteamRate
	emitter.Lifetime = NumberRange.new(BeastLook.TantrumLifetime)
	emitter.Speed = NumberRange.new(BeastLook.TantrumSpeed)
	emitter.SpreadAngle = Vector2.new(BeastLook.TantrumSpread, BeastLook.TantrumSpread)
	emitter.Size = NumberSequence.new(BeastLook.TantrumSize, 0)
	emitter.Color = ColorSequence.new(BeastLook.TantrumColor)
	emitter.Parent = spot
	return emitter
end

local function dustOf(spot: Part): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Dust"
	emitter.Enabled = false
	emitter.Texture = DUST.Texture
	emitter.Lifetime = DUST.Lifetime
	emitter.Speed = DUST.Speed
	emitter.SpreadAngle = Vector2.new(DUST.Spread, DUST.Spread)
	emitter.Size = DUST.Size
	emitter.Color = DUST.Color
	emitter.Drag = DUST.Drag
	emitter.Acceleration = DUST.Acceleration
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = DUST.Spin
	emitter.LightEmission = 0
	-- From the ground: the bottom of the spot, which is as tall as the body.
	local feet = Instance.new("Attachment")
	feet.Name = "Feet"
	feet.Parent = spot
	emitter.Parent = feet
	return emitter
end

local function build(folder: Instance): Entry
	local spot = Instance.new("Part")
	spot.Name = "Tantrum"
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanTouch = false
	spot.CanQuery = false
	spot.Transparency = 1
	spot.Size = Vector3.one
	local steam, dust = steamOf(spot), dustOf(spot)
	spot.Parent = folder
	local entry: Entry =
		{ spot = spot, steam = steam, dust = dust, plan = nil, seconds = 0, beats = 0 }
	return entry
end

-- An entry from the reserve, a new one while there are fewer than may show, or nil.
local function free(folder: Instance): Entry?
	for _, entry in entries do
		if entry.plan == nil then
			return entry
		end
	end
	if #entries >= Tantrums.MaxShown then
		return nil
	end
	local entry = build(folder)
	table.insert(entries, entry)
	return entry
end

-- Says where the puffs go in the world.
function Tantrum.mount(folder: Instance)
	parent = folder
end

-- Throws the steam and the dust of the tantrum of `model` where its body is; none in `Low`, nor once as many
-- as may show already do.
function Tantrum.play(model: Model)
	local folder, body = parent, model.PrimaryPart
	if folder == nil or body == nil or detail == "Low" then
		return
	end
	local entry = free(folder)
	if entry == nil then
		return
	end
	local species = model:GetAttribute("Species")
	entry.plan = TantrumRules.planOf(
		if type(species) == "string" then species else nil,
		CameraShot.isStill()
	)
	entry.seconds, entry.beats = 0, 0
	entry.spot.CFrame = body.CFrame
	local feet = entry.dust.Parent
	if feet and feet:IsA("Attachment") then
		feet.Position = Vector3.new(0, 0.3 - body.Size.Y / 2, 0)
	end
	entry.steam.Enabled = true
end

-- Raises the dust of the beats `entry` has come to.
local function beat(entry: Entry, plan: TantrumRules.Plan)
	local due = Tantrums.Kinds[plan.kind].Beats[entry.beats + 1]
	while due and entry.seconds >= due.At * plan.seconds do
		entry.beats += 1
		entry.dust:Emit(math.round(DUST.Burst * due.Dust * plan.power))
		due = Tantrums.Kinds[plan.kind].Beats[entry.beats + 1]
	end
end

-- Moves the tantrums on by `seconds`: the ones that are over go back to the reserve.
function Tantrum.step(seconds: number)
	for _, entry in entries do
		local plan = entry.plan
		if plan then
			entry.seconds += seconds
			beat(entry, plan)
			entry.steam.Enabled = entry.seconds < plan.seconds
			-- As long as BeastView keeps the drawing: the two let in the same ones.
			if entry.seconds >= plan.seconds + Tantrums.CatchUpSeconds then
				entry.plan = nil
			end
		end
	end
end

-- Shows the puffs from now on, or puts out those that play and shows none.
function Tantrum.setDetail(wanted: Creature.Detail)
	detail = wanted
	for _, entry in if wanted == "Low" then entries else {} do
		entry.plan = nil
		entry.steam.Enabled = false
		entry.steam:Clear()
		entry.dust:Clear()
	end
end

return Tantrum
