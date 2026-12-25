--!strict
-- Bedding: the blocks of the bed of a pen: its wood with the mattress, the blanket that waits open and the one
-- that covers a sleeper, in the colour of the plot (Config/Bed).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bed = require(ReplicatedStorage.Shared.Config.Bed)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local BlockParts = require(ReplicatedStorage.Shared.Infra.BlockParts)

local PLASTIC, NEON = Enum.Material.Plastic, Enum.Material.Neon
local WHITE = Color3.new(1, 1, 1)
-- A block smaller than this, in cubic studs, casts no shadow.
local SHADOW_VOLUME = 12
-- The steps of the blanket over a sleeper, as shares of its width, its height and its length: with three it
-- looks round and thick.
local STEPS: { Vector3 } = {
	Vector3.new(1, 0.55, 1),
	Vector3.new(0.84, 0.85, 0.94),
	Vector3.new(0.6, 1, 0.8),
}
table.freeze(STEPS)
-- The end of the mattress the feet are at: the blanket goes no further.
local FOOT = -5.4
-- How wide it lies over the mattress, and how far it hangs over its side: clear of the fence.
local SPREAD, HANG = 6.2, 2.7
local STAR = "Star"

local Bedding = {}

local function add(block: Bed.Cloth, owned: Color3, at: CFrame, parent: Instance)
	local part = BlockParts.make(block, PLASTIC)
	if block.Owned then
		part.Color = owned
	end
	if part.Material == PLASTIC then
		part.MaterialVariant = WorldConfig.StudVariant
	end
	local size = block.Size
	part.CastShadow = part.Material ~= NEON and size.X * size.Y * size.Z >= SHADOW_VOLUME
	part.CFrame = at * part.CFrame
	part.Parent = parent
end

-- A model of `blocks` at `at`, those that belong to the plot in `owned`, without a parent.
function Bedding.build(name: string, blocks: { Bed.Cloth }, owned: Color3, at: CFrame): Model
	local model = Instance.new("Model")
	model.Name = name
	for _, block in blocks do
		add(block, owned, at, model)
	end
	model.WorldPivot = at
	return model
end

-- The light of the moon on `bed`, whose middle is at `at`, off until somebody turns it on.
function Bedding.lamp(bed: Model, at: CFrame): PointLight
	local look = Bed.Lamp
	local holder = assert(bed:FindFirstChildWhichIsA("BasePart"), "Bedding: a bed without blocks")
	local spot = Instance.new("Attachment")
	spot.Name = "Lamp"
	spot.CFrame = holder.CFrame:ToObjectSpace(at * CFrame.new(look.At))
	local lamp = Instance.new("PointLight")
	lamp.Color = look.Color
	lamp.Range = look.Range
	lamp.Brightness = look.Brightness
	lamp.Shadows = false
	lamp.Enabled = false
	lamp.Parent = spot
	spot.Parent = holder
	return lamp
end

-- The box in `parent` that a tap on the bed at `at` hits, for nobody until it gets a distance; `onTap` hears it.
function Bedding.tap(parent: Instance, at: CFrame, onTap: () -> ()): ClickDetector
	local box = Instance.new("Part")
	box.Name = "Touch"
	box.Transparency = 1
	box.Anchored = true
	box.CanCollide = false
	box.CanTouch = false
	-- A tap finds it with a ray.
	box.CanQuery = true
	box.CastShadow = false
	box.Size = Bed.Size
	box.CFrame = at * CFrame.new(0, Bed.Top, 0)
	local detector = Instance.new("ClickDetector")
	detector.MaxActivationDistance = 0
	detector.MouseClick:Connect(function(_player: Player)
		onTap()
	end)
	detector.Parent = box
	box.Parent = parent
	return detector
end

-- A lump of the blanket over the back of who sleeps, from `tail` to `head` along it, in steps, with a white
-- hem.
local function lumps(size: Vector3, tail: number, head: number): { Bed.Cloth }
	local look = Bed.Cover
	local wide, tall = size.X + look.Loose, size.Y * look.Tall
	local blocks: { Bed.Cloth } = {}
	for _, step in STEPS do
		local up, across, long = tall * step.Y, wide * step.X, (head - tail) * step.Z
		table.insert(blocks, {
			Name = "Cover",
			Size = Vector3.new(long, up, across),
			Offset = Vector3.new(head - long / 2, Bed.Top + up / 2, 0),
			Color = WHITE,
			Owned = true,
		})
		table.insert(blocks, {
			Name = "CoverHem",
			Size = Vector3.new(look.Hem, up + 0.15, across + 0.15),
			Offset = Vector3.new(head + look.Hem / 2, Bed.Top + (up + 0.15) / 2, 0),
			Color = WHITE,
		})
	end
	return blocks
end

-- What of the blanket lies flat on the mattress up to `head`, and hangs over the side everybody sees.
local function spread(head: number): { Bed.Cloth }
	local long = head - FOOT
	local blocks: { Bed.Cloth } = {
		{
			Name = "Cover",
			Size = Vector3.new(long, 0.6, SPREAD),
			Offset = Vector3.new(FOOT + long / 2, Bed.Top + 0.1, 0),
			Color = WHITE,
			Owned = true,
		},
		{
			Name = "Cover",
			Size = Vector3.new(long, HANG, 0.5),
			Offset = Vector3.new(FOOT + long / 2, Bed.Top + 0.4 - HANG / 2, -SPREAD / 2),
			Color = WHITE,
			Owned = true,
		},
	}
	for _, block in Bed.Blanket do
		if block.Name == STAR and block.Offset.X + block.Size.X / 2 < head then
			table.insert(blocks, block)
		end
	end
	return blocks
end

-- The blanket over a sleeper that takes `size` in the bed at `at`, across, tall and long, and lies at `lying`.
function Bedding.cover(size: Vector3, owned: Color3, at: CFrame, lying: CFrame): Model
	local tail = math.max(FOOT, Bed.Snout - size.Z - Bed.Cover.Loose / 2)
	local head = Bed.Snout - size.Z * (1 - Bed.Cover.Share)
	local model = Bedding.build("Cover", lumps(size, tail, head), owned, lying)
	for _, block in spread(head) do
		add(block, owned, at, model)
	end
	return model
end

return Bedding
