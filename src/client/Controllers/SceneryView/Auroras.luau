--!strict
-- Auroras: the curtains of light that wave over the stages Config/Scenery gives them: columns of blocks,
-- each of three that fade upwards, side by side from one end of the curtain to the other. SceneryView
-- says when they move; they are only in the world while someone is there to see them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Scenery)

type Curtain = { read parts: { BasePart }, read still: { CFrame }, read ahead: Vector3 }

-- The width and the depth of a column.
local WIDE, DEEP = 8, 3
-- The three blocks of a column: how much of its height each takes and how much it lets through.
local BLOCKS = {
	{ share = 0.22, through = 0.55 },
	{ share = 0.33, through = 0.74 },
	{ share = 0.45, through = 0.9 },
}
-- How far a column sways and rises, in studs, and how many seconds that takes.
local SWAY, RISE, SECONDS = 16, 9, 11

local Auroras = {}

local curtains: { [string]: { Curtain } } = {}
local folders: { [string]: Folder } = {}
local home: Instance? = nil
local shown: string? = nil

local function block(color: Color3, size: Vector3, through: number, parent: Instance): BasePart
	local part = Instance.new("Part")
	part.Name = "Light"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = through
	part.Size = size
	part.Parent = parent
	return part
end

local function build(aurora: Config.Aurora, parent: Instance): Curtain
	local line = aurora.To - aurora.From
	local ahead = Vector3.new(line.Z, 0, -line.X).Unit
	local count = math.floor(line.Magnitude / WIDE)
	local parts: { BasePart }, still: { CFrame } = {}, {}
	for index = 1, count do
		local along = (index - 0.5) / count
		-- Folds that roll from one end to the other, as a curtain has, and lower towards its ends.
		local uneven = 0.8 + 0.2 * math.sin(index * 0.42)
		local height = aurora.Height * uneven * (0.45 + 0.55 * math.sin(math.pi * along))
		local foot = aurora.From + line * along
		local up = 0
		for level, piece in BLOCKS do
			local tall = height * piece.share
			local color =
				aurora.Low:Lerp(aurora.High, math.clamp(along * 0.6 + (level - 1) * 0.3, 0, 1))
			table.insert(parts, block(color, Vector3.new(WIDE, tall, DEEP), piece.through, parent))
			local at = foot + Vector3.new(0, up + tall / 2, 0)
			table.insert(still, CFrame.lookAt(at, at + ahead))
			up += tall
		end
	end
	return { parts = parts, still = still, ahead = ahead }
end

-- Makes the curtains, which go under `parent` while they are seen.
function Auroras.build(parent: Instance)
	home, shown = parent, nil
	for stage, some in Config.Auroras do
		local folder = Instance.new("Folder")
		folder.Name = `{stage}Aurora`
		folders[stage], curtains[stage] = folder, {}
		for _, aurora in some do
			table.insert(curtains[stage], build(aurora, folder))
		end
	end
end

-- Draws those of `stage` as they are at `elapsed` seconds, and no other.
function Auroras.wave(stage: string?, elapsed: number)
	if stage ~= shown then
		for name, folder in folders do
			folder.Parent = if name == stage then home else nil
		end
		shown = stage
	end
	for _, curtain in if stage then curtains[stage] or {} else {} do
		local places = table.create(#curtain.still) :: { CFrame }
		for index, still in curtain.still do
			local turn = elapsed * 2 * math.pi / SECONDS + math.ceil(index / #BLOCKS) * 0.2
			local move = curtain.ahead * (SWAY * math.sin(turn))
				+ Vector3.new(0, RISE * math.sin(turn * 0.6), 0)
			places[index] = still + move
		end
		Workspace:BulkMoveTo(curtain.parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Forgets the curtains and takes them away.
function Auroras.clear()
	for _, folder in folders do
		folder:Destroy()
	end
	table.clear(folders)
	table.clear(curtains)
	shown = nil
end

return Auroras
