--!strict
-- Outfit: the pajamas on one character, on this client alone (spec 012, AL). The clothes are the flat ones of
-- Roblox, which fit any body; the cap and the slippers are welded to its head and its feet, each of their size,
-- and one that does not fit is left out. What the avatar wears over its clothes is only hidden, and everything is
-- as it was once they are off.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Pajamas)
local PajamasRules = require(ReplicatedStorage.Shared.Rules.PajamasRules)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

-- By the name of each piece of Config/Pajamas; one that has not come is not there.
export type Templates = { [string]: BasePart }

-- What was changed in something of the avatar, to put it back.
type Change = { read item: Instance, read property: string, read was: unknown }

export type Worn = {
	read character: Instance,
	read templates: Templates,
	read trove: Packages.Trove,
	read changes: { Change },
	-- The pieces there are, by name, and the clothes the avatar had none of.
	read pieces: { [string]: BasePart },
	read clothes: { [string]: Clothing },
	-- Whether something came to the character since it was last dressed, and how many times it waited for hair.
	isStale: boolean,
	waits: number,
	-- The head, the tail of the cap and how it hangs.
	tail: Tail?,
}

export type Tail = {
	read head: BasePart,
	read weld: Weld,
	-- From the head to the hinge, and from there to the middle of the tail.
	read hinge: CFrame,
	read rest: CFrame,
	swing: PajamasRules.Swing,
	last: Vector3?,
}

local CAP, TAIL = "PajamaCap", "PajamaTail"
-- Each slipper with the foot it goes on, in an R15 body and in an R6 one.
local FEET: { [string]: { string } } = {
	PajamaLeft = { "LeftFoot", "Left Leg" },
	PajamaRight = { "RightFoot", "Right Leg" },
}
table.freeze(FEET)
-- What goes over the clothes. The rest of the avatar shows.
local HIDDEN: { [Enum.AccessoryType]: true } = {
	[Enum.AccessoryType.TShirt] = true,
	[Enum.AccessoryType.Shirt] = true,
	[Enum.AccessoryType.Pants] = true,
	[Enum.AccessoryType.Jacket] = true,
	[Enum.AccessoryType.Sweater] = true,
	[Enum.AccessoryType.Shorts] = true,
	[Enum.AccessoryType.DressSkirt] = true,
}
table.freeze(HIDDEN)
-- What goes where a piece does: it stays while that piece is not on.
local REPLACED: { [Enum.AccessoryType]: string } = {
	[Enum.AccessoryType.Hat] = CAP,
	[Enum.AccessoryType.LeftShoe] = "PajamaLeft",
	[Enum.AccessoryType.RightShoe] = "PajamaRight",
}
table.freeze(REPLACED)
-- What the clothes cover whole. The surface of a mesh goes over them, so there it is taken off.
local CLOTHED = {
	"UpperTorso",
	"LowerTorso",
	"LeftUpperArm",
	"LeftLowerArm",
	"RightUpperArm",
	"RightLowerArm",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"RightUpperLeg",
	"RightLowerLeg",
}
table.freeze(CLOTHED)
-- What an accessory shows besides its parts, but for lights.
local GLOWS: { [string]: true } = {
	WrapLayer = true,
	ParticleEmitter = true,
	Fire = true,
	Smoke = true,
	Sparkles = true,
	Beam = true,
	Trail = true,
}
table.freeze(GLOWS)
-- An R6 head is a block with a round mesh over it, this many times as tall.
local ROUND_HEAD = 1.25
-- Hair farther than this from its head has not been put on it yet.
local HAIR_REACH = 4
-- In studs per second: what the tail takes for a jump from one place to another.
local FASTEST = 150
-- How many looks the cap waits for hair that is not on the head: some avatars wear it far from it.
local WAITS = 20

local Outfit = {}

-- Puts `value` in `property` of `item`, and notes what it had.
local function change(worn: Worn, item: Instance, property: string, value: unknown)
	-- Reason: `property` is one of the literals below, that `item` has.
	local fields = item :: any
	if fields[property] ~= value then
		table.insert(worn.changes, { item = item, property = property, was = fields[property] })
		fields[property] = value
	end
end

