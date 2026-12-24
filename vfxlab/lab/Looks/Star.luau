--!strict
-- Star: a star crosses the sky and falls on a sleeping beast. Recipe 4. Both ends of its tail come from the
-- clock, so a slow phone draws the same line; farther than 400 studs it is drawn at 400, just as big on screen.
local Kit = require(script.Parent.Parent.Kit)
local column = require(script.Parent.Column)

local FLIGHT, TAIL, FARTHEST = 6, 1.6, 400

return function(folder: Folder, options: Kit.Options): Kit.Look
	local colors, low = Kit.Colors.Golden, options.low
	local ground = options.at.Position + Vector3.new(0, 2, 0)
	local from = ground + Vector3.new(-420, 300, -260)
	local bend = ground + Vector3.new(-150, 260, -80)
	local ball = Kit.piece(folder, Enum.PartType.Ball, colors[1], low)
	local pop = Kit.piece(folder, Enum.PartType.Ball, colors[1], low)
	pop.Position = ground
	local host = Kit.host(folder, CFrame.identity, Vector3.one)
	local head, tail = Instance.new("Attachment"), Instance.new("Attachment")
	head.Parent, tail.Parent = host, host
	local function ribbon(color: Color3, tip: Color3, clear: number): Beam
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = head, tail
		beam.FaceCamera = true
		beam.LightEmission = if low then 0 else 0.4
		beam.Color = ColorSequence.new(color, tip)
		beam.Brightness = 2
		beam.Transparency = NumberSequence.new(clear, 1)
		beam.Enabled = false
		beam.Parent = host
		return beam
	end
	local wide, thin = ribbon(colors[2], colors[2], 0.15), ribbon(colors[1], colors[2], 0)
	local closing = Kit.closing(folder, options.at, 16, 3, colors[2])
	local ring = Kit.ring(folder, options.at, 14, 1.8, colors[2], 70)
	local show = column(folder, options.at, colors, low, 1.5)
	local burst = Kit.host(folder, options.at + Vector3.new(0, 2, 0), Vector3.new(3, 1, 3))
	local sparks = Kit.emitter(burst, Kit.SPARKLE, {
		Color = ColorSequence.new(colors[1], colors[2]),
		Lifetime = NumberRange.new(0.5, 1),
		Size = Kit.sequence(1.8, 1.2, 0),
		Speed = NumberRange.new(30, 55),
		SpreadAngle = Vector2.new(80, 80),
		Drag = 3,
		Acceleration = Vector3.new(0, -24, 0),
		LightEmission = 0.4,
	})
	local function along(t: number): Vector3
		local way = Kit.part(t, -FLIGHT, 0) ^ 1.6
		return from:Lerp(bend, way):Lerp(bend:Lerp(ground, way), way)
	end
	local function seen(place: Vector3, eye: Vector3): (Vector3, number)
		local far = (place - eye).Magnitude
		local share = math.min(1, FARTHEST / far)
		return eye + (place - eye) * share, share
	end
	return {
		lead = FLIGHT,
		seconds = 2.2,
		cues = if low then {} else { { at = 0.03, emitter = sparks, count = 24 } },
		streams = {},
		step = function(t: number, eye: Vector3)
			local isFlying = t < 0
			local place, share = seen(along(t), eye)
			local behind, behindShare = seen(along(t - TAIL), eye)
			ball.Transparency = if isFlying then 0 else 1
			ball.Size = Vector3.one * 10 * share
			ball.Position = place
			head.WorldPosition, tail.WorldPosition = place, behind
			wide.Enabled, thin.Enabled = isFlying, isFlying
			wide.Width0, wide.Width1 = 18 * share, 1.5 * behindShare
			thin.Width0, thin.Width1 = 8 * share, 0
			closing(Kit.part(t, -1.2, 0))
			ring((t - 0.03) / 0.7)
			show(if t < 0.2 then -1 else t - 0.2, eye)
			local grow = Kit.out(t / 0.1)
			local fade = Kit.part(t, 0.1, 0.3)
			pop.Transparency = if t < 0 or fade >= 1 then 1 else Kit.lerp(0.1, 1, fade)
			pop.Size = Vector3.one * Kit.lerp(2, 9, grow) * (1 + 0.15 * fade)
		end,
	}
end
