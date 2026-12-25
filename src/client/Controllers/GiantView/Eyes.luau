--!strict
-- Eyes: the eyes of the giant that wakes up (Config/GiantEyes), a cube on each one of its head: they
-- follow the curve of it, stand out of it less than half a cube, and what shuts them is the head itself.
-- They go up and down with its breath.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GiantEyes = require(ReplicatedStorage.Shared.Config.GiantEyes)
local GiantLooks = require(ReplicatedStorage.Shared.Config.GiantLooks)
local GiantEyeRules = require(ReplicatedStorage.Shared.Rules.GiantEyeRules)
local Blocks = require(script.Parent.Blocks)

type Role = GiantEyeRules.Role
-- One cube over the head: where it is at rest and what it shows now.
type Cube = { read part: Part, read cell: GiantEyeRules.Cell, read at: Vector3, role: Role? }
type Eye = {
	read look: GiantEyes.Eye,
	read holder: Model,
	read cubes: { Cube },
	read colors: { [string]: Color3 },
	-- What it was drawn with last: how open, looking where, how high and how stretched.
	open: number,
	glance: number,
	lift: number,
	rise: number,
}

local WHITE, DARK = Color3.fromRGB(255, 246, 222), Color3.fromRGB(38, 20, 12)
local SHINE = Color3.new(1, 1, 1)
-- Under how much it is taken for shut.
local SHUT = 0.03
-- How far a cube stands out of the head, in studs, and how much wider than a stud it is: it covers the
-- sides of the cube of the head, and those of its colors do not show through.
local OUT, WIDE = 0.3, 1.04
-- Neon shows a color lighter than it is: how much of it is taken away.
local DIM = 0.35
-- How many cubes it looks to each side, and how long that takes.
local GLANCE, GLANCE_SECONDS = 1.2, 5

local Eyes = {}

local home: Instance? = nil
local shown: string? = nil
local eyes: { Eye } = {}

local function build(name: string, look: GiantEyes.Eye): Eye
	local holder = Instance.new("Model")
	holder.Name = "GiantEye"
	local cubes: { Cube } = {}
	local isAlongX = look.Front.X ~= 0
	for _, cell in GiantEyeRules.cells(look) do
		local size = if isAlongX
			then Vector3.new(cell.deep, WIDE, WIDE)
			else Vector3.new(WIDE, WIDE, cell.deep)
		-- `Near` goes through the middle of a cube: its face is half a stud before it.
		local front = look.Near - cell.back + 0.5 + OUT - cell.deep / 2
		local across, up = look.Middle.X + cell.across, look.Middle.Y + cell.up
		local at = if isAlongX
			then Vector3.new(front * look.Front.X, up, across)
			else Vector3.new(across, up, front * look.Front.Z)
		table.insert(cubes, { part = Blocks.part("Cube", size, DARK, nil), cell = cell, at = at })
	end
	return {
		look = look,
		holder = holder,
		cubes = cubes,
		colors = {
			White = WHITE,
			Iris = GiantLooks.Faces[name].Iris:Lerp(Color3.new(), DIM),
			Slit = DARK,
			Glint = SHINE,
			Rim = DARK,
			Skin = look.Skin,
		},
		open = 0,
		glance = 0,
		-- Not placed yet.
		lift = math.huge,
		rise = 0,
	}
end

-- Makes the folder the eyes go in: `parent`.
function Eyes.mount(parent: Instance)
	home = parent
end

-- Takes the eyes away.
function Eyes.clear()
	for _, eye in eyes do
		for _, cube in eye.cubes do
			cube.part:Destroy()
		end
		eye.holder:Destroy()
	end
	table.clear(eyes)
	shown = nil
end

-- Gives each cube of `eye` what it shows now.
local function paint(eye: Eye, open: number, glance: number)
	eye.open, eye.glance = open, glance
	for _, cube in eye.cubes do
		local role = GiantEyeRules.roleOf(cube.cell, eye.look.Half, open, eye.look.Gaze + glance)
		if role == cube.role then
			continue
		end
		cube.role = role
		if role then
			cube.part.Name = role
			cube.part.Color = eye.colors[role]
			local isLit = role == "Iris" or role == "Glint"
			cube.part.Material = if isLit then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
		cube.part.Parent = if role then eye.holder else nil
	end
end

-- Puts `eye` where the head is: `lift` studs over its place at rest and `rise` taller, as a share.
local function place(eye: Eye, lift: number, rise: number)
	eye.lift, eye.rise = lift, rise
	for _, cube in eye.cubes do
		cube.part.CFrame = CFrame.new(cube.at + Vector3.new(0, lift + rise * cube.cell.up, 0))
	end
end

-- Draws the eyes of the giant `name`, `open` from 0 to 1, at `elapsed` seconds. `liftOf` gives how many
-- studs over its place at rest a piece of the map is at a height (SceneryView); without them its mesh is
-- out of sight and so are they. They are made one in each frame, and before they open.
function Eyes.show(
	name: string,
	open: number,
	elapsed: number,
	liftOf: (piece: string, height: number) -> number?
)
	local looks, piece = GiantEyes[name], GiantLooks.Faces[name].Pieces[1]
	local base = liftOf(piece, looks[1].Middle.Y)
	if home == nil or base == nil then
		Eyes.clear()
		return
	end
	if shown ~= name then
		Eyes.clear()
		shown = name
	end
	if #eyes < #looks then
		local eye = build(name, looks[#eyes + 1])
		table.insert(eyes, eye)
		eye.holder.Parent = home
	end
	local wide = if open < SHUT then 0 else math.min(1, open)
	local side = math.round(GLANCE * math.sin(elapsed * 2 * math.pi / GLANCE_SECONDS))
	for _, eye in eyes do
		-- By half cubes: nothing changes in between.
		local steps = eye.look.Half.Y * 2
		local step = math.ceil(wide * steps) / steps
		if step ~= eye.open or side ~= eye.glance then
			paint(eye, step, side)
		end
		local lift = liftOf(piece, eye.look.Middle.Y) or base
		local rise = (liftOf(piece, eye.look.Middle.Y + 1) or lift) - lift
		if wide > 0 and (math.abs(lift - eye.lift) > 0.01 or rise ~= eye.rise) then
			place(eye, lift, rise)
		end
	end
end

return Eyes
