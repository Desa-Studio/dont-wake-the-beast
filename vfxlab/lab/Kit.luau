--!strict
-- Kit: what every effect of the laboratory is made with: pieces, emitters, curves, and a clock that
-- can be stopped at any moment to look at it. A look is a table of functions of time: it makes its
-- instances once, in `build`, and only moves them in `step`.
local TweenService = game:GetService("TweenService")

export type Cue = { at: number, emitter: ParticleEmitter, count: number }
export type Stream = { from: number, to: number, rate: number, emitter: ParticleEmitter }

export type Look = {
	-- Seconds before the hit and after it.
	lead: number,
	seconds: number,
	-- What comes out at once, and what keeps coming.
	cues: { Cue },
	streams: { Stream },
	-- Shows itself at `t` seconds from the hit; `eye` is where the camera is.
	step: (t: number, eye: Vector3) -> (),
	-- Puts back what is not under its folder: the sky, the interface.
	reset: (() -> ())?,
}

export type Options = { at: CFrame, low: boolean }
export type Builder = (folder: Folder, options: Options) -> Look

local Kit = {}

local WHITE = Color3.new(1, 1, 1)

Kit.SQUARE = "rbxasset://textures/particles/SquareParticle.png"
Kit.SMOKE = "rbxasset://textures/particles/smoke_main.dds"
Kit.SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

-- Pale, body and deep of each mutation.
Kit.Colors = {
	Golden = {
		Color3.fromRGB(255, 244, 190),
		Color3.fromRGB(255, 200, 40),
		Color3.fromRGB(150, 84, 10),
	},
	Crystal = {
		Color3.fromRGB(232, 252, 255),
		Color3.fromRGB(120, 230, 255),
		Color3.fromRGB(24, 92, 150),
	},
	Shadow = {
		Color3.fromRGB(206, 160, 255),
		Color3.fromRGB(130, 60, 210),
		Color3.fromRGB(26, 10, 48),
	},
}

function Kit.out(x: number): number
	x = math.clamp(x, 0, 1)
	return 1 - (1 - x) ^ 3
end

function Kit.into(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x
end

-- How far `t` is between `from` and `to`, from 0 to 1.
function Kit.part(t: number, from: number, to: number): number
	return math.clamp((t - from) / (to - from), 0, 1)
end

function Kit.lerp(a: number, b: number, x: number): number
	return a + (b - a) * x
end

function Kit.back(x: number): number
	return TweenService:GetValue(
		math.clamp(x, 0, 1),
		Enum.EasingStyle.Back,
		Enum.EasingDirection.Out
	)
end

function Kit.sequence(...: number): NumberSequence
	local points, values = {}, { ... }
	for index, value in values do
		table.insert(points, NumberSequenceKeypoint.new((index - 1) / (#values - 1), value))
	end
	return NumberSequence.new(points)
end

function Kit.piece(folder: Instance, shape: Enum.PartType, color: Color3, low: boolean): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Material = if low then Enum.Material.SmoothPlastic else Enum.Material.Neon
	part.Color = color
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Size = Vector3.one * 0.05
	part.Parent = folder
	return part
end

-- An invisible box that emitters live in.
function Kit.host(folder: Instance, at: CFrame, size: Vector3): Part
	local part = Kit.piece(folder, Enum.PartType.Block, WHITE, true)
	part.Size = size
	part.CFrame = at
	return part
end

function Kit.emitter(host: BasePart, texture: string, look: { [string]: any }): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = texture
	emitter.LightInfluence = 0
	for name, value in look do
		(emitter :: any)[name] = value
	end
	emitter.Parent = host
	return emitter
end

-- A ring on the ground made of three uneven arcs. It is born small and fat, gets most of its size in the
-- first fifth of its life and ends by its arcs letting go one after another.
export type Ring = (done: number) -> ()

function Kit.ring(
	folder: Instance,
	at: CFrame,
	radius: number,
	width: number,
	color: Color3,
	turn: number
): Ring
	local anchor = Kit.host(folder, at, Vector3.one)
	local arcs = {}
	for index, share in { 0.38, 0.33, 0.27 } do
		local arc = Instance.new("CylinderHandleAdornment")
		arc.Adornee = anchor
		arc.Color3 = color
		arc.Height = 0.12
		arc.Visible = false
		arc.Parent = anchor
		table.insert(arcs, {
			arc = arc,
			share = share,
			letsGo = 0.38 + 0.12 * index,
			start = ({ 0, 0.39, 0.72 })[index],
		})
	end
	return function(done: number)
		local isOn = done > 0 and done < 1
		local grown = if done < 0.2
			then 0.3 + 0.55 * Kit.out(done / 0.2)
			else 0.85 + 0.15 * Kit.out((done - 0.2) / 0.8)
		local fat = if done < 0.12 then 1 else Kit.lerp(1, 0.18, Kit.out((done - 0.12) / 0.7))
		for _, one in arcs do
			local gone = Kit.part(done, one.letsGo, one.letsGo + 0.26)
			local arc = one.arc
			arc.Visible = isOn and gone < 1
			arc.Radius = radius * grown
			arc.InnerRadius = math.max(0.05, radius * grown - width * fat)
			arc.Angle = 360 * one.share * (1 - Kit.into(gone))
			arc.CFrame = CFrame.new(0, 0.2, 0)
				* CFrame.Angles(math.pi / 2, 0, 0)
				* CFrame.Angles(0, 0, math.rad(360 * one.start + turn * done))
		end
	end
end

-- A ring that shuts on the spot where something is about to land: it says where.
function Kit.closing(folder: Instance, at: CFrame, from: number, to: number, color: Color3): Ring
	local anchor = Kit.host(folder, at, Vector3.one)
	local arc = Instance.new("CylinderHandleAdornment")
	arc.Adornee = anchor
	arc.Color3 = color
	arc.Height = 0.12
	arc.CFrame = CFrame.new(0, 0.2, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	arc.Visible = false
	arc.Parent = anchor
	return function(done: number)
		arc.Visible = done > 0 and done < 1
		local radius = Kit.lerp(from, to, Kit.into(done))
		arc.Radius = radius
		arc.InnerRadius = math.max(0.05, radius - Kit.lerp(0.25, 0.9, done))
		arc.Transparency = 1 - Kit.out(done * 3)
	end
end

return Kit
