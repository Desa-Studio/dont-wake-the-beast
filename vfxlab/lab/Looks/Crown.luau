--!strict
-- Crown: an aura with a shape of its own, that is told without its color: a sun on the ground under a Golden,
-- shards of ice that float round a Crystal and a pool of dark under a Shadow. All of it is adornments on one
-- part that turns, so it takes one write per frame, keeps its color at night and stays in `Low`. One
-- emitter goes with it. Recipe 5.
local AuraGame = require(script.Parent.AuraGame)
local Kit = require(script.Parent.Parent.Kit)

type Name = "Golden" | "Crystal" | "Shadow"

local BODY = Vector3.new(5, 3, 7)
-- How far the shapes stand from the middle of the beast, and how fast the part turns, in degrees per second.
local REACH, TURN = 4.9, 22
local FLAT = CFrame.Angles(math.pi / 2, 0, 0)

local function ring(spot: Part, radius: number, band: number, color: Color3, clear: number)
	local made = Instance.new("CylinderHandleAdornment")
	made.Radius, made.InnerRadius, made.Height = radius, math.max(radius - band, 0), 0.14
	made.Color3, made.Transparency = color, clear
	made.CFrame = FLAT
	made.Adornee, made.Parent = spot, spot
	return made
end

-- A cone whose base is in the middle of `at` and whose tip looks along its -Z.
local function cone(spot: Part, at: CFrame, radius: number, height: number, color: Color3)
	local made = Instance.new("ConeHandleAdornment")
	made.Radius, made.Height, made.Color3 = radius, height, color
	made.CFrame = at
	made.Adornee, made.Parent = spot, spot
end

local SHAPES: { [Name]: (spot: Part, colors: { Color3 }) -> () } = {
	Golden = function(spot, colors)
		-- The dark one is what is seen on grass, which is as light as the gold.
		ring(spot, 4.9, 1.1, colors[3], 0).CFrame = CFrame.new(0, 0.12, 0) * FLAT
		ring(spot, 4.5, 0.4, colors[2], 0).CFrame = CFrame.new(0, 0.2, 0) * FLAT
		for index = 1, 12 do
			local around = CFrame.new(0, 0.2, 0) * CFrame.Angles(0, index * math.pi / 6, 0)
			local long = if index % 2 == 0 then 2.4 else 1.3
			local shade = if index % 2 == 0 then colors[3] else colors[2]
			cone(spot, around * CFrame.new(0, 0, -4.8), 0.6, long, shade)
		end
	end,
	Crystal = function(spot, colors)
		for index = 1, 5 do
			local turn = CFrame.Angles(0, index * math.pi * 2 / 5, 0)
			local up = if index % 2 == 0 then 3.6 else 2
			local size = if index % 2 == 0 then 0.8 else 1.15
			local at = turn * CFrame.new(0, up, -REACH) * CFrame.Angles(math.rad(-14), 0, 0)
			cone(spot, at * CFrame.Angles(math.pi / 2, 0, 0), 0.55 * size, 1.9 * size, colors[1])
			cone(spot, at * CFrame.Angles(-math.pi / 2, 0, 0), 0.55 * size, 1.1 * size, colors[3])
		end
	end,
	Shadow = function(spot, colors)
		ring(spot, 5.4, 5.4, colors[3], 0.25).CFrame = CFrame.new(0, 0.12, 0) * FLAT
		for index, share in { 0.3, 0.24, 0.2 } do
			local arc = ring(spot, 6.2 - index * 0.25, 0.4, colors[2], 0)
			arc.Angle = 360 * share
			arc.CFrame = CFrame.new(0, 0.2, 0) * CFrame.Angles(0, index * 2.2, 0) * FLAT
		end
	end,
}

-- With `withGame`, over the pillar and the specks the game has today, in place of the emitter of its own.
return function(name: Name, withGame: boolean?): Kit.Builder
	return function(folder: Folder, options: Kit.Options): Kit.Look
		local colors = Kit.Colors[name]
		local spot = Kit.host(folder, options.at, Vector3.one)
		SHAPES[name](spot, colors)
		local base = if withGame then AuraGame(name)(folder, options) else nil
		local streams: { Kit.Stream } = if base then base.streams else {}
		if not options.low and not base then
			local host = Kit.host(folder, options.at + Vector3.new(0, 1.8, 0), BODY)
			local isDark = name == "Shadow"
			local emitter = Kit.emitter(host, if isDark then Kit.SMOKE else Kit.SPARKLE, {
				Color = if isDark
					then ColorSequence.new(colors[2], colors[3])
					else ColorSequence.new(colors[1], colors[2]),
				Lifetime = NumberRange.new(0.8, 1.4),
				Size = if isDark then Kit.sequence(2.2, 1.6, 0) else Kit.sequence(0, 2.4, 0),
				Transparency = if isDark then Kit.sequence(1, 0.2, 0.4, 1) else Kit.sequence(0, 0),
				-- Tongues that go up, and not a cloud.
				Squash = NumberSequence.new(if isDark then -1.2 else 0),
				Orientation = if isDark
					then Enum.ParticleOrientation.VelocityParallel
					else Enum.ParticleOrientation.FacingCamera,
				Speed = if isDark then NumberRange.new(3, 5) else NumberRange.new(1.2),
				LightEmission = if isDark then 0 else 0.5,
				ZOffset = if isDark then 0.5 else 2.5,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				EmissionDirection = Enum.NormalId.Top,
			})
			streams[1] = { from = 0, to = 1e6, rate = if isDark then 9 else 4, emitter = emitter }
		end
		return {
			lead = 0,
			seconds = 6,
			cues = {},
			streams = streams,
			step = function(t: number, eye: Vector3)
				if base then
					base.step(t, eye)
				end
				-- In `Low`, which is also what who asked for less motion gets, it stands still.
				local clock = if options.low then 0 else t
				local float = 0.18 * math.sin(clock * math.pi * 2 / 3)
				local up = if name == "Crystal" then float else 0
				spot.CFrame = options.at
					* CFrame.new(0, up, 0)
					* CFrame.Angles(0, math.rad(TURN * clock), 0)
			end,
		}
	end
end
