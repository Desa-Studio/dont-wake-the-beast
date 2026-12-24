--!strict
-- Eyes: the eyes of the giant that wakes up (Config/GiantLooks), over the shut ones its mesh has painted:
-- blocks, as all of it. The upper lid does most of the way. They go up and down with its breath.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GiantLooks = require(ReplicatedStorage.Shared.Config.GiantLooks)
local World = require(ReplicatedStorage.Shared.Config.World)
local Blocks = require(script.Parent.Blocks)

-- One eye: where it is, and the parts that move.
type Eye = {
	read at: CFrame,
	read holder: Model,
	read iris: Part,
	read slit: Part,
	read glint: Part,
	read top: Part,
	read bottom: Part,
	read still: { { read part: Part, read out: number } },
}

local WHITE, DARK = Color3.fromRGB(255, 246, 222), Color3.fromRGB(38, 20, 12)
local SHINE = Color3.new(1, 1, 1)
-- How much of the eye the lids leave in sight wide open, and under how much it is taken for shut.
local WIDEST, SHUT = 0.9, 0.03
-- How deep the parts are, from the back to the lids, in studs.
local DEEP = 2
-- How far it looks to each side, as a share of its width, and how long that takes.
local GLANCE, GLANCE_SECONDS = 0.13, 5

local Eyes = {}

local home: Instance? = nil
local shown: string? = nil
local eyes: { Eye } = {}

local function build(face: GiantLooks.Face, eye: GiantLooks.Eye, parent: Instance): Eye
	local holder = Instance.new("Model")
	holder.Name = "GiantEye"
	local size = face.EyeSize
	local function slab(name: string, wide: number, tall: number, color: Color3): Part
		return Blocks.part(name, Vector3.new(wide, tall, DEEP), color, holder)
	end
	local rim, white =
		slab("Rim", size.X + 1.4, size.Y + 1.4, DARK), slab("White", size.X, size.Y, WHITE)
	local iris = slab("Iris", size.Y * 0.78, size.Y * 0.78, face.Iris)
	iris.Material = Enum.Material.Neon
	local slit = slab("Slit", size.Y * 0.2, size.Y * 0.66, DARK)
	local glint = slab("Glint", size.Y * 0.18, size.Y * 0.18, SHINE)
	glint.Material = Enum.Material.Neon
	local top, bottom =
		slab("LidTop", size.X + 2, 1, face.Lid), slab("LidBottom", size.X + 2, 1, face.Lid)
	for _, lid in { top, bottom } do
		lid.Material = Enum.Material.Plastic
		lid.MaterialVariant = World.StudVariant
	end
	holder.Parent = parent
	return {
		at = CFrame.lookAt(eye.At, eye.At + eye.Look),
		holder = holder,
		iris = iris,
		slit = slit,
		glint = glint,
		top = top,
		bottom = bottom,
		still = { { part = rim, out = -0.5 }, { part = white, out = 0 } },
	}
end

-- Makes the folder the eyes go in: `parent`.
function Eyes.mount(parent: Instance)
	home = parent
end

-- Takes the eyes away.
function Eyes.clear()
	for _, eye in eyes do
		eye.holder:Destroy()
	end
	table.clear(eyes)
	shown = nil
end

-- Draws the eyes of the giant `name`, `open` from 0 to 1 and `rise` taller than at rest, at `elapsed`
-- seconds; without a rise its mesh is out of sight and so are they.
function Eyes.show(name: string, open: number, rise: number?, elapsed: number)
	local parent = home
	if parent == nil or rise == nil or open < SHUT then
		Eyes.clear()
		return
	end
	local face = GiantLooks.Faces[name]
	if shown ~= name then
		Eyes.clear()
		shown = name
		for _, eye in face.Eyes do
			table.insert(eyes, build(face, eye, parent))
		end
	end
	local size = face.EyeSize
	local lidded = size.Y + 1.6
	local covered = 1 - math.min(1, open) * WIDEST
	local topTall, bottomTall = lidded * covered * 0.7, lidded * covered * 0.34
	local side = size.X * GLANCE * math.sin(elapsed * 2 * math.pi / GLANCE_SECONDS)
	for _, eye in eyes do
		local at = eye.at + Vector3.new(0, eye.at.Position.Y * rise, 0)
		for _, still in eye.still do
			still.part.CFrame = at * CFrame.new(0, 0, -still.out)
		end
		eye.iris.CFrame = at * CFrame.new(side, 0, -0.35)
		eye.slit.CFrame = at * CFrame.new(side, 0, -0.6)
		eye.glint.CFrame = at * CFrame.new(side - size.Y * 0.2, size.Y * 0.2, -0.8)
		eye.top.Size = Vector3.new(size.X + 2, topTall, DEEP)
		eye.top.CFrame = at * CFrame.new(0, (lidded - topTall) / 2, -1.2)
		eye.bottom.Size = Vector3.new(size.X + 2, bottomTall, DEEP)
		eye.bottom.CFrame = at * CFrame.new(0, -(lidded - bottomTall) / 2, -1.1)
	end
end

return Eyes
