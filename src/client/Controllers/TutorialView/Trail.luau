--!strict
-- Trail: the guide of the tutorial on the ground, from the player to the target: three beams, one
-- over another, that lie flat between two attachments of a part nobody sees. Made once.
local Assets = require(script.Parent.Parent.Parent.UI.Assets)
local Theme = require(script.Parent.Parent.Parent.UI.Theme)

local TRAIL = Theme.Guide.Trail
local NAME = "TutorialTrail"
-- How far over the one under it each beam is drawn, in studs towards the camera.
local LAYER = 0.05
-- Whole at the feet of the player, so that it shows when the way is behind the camera, it fades out
-- before the target.
local FADE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.1),
	NumberSequenceKeypoint.new(0.85, 0.1),
	NumberSequenceKeypoint.new(1, 1),
})

export type Handle = {
	-- Draws it between two points on the ground, or hides it when they are too close.
	read place: (from: Vector3, to: Vector3) -> (),
	read hide: () -> (),
	read destroy: () -> (),
}

local Trail = {}

local function beamOf(name: string, order: number, width: number, color: ColorSequence): Beam
	local beam = Instance.new("Beam")
	beam.Name = name
	beam.Color = color
	beam.Transparency = FADE
	beam.Width0 = width
	beam.Width1 = width
	-- Its own color whatever the light of the biome.
	beam.LightInfluence = 0
	beam.LightEmission = 0
	beam.ZOffset = order * LAYER
	beam.Enabled = false
	return beam
end

-- The part nobody sees and the two attachments the beams go between.
local function buildAnchor(): (Part, Attachment, Attachment)
	local anchor = Instance.new("Part")
	anchor.Name = NAME
	anchor.Size = Vector3.one
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CastShadow = false
	local from, to = Instance.new("Attachment"), Instance.new("Attachment")
	from.Name, to.Name = "From", "To"
	from.Parent, to.Parent = anchor, anchor
	return anchor, from, to
end

-- The three beams of the trail, from the one at the back to the one on top.
local function buildBeams(): { Beam }
	local studs = beamOf("Studs", 2, TRAIL.Width, ColorSequence.new(Theme.Colors.White))
	studs.Texture = Assets.Textures.Studs
	studs.TextureMode = Enum.TextureMode.Wrap
	studs.TextureLength = TRAIL.Studs
	studs.TextureSpeed = TRAIL.StudsSpeed
	return {
		beamOf("Edge", 0, TRAIL.Width + TRAIL.Edge, TRAIL.Outline),
		beamOf("Color", 1, TRAIL.Width, TRAIL.Color),
		studs,
	}
end

-- Makes the trail, hidden, under `parent`.
function Trail.new(parent: Instance): Handle
	local anchor, from, to = buildAnchor()
	local beams = buildBeams()
	for _, beam in beams do
		beam.Attachment0, beam.Attachment1 = from, to
		beam.Parent = anchor
	end
	anchor.Parent = parent

	local function setEnabled(enabled: boolean)
		for _, beam in beams do
			beam.Enabled = enabled
		end
	end
	return table.freeze({
		place = function(start: Vector3, target: Vector3)
			local way = Vector3.new(target.X - start.X, 0, target.Z - start.Z)
			local length = way.Magnitude - TRAIL.Start - TRAIL.Stop
			if length < TRAIL.Least then
				setEnabled(false)
				return
			end
			local direction = way.Unit
			local first = Vector3.new(start.X, TRAIL.Height, start.Z) + direction * TRAIL.Start
			-- A beam goes along the X of its attachments and is as wide as their Y says: sideways, it
			-- lies flat.
			local facing = CFrame.fromMatrix(first, direction, direction:Cross(Vector3.yAxis))
			from.WorldCFrame = facing
			to.WorldCFrame = facing + direction * length
			setEnabled(true)
		end,
		hide = function()
			setEnabled(false)
		end,
		destroy = function()
			anchor:Destroy()
		end,
	})
end

return Trail
