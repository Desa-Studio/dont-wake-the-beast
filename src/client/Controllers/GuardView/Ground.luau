--!strict
-- Ground: what the mother that runs after the player does to the ground (Config/GuardLook): the dark of her
-- shadow, which goes ahead of her, the dust of her steps and what they throw up around who she runs after.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Look = require(ReplicatedStorage.Shared.Config.GuardLook)
local Tantrums = require(ReplicatedStorage.Shared.Config.Tantrums)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local GuardPoseRules = require(ReplicatedStorage.Shared.Rules.GuardPoseRules)

export type Ground = {
	read shadow: Part,
	read dust: ParticleEmitter,
	-- Where who she runs after is, with the dust and the petals of there.
	read around: Part,
	read nearDust: ParticleEmitter,
	read petals: ParticleEmitter,
}

local DUST = Tantrums.Dust

local Ground = {}

local function seenOnly(name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

-- The dark on the ground: a ball flattened to nothing, which may be longer than wide.
local function buildShadow(): Part
	local part = seenOnly("GuardShadow")
	part.Color = Look.Dark.Color
	part.Material = Enum.Material.SmoothPlastic
	part.Transparency = Look.Shadow.Through
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

local function buildDust(name: string, parent: Part): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Enabled = false
	emitter.Texture = DUST.Texture
	emitter.Lifetime = DUST.Lifetime
	emitter.Speed = DUST.Speed
	emitter.SpreadAngle = Vector2.new(DUST.Spread, DUST.Spread)
	emitter.Size = DUST.Size
	emitter.Color = DUST.Color
	emitter.Drag = DUST.Drag
	emitter.Acceleration = DUST.Acceleration
	emitter.LightEmission = 0
	emitter.Parent = parent
	return emitter
end

-- Makes the ground of a mother of `species`, without a parent.
function Ground.build(species: string): Ground
	local shadow, around = buildShadow(), seenOnly("GuardAround")
	around.Transparency = 1
	around.Size = Look.Around.Area
	local petals = buildDust("Petals", around)
	petals.Color = Look.Petals[BeastRegistry.get(species).biome] or DUST.Color
	petals.Size = Look.Around.PetalSize
	petals.Lifetime = Look.Around.PetalLifetime
	petals.Speed = Look.Around.PetalSpeed
	petals.SpreadAngle = Vector2.new(35, 35)
	petals.RotSpeed = DUST.Spin
	return {
		shadow = shadow,
		dust = buildDust("StepDust", shadow),
		around = around,
		nearDust = buildDust("NearDust", around),
		petals = petals,
	}
end

function Ground.show(ground: Ground, parent: Instance)
	ground.shadow.Parent, ground.around.Parent = parent, parent
end

function Ground.destroy(ground: Ground)
	ground.shadow:Destroy()
	ground.around:Destroy()
end

-- Lays the shadow of one of `size` at `at` who looks along `way`, `shown` of it. While she runs it
-- reaches out ahead of her, towards `prey` once they are in its reach.
function Ground.lay(
	ground: Ground,
	at: Vector3,
	way: Vector3,
	size: Vector3,
	shown: number,
	prey: Vector3?
)
	local ahead, along = 0, way
	if prey then
		local apart = prey - at
		ahead = GuardPoseRules.shadowAhead(apart.Magnitude, size.Z)
		if apart.Magnitude > 0.1 and apart.Magnitude < Look.Shadow.From then
			along = apart.Unit
		end
	end
	-- No narrower than her: half her length is what suits the slim ones.
	local wide = math.max(size.X, size.Z / 2) * Look.Shadow.Wide
	local dark = Vector3.new(wide, 0.1, size.Z + ahead) * shown
	ground.shadow.Size = dark:Max(Vector3.one * 0.1)
	ground.shadow.CFrame =
		CFrame.lookAlong(at + along * (ahead / 2) + Vector3.new(0, Look.Shadow.Up, 0), along)
end

-- Throws up the ground around `prey`, who goes along `way`, for a step of hers that is `close`, from 0 to 1.
function Ground.quake(ground: Ground, prey: Vector3, way: Vector3, close: number)
	local around = Look.Around
	if close < around.From then
		return
	end
	-- Ahead of them: they run into it.
	ground.around.Position = prey + way * around.Ahead + Vector3.new(0, Look.Shadow.Up, 0)
	ground.nearDust:Emit(math.ceil(around.Dust * close))
	ground.petals:Emit(math.ceil(around.Petals * close))
end

return Ground