local function isCovered(worn: Worn, kind: Enum.AccessoryType): boolean
	local piece = REPLACED[kind]
	return HIDDEN[kind] == true or (piece ~= nil and worn.pieces[piece] ~= nil)
end

local function hide(worn: Worn, accessory: Accessory)
	for _, item in accessory:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			change(worn, item, "Transparency", 1)
		elseif item:IsA("Light") or GLOWS[item.ClassName] then
			change(worn, item, "Enabled", false)
		end
	end
end

-- Has the clothes of `class` be ours: the avatar's own, or new ones while it has none.
local function clothe(worn: Worn, class: "Shirt" | "Pants", property: string, template: string)
	local made, own = worn.clothes[class], nil :: Instance?
	for _, item in worn.character:GetChildren() do
		if item.ClassName == class and item ~= made then
			own = item
			change(worn, item, property, template)
		end
	end
	if own and made then
		worn.clothes[class] = nil
		made:Destroy()
	elseif own == nil and made == nil then
		-- Reason: both classes are Clothing, with the property of their name.
		local clothes = Instance.new(class) :: any
		clothes[property] = template
		clothes.Parent = worn.character
		worn.clothes[class] = clothes
	end
end

-- Has the clothes show on a body with surfaces of its own.
local function bare(worn: Worn)
	for _, name in CLOTHED do
		local part = worn.character:FindFirstChild(name)
		local surface = if part then part:FindFirstChildOfClass("SurfaceAppearance") else nil
		if surface then
			change(worn, surface, "Parent", nil)
		end
	end
end

-- The part `name` of the body, or nil without it or when it does not show: a cap would float over it.
local function partOf(character: Instance, name: string): BasePart?
	local found = character:FindFirstChild(name)
	return if found and found:IsA("BasePart") and found.Transparency < 1 then found else nil
end

local function headSize(head: BasePart): Vector3
	return if head:IsA("MeshPart") or head:FindFirstChildOfClass("SpecialMesh") == nil
		then head.Size
		else Vector3.one * ROUND_HEAD * head.Size.Y
end

-- What each hair of `character` takes up around `head`, and whether some is still on its way.
local function hairOf(character: Instance, head: BasePart): ({ PajamasRules.Box }, boolean)
	local boxes: { PajamasRules.Box } = {}
	local isComing = false
	for _, item in character:GetChildren() do
		if not item:IsA("Accessory") or item.AccessoryType ~= Enum.AccessoryType.Hair then
			continue
		end
		local handle = item:FindFirstChild("Handle")
		-- The size of a part under a mesh of its own says nothing of what shows.
		if handle == nil or not handle:IsA("MeshPart") then
			continue
		end
		local middle = head.CFrame:PointToObjectSpace(handle.Position)
		if middle.Magnitude > HAIR_REACH then
			isComing = true
		else
			table.insert(boxes, { middle = middle, size = handle.Size })
		end
	end
	return boxes, isComing
end

-- Puts the piece `name`, a copy of `template` the first time, on `limb`, of that size and `at` from its middle.
-- Returns what holds it.
local function place(
	worn: Worn,
	name: string,
	template: BasePart,
	limb: BasePart,
	fit: { read size: Vector3, read at: CFrame }
): Weld
	local piece = worn.pieces[name]
	if piece == nil then
		piece = template:Clone()
		-- In first person Roblox hides the body from its own player: a new piece is as its limb is.
		piece.LocalTransparencyModifier = limb.LocalTransparencyModifier
	end
	local weld = piece:FindFirstChildOfClass("Weld") or Instance.new("Weld")
	piece.Name = name
	piece.Size = fit.size
	piece.CFrame = limb.CFrame * fit.at
	weld.Part0, weld.Part1, weld.C0 = limb, piece, fit.at
	weld.Parent = piece
	piece.Parent = worn.character
	worn.pieces[name] = piece
	return weld
end

