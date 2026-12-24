--!strict
-- Eyes: the eyes of the giant that wakes up (Config/GiantLooks), over the shut ones its mesh has painted:
-- blocks, as all of it. The eye itself grows and shrinks between two thin lids, so that nothing is left
-- of it once it shuts. They go up and down with its breath.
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
	read rim: Part,
	read white: Part,
}

local WHITE, DARK = Color3.fromRGB(255, 246, 222), Color3.fromRGB(38, 20, 12)
local SHINE = Color3.new(1, 1, 1)
-- Under how much it is taken for shut, and from how much the lids are as thick as they get.
local SHUT, LIDDED = 0.03, 0.15
-- How thick the lids are, in studs, and how much thicker the upper one is for each stud that is shut.
local TOP, BOTTOM, HEAVY = 1.6, 1.1, 0.25
-- Neon shows a color lighter than it is: how much of it is taken away.
local DIM = 0.35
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
	iris.Color = face.Iris:Lerp(Color3.new(), DIM)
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
		rim = rim,
		white = white,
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

-- Puts `part`, `wide` and `tall` studs, `x` and `y` from the middle `at` of the eye and `out` of the face.
local function lay(
	part: Part,
	at: CFrame,
	wide: number,
	tall: number,
	x: number,
	y: number,
	out: number
)
	part.Size = Vector3.new(wide, tall, DEEP)
	part.CFrame = at * CFrame.new(x, y, -out)
end

local function draw(eye: Eye, size: Vector2, open: number, lift: number, elapsed: number)
	local tall = size.Y * math.min(1, open)
	-- The upper lid does most of the way.
	local at = eye.at + Vector3.new(0, lift - (size.Y - tall) * 0.15, 0)
	local side = size.X * GLANCE * math.sin(elapsed * 2 * math.pi / GLANCE_SECONDS)
	local thick = math.min(1, open / LIDDED)
	local top, bottom = (TOP + (size.Y - tall) * HEAVY) * thick, BOTTOM * thick
	lay(eye.rim, at, size.X + 1.4, tall + 1, 0, 0, -0.5)
	lay(eye.white, at, size.X, tall, 0, 0, 0)
	lay(eye.iris, at, size.Y * 0.78, math.min(size.Y * 0.78, tall), side, 0, 0.35)
	lay(eye.slit, at, size.Y * 0.2, math.min(size.Y * 0.66, tall), side, 0, 0.6)
	local spark = size.Y * 0.18 * math.clamp(open * 2 - 0.6, 0.02, 1)
	lay(eye.glint, at, spark, spark, side - size.Y * 0.2, tall * 0.22, 0.8)
	lay(eye.top, at, size.X + 2, top, 0, (tall + top) / 2 - 0.2, 1.2)
	lay(eye.bottom, at, size.X + 2, bottom, 0, 0.2 - (tall + bottom) / 2, 1.1)
end

-- Draws the eyes of the giant `name`, `open` from 0 to 1 and `lift` studs over their place at rest, at
-- `elapsed` seconds; without a lift its mesh is out of sight and so are they.
function Eyes.show(name: string, open: number, lift: number?, elapsed: number)
	local parent = home
	if parent == nil or lift == nil or open < SHUT then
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
	for _, eye in eyes do
		draw(eye, face.EyeSize, open, lift, elapsed)
	end
end

return Eyes
