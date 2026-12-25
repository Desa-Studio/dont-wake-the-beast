--!strict
-- Edge: what crosses the map as the night falls and as it dawns: a strip on the ground and a veil that
-- stands on it, as wide as the map, one after the other along the way (Config/NightLooks). Both are made
-- once and only moved.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.NightLooks)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local Edge = {}

local home: Instance? = nil
local carrier: Part? = nil
local strip: Beam? = nil
local veil: Beam? = nil

-- Transparent at both ends and `least` in the middle.
local function soft(least: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, least),
		NumberSequenceKeypoint.new(1, 1),
	})
end

-- `least` at the ground and nothing at the top.
local function rising(least: number): NumberSequence
	return NumberSequence.new(least, 1)
end

-- The transparencies of each look, made once.
local THROUGH = {
	Dark = { strip = soft(Looks.Dark.Strip), veil = rising(Looks.Dark.Veil) },
	Dawn = { strip = soft(Looks.Dawn.Strip), veil = rising(Looks.Dawn.Veil) },
}
table.freeze(THROUGH)

-- A beam between two points of `part`, given with the way it goes, as wide as `wide` along X.
local function beamOf(part: Part, name: string, from: CFrame, to: CFrame, wide: number): Beam
	local first, last = Instance.new("Attachment"), Instance.new("Attachment")
	first.CFrame, last.CFrame = from, to
	first.Parent, last.Parent = part, part
	local beam = Instance.new("Beam")
	beam.Name = name
	beam.Attachment0, beam.Attachment1 = first, last
	beam.Width0, beam.Width1 = wide, wide
	beam.Segments = 8
	beam.FaceCamera = false
	beam.LightInfluence = 0
	beam.Parent = part
	return beam
end

-- Makes the edge, which goes under `parent` while it shows.
function Edge.build(parent: Instance)
	local part = Instance.new("Part")
	part.Name = "Edge"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one
	local wide = WorldLayout.rowWidth()
	-- A beam goes along the X of its attachments and is as wide as it says along their Y: across the map.
	local along = CFrame.fromMatrix(Vector3.zero, -Vector3.zAxis, Vector3.xAxis, -Vector3.yAxis)
	local up = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, Vector3.xAxis, -Vector3.zAxis)
	local half = Vector3.new(0, 0, Looks.Deep / 2)
	strip = beamOf(part, "Strip", along + half, along - half, wide)
	veil = beamOf(part, "Veil", up, up + Vector3.new(0, Looks.Tall, 0), wide)
	carrier, home = part, parent
end

-- Puts the edge at the share `along` of the map, from its plaza to its end, in the colours of the dawn or
-- of the dark; with nil it goes away.
function Edge.show(along: number?, isDawn: boolean)
	local part, flat, tall = carrier, strip, veil
	if part == nil or flat == nil or tall == nil then
		return
	end
	if along == nil then
		part.Parent = nil
		return
	end
	local stages = WorldLayout.stages()
	local far = stages.size.z / 2 - stages.center.z
	part.CFrame = CFrame.new(0, Looks.Lift, -along * far)
	if part.Parent == nil then
		local look = if isDawn then Looks.Dawn else Looks.Dark
		local through = if isDawn then THROUGH.Dawn else THROUGH.Dark
		flat.Color, tall.Color = look.Color, look.Color
		flat.LightEmission, tall.LightEmission = look.Glow, look.Glow
		flat.Transparency, tall.Transparency = through.strip, through.veil
		part.Parent = home
	end
end

-- Forgets the edge and takes it away.
function Edge.clear()
	if carrier then
		carrier:Destroy()
	end
	carrier, strip, veil, home = nil, nil, nil, nil
end

return Edge
