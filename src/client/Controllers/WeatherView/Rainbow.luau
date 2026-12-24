--!strict
-- Rainbow: the bow over the end of a stage while it rains in the sun (Config/WeatherLooks.Rainbow): one
-- curved beam for each colour, made once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.WeatherLooks)

local LOOK = Config.Rainbow
-- The steps from nothing to the whole bow: a sequence for each, so that none is made while it shows.
local STEPS = 20
-- A curve of four points gets to three quarters of the height of its middle two.
local CURVE = 4 / 3

local Rainbow = {}

local beams: { Beam } = {}
local fades: { NumberSequence } = {}
local shown = 0

for step = 1, STEPS do
	local least = 1 - (1 - LOOK.Through) * step / STEPS
	-- Its feet go out before they touch the ground.
	table.insert(
		fades,
		NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.22, least),
			NumberSequenceKeypoint.new(0.78, least),
			NumberSequenceKeypoint.new(1, 1),
		})
	)
end

local function foot(at: Vector3, up: Vector3, parent: Instance): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Parent = parent
	attachment.WorldCFrame = CFrame.fromMatrix(at, up, Vector3.new(-up.Y, 0, 0))
	return attachment
end

-- Makes the bow under `parent`, which owns it, out of sight.
function Rainbow.build(parent: Instance)
	table.clear(beams)
	shown = 0
	local home = Instance.new("Part")
	home.Name = "Rainbow"
	home.Anchored = true
	home.CanCollide, home.CanTouch, home.CanQuery, home.CastShadow = false, false, false, false
	home.Transparency = 1
	home.Size = Vector3.one
	home.Position = LOOK.Middle
	home.Parent = parent
	for index, color in LOOK.Colors do
		local inside = (index - 1) * LOOK.Band
		local side = Vector3.new(LOOK.Radius - inside, 0, 0)
		local beam = Instance.new("Beam")
		beam.Enabled = false
		-- The curve leaves the first foot along its X axis and comes to the second against it.
		beam.Attachment0 = foot(LOOK.Middle - side, Vector3.yAxis, home)
		beam.Attachment1 = foot(LOOK.Middle + side, -Vector3.yAxis, home)
		beam.CurveSize0 = (LOOK.Height - inside) * CURVE
		beam.CurveSize1 = (LOOK.Height - inside) * CURVE
		beam.Width0, beam.Width1 = LOOK.Band, LOOK.Band
		beam.Segments = 40
		beam.FaceCamera = true
		beam.Color = ColorSequence.new(color)
		beam.LightEmission = 0.35
		beam.LightInfluence = 0
		beam.Parent = home
		table.insert(beams, beam)
	end
end

-- Shows `share` of the bow, from 0 to 1.
function Rainbow.show(share: number)
	local step = math.round(share * STEPS)
	if step == shown then
		return
	end
	shown = step
	for _, beam in beams do
		beam.Enabled = step > 0
		if step > 0 then
			beam.Transparency = fades[step]
		end
	end
end

return Rainbow