-- Puts the cap on, with its tail; returns whether the hair was all there.
local function putCap(worn: Worn): boolean
	local head = partOf(worn.character, "Head")
	local capMesh, tailMesh = worn.templates.Cap, worn.templates.Tail
	if head == nil or capMesh == nil or tailMesh == nil then
		return true
	end
	local hair, isComing = hairOf(worn.character, head)
	local fit = PajamasRules.cap(headSize(head), hair)
	if fit == nil then
		return true
	end
	local scale, base = fit.scale, CFrame.new(0, fit.up, 0)
	local cap, tail = Config.Pieces.Cap, Config.Pieces.Tail
	place(worn, CAP, capMesh, head, {
		size = cap.Size * scale,
		at = base * CFrame.new(cap.Middle * scale),
	})
	local hinge = base * CFrame.new(Config.Hinge * scale)
	local rest = CFrame.new((tail.Middle - Config.Hinge) * scale)
	local weld = place(worn, TAIL, tailMesh, head, {
		size = tail.Size * scale,
		at = hinge * rest,
	})
	-- It goes on as it swung.
	local before = worn.tail
	worn.tail = {
		head = head,
		weld = weld,
		hinge = hinge,
		rest = rest,
		swing = if before then before.swing else PajamasRules.STILL,
		last = if before then before.last else nil,
	}
	return not isComing
end

local function putSlippers(worn: Worn)
	local slipper, mesh = Config.Pieces.Slipper, worn.templates.Slipper
	if mesh == nil then
		return
	end
	for name, feet in FEET do
		local foot = partOf(worn.character, feet[1]) or partOf(worn.character, feet[2])
		local scale = if foot then PajamasRules.slipper(foot.Size) else nil
		if foot and scale then
			local sole = CFrame.new(0, -foot.Size.Y / 2, 0)
			place(worn, name, mesh, foot, {
				size = slipper.Size * scale,
				at = sole * CFrame.new(slipper.Middle * scale),
			})
		end
	end
end

-- Dresses `worn` in all that is there now: what the avatar wears comes piece by piece.
function Outfit.refresh(worn: Worn)
	clothe(worn, "Shirt", "ShirtTemplate", Config.Shirt)
	clothe(worn, "Pants", "PantsTemplate", Config.Pants)
	bare(worn)
	putSlippers(worn)
	worn.isStale = not putCap(worn) and worn.waits < WAITS
	worn.waits += 1
	for _, item in worn.character:GetChildren() do
		if item:IsA("Accessory") and isCovered(worn, item.AccessoryType) then
			hide(worn, item)
		elseif item:IsA("ShirtGraphic") then
			change(worn, item, "Graphic", "")
		end
	end
end

-- Puts the pajamas made of `templates` on `character`.
function Outfit.wear(character: Instance, templates: Templates): Worn
	local worn: Worn = {
		character = character,
		templates = templates,
		trove = Trove.new(),
		changes = {},
		pieces = {},
		clothes = {},
		isStale = false,
		waits = 0,
		tail = nil,
	}
	Outfit.refresh(worn)
	worn.trove:Connect(character.DescendantAdded, function()
		worn.isStale = true
	end)
	return worn
end

-- Takes them off, and puts back all that the avatar had.
function Outfit.takeOff(worn: Worn)
	worn.trove:Destroy()
	for _, piece in worn.pieces do
		piece:Destroy()
	end
	for _, clothes in worn.clothes do
		clothes:Destroy()
	end
	for index = #worn.changes, 1, -1 do
		local made = worn.changes[index]
		-- Reason: `change` read this same property of it.
		local fields = made.item :: any
		fields[made.property] = made.was
	end
end

-- Swings the tail of the cap after its head, `seconds` later.
function Outfit.step(worn: Worn, seconds: number)
	local tail = worn.tail
	if tail == nil or seconds <= 0 then
		return
	end
	local at = tail.head.CFrame
	local moved = if tail.last then (at.Position - tail.last) / seconds else Vector3.zero
	tail.last = at.Position
	-- Faster than this somebody was put there, and did not walk.
	local velocity = if moved.Magnitude > FASTEST
		then Vector3.zero
		else at:VectorToObjectSpace(moved)
	local swing = PajamasRules.swing(tail.swing, velocity, seconds)
	tail.swing = swing
	tail.weld.C0 = tail.hinge * CFrame.Angles(swing.pitch, 0, swing.roll) * tail.rest
end

return Outfit
