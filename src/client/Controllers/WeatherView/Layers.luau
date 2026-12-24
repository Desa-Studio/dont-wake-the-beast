--!strict
-- Layers: what falls, blows or splashes round the player in each weather, as Config/WeatherLooks has it:
-- one box out of sight with one emitter each, made once. WeatherView says how much of each there is.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.WeatherLooks)
local Weather = require(ReplicatedStorage.Shared.Config.Weather)

type Made = {
	read kind: Weather.Kind,
	read look: Looks.Layer,
	read part: Part,
	read emitters: { ParticleEmitter },
	-- How the box is turned, and where it is born from the middle of its way.
	read turn: CFrame,
	read birth: Vector3,
}

-- The height of the ground of the map, and how far over it what splashes is born.
local GROUND, SPLASH = 0, 0.4
local WAYS: { [Enum.NormalId]: Vector3 } = {
	[Enum.NormalId.Top] = Vector3.yAxis,
	[Enum.NormalId.Bottom] = -Vector3.yAxis,
	[Enum.NormalId.Right] = Vector3.xAxis,
}

local Layers = {}

local made: { Made } = {}

local function buildEmitter(look: Looks.Layer, parent: Instance): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = look.Name
	emitter.Enabled = false
	emitter.Texture = look.Texture
	emitter.Color = look.Color
	emitter.Size = look.Size
	emitter.Squash = NumberSequence.new(look.Stretch)
	emitter.Transparency = look.Transparency
	emitter.Rate = look.Rate
	emitter.Lifetime = look.Lifetime
	emitter.Speed = look.Speed
	emitter.EmissionDirection = look.Face
	emitter.SpreadAngle = Vector2.new(look.Spread, look.Spread)
	emitter.Acceleration = look.Pull
	emitter.Orientation = if look.IsFlat
		then Enum.ParticleOrientation.VelocityPerpendicular
		elseif look.Stretch ~= 0 then Enum.ParticleOrientation.VelocityParallel
		else Enum.ParticleOrientation.FacingCamera
	if look.Spin.Max ~= 0 then
		emitter.Rotation = NumberRange.new(0, 360)
	end
	emitter.RotSpeed = look.Spin
	emitter.LightEmission = look.Glow
	emitter.LightInfluence = 1 - look.Glow
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Parent = parent
	return emitter
end

local function buildLayer(kind: Weather.Kind, look: Looks.Layer, parent: Instance): Made
	local part = Instance.new("Part")
	part.Name = kind
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = look.Box
	part.Parent = parent
	local turn = CFrame.Angles(0, 0, math.rad(look.Tilt))
	-- What crosses the view is born half its way before the middle of it.
	local reach = (look.Speed.Min + look.Speed.Max) * (look.Lifetime.Min + look.Lifetime.Max) / 4
	local birth = if look.Where == "Ground"
		then Vector3.new(0, SPLASH, 0)
		else Vector3.new(0, look.Height, 0) - turn:VectorToWorldSpace(WAYS[look.Face]) * reach / 2
	local emitters = {}
	for _ = 1, look.Copies do
		table.insert(emitters, buildEmitter(look, part))
	end
	return {
		kind = kind,
		look = look,
		part = part,
		emitters = emitters,
		turn = turn,
		birth = birth,
	}
end

-- Makes every layer under `parent`, which owns them, with none on.
function Layers.build(parent: Instance)
	table.clear(made)
	for kind, look in Looks.Looks do
		for _, layer in look.Layers do
			table.insert(made, buildLayer(kind, layer, parent))
		end
	end
end

-- Takes the layers of `kind` to who looks from `eye` towards `ahead`, a level direction.
function Layers.follow(kind: Weather.Kind, eye: Vector3, ahead: Vector3)
	local foot = Vector3.new(eye.X, GROUND, eye.Z)
	-- The boxes lie across the view wherever it looks: along the wind, what is far would be born on the
	-- camera, and a streak that passes by it would fill the screen. It goes towards the greater x.
	local side = ahead:Cross(Vector3.yAxis)
	local across =
		CFrame.fromMatrix(Vector3.zero, if side.X < 0 then -side else side, Vector3.yAxis)
	for _, one in made do
		if one.kind == kind then
			local away = if one.look.Where == "Far" then Looks.FarStuds else Looks.AheadStuds
			one.part.CFrame = (across + foot + ahead * away) * CFrame.new(one.birth) * one.turn
		end
	end
end

-- Lets fall `amount`, from 0 to 1, of the weather `kind`. In Low only what is left of the layers that
-- show there, from one emitter each.
function Layers.show(kind: Weather.Kind, amount: number, isLow: boolean)
	for _, one in made do
		if one.kind == kind then
			local look = one.look
			local isOn = amount > 0 and (look.ShowsInLow or not isLow)
			local rate = look.Rate * amount
			if isLow then
				rate *= look.Copies * Looks.LowShare
			end
			for index, emitter in one.emitters do
				emitter.Enabled = isOn and (index == 1 or not isLow)
				if isOn then
					emitter.Rate = rate
				end
			end
		end
	end
end

return Layers
