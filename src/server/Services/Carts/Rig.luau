--!strict
-- Rig: the server's body of a cart, hitched to its owner by a rod as in trial D40 (decision D77).
-- Only Carts uses it. One invisible body is the whole assembly: each client draws the cart's look
-- over it (CartView) and the carried beasts on its slots (Carry/Follow). Server Authority
-- simulates it with the character, so it never gets a network owner (D40).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local CartsConfig = require(ReplicatedStorage.Shared.Config.Carts)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)

-- A cart in the world: its model, its one body with mass and the character it is hitched to.
export type Rig = { read model: Model, read body: BasePart, hitchedTo: Model? }

local TAG = "Cart"
local MODEL_NAME = "Cart"
local ROOT_HITCH = "CartHitch"
-- The skids of trial D40: slippery, so the character pulls the cart without effort.
local SKID_FRICTION = 0.08
local SKID_ELASTICITY = 0.1
-- Where the hitch sits on the character's root (trial D40): low and just behind it.
local ROOT_HITCH_AT = Vector3.new(0, -1.2, 0.6)
-- Where the body goes from the root: low enough for its skids to rest on the ground.
local BEHIND_DROP = -1.6
-- How high the hitch is on the front of the body.
local CART_HITCH_HEIGHT = 0.2
-- How far above the top of the body a carried beast's middle sits: half a beast's torso.
local SLOT_LIFT = 1
-- The beasts lie across the cart, so a slot takes their width and not their length.
local SLOT_TURN = CFrame.Angles(0, math.rad(90), 0)

local Rig = {}

local function lookOf(index: number): CartLooks.CartLook
	return assert(CartLooks.Looks[index], `Rig: Config/CartLooks has no look {index}`)
end

local function attach(name: string, at: CFrame, parent: Instance): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.CFrame = at
	attachment.Parent = parent
	return attachment
end

-- What a body of `size` is made of: as dense as it takes to weigh BodyMass, whatever its size. At
-- one density for all, the bigger carts of the later rebirths are too heavy to pull.
local function physicsOf(size: Vector3): PhysicalProperties
	local density = CartsConfig.BodyMass / (size.X * size.Y * size.Z)
	return PhysicalProperties.new(density, SKID_FRICTION, SKID_ELASTICITY, 1, 1)
end

local function makeBody(size: Vector3, slots: number): BasePart
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = size
	body.Transparency = 1
	body.CustomPhysicalProperties = physicsOf(size)
	body.CollisionGroup = CartsConfig.CollisionGroup
	-- The client's drawing is what players see: the body is not in the way of touches or rays.
	body.CanTouch = false
	body.CanQuery = false
	body.Anchored = true
	attach("Hitch", CFrame.new(0, CART_HITCH_HEIGHT, -size.Z / 2), body)
	local each = size.Z / slots
	for k = 1, slots do
		local along = -size.Z / 2 + (k - 0.5) * each
		attach(`Slot{k}`, CFrame.new(0, size.Y / 2 + SLOT_LIFT, along) * SLOT_TURN, body)
	end
	return body
end

-- Builds cart `index` of the player `ownerUserId` under `parent`: a model tagged `Cart` with the
-- attributes its clients read, and one anchored, invisible body in the group of the carts.
function Rig.build(index: number, ownerUserId: number, parent: Instance): Rig
	local row = assert(CartsConfig.Carts[index], `Rig: Config/Carts has no cart {index}`)
	local model = Instance.new("Model")
	model.Name = MODEL_NAME
	local body = makeBody(lookOf(index).Size, row.Slots)
	body.Parent = model
	model.PrimaryPart = body
	model:SetAttribute("OwnerUserId", ownerUserId)
	model:SetAttribute("Index", index)
	model:SetAttribute("Slots", row.Slots)
	model:SetAttribute("Mode", "parked")
	model:SetAttribute("Restless", false)
	model:SetAttribute("Awake", false)
	CollectionService:AddTag(model, TAG)
	model.Parent = parent
	return { model = model, body = body, hitchedTo = nil }
end

local function rootOf(character: Model): BasePart
	local root = character:FindFirstChild("HumanoidRootPart")
	assert(root and root:IsA("BasePart"), "Rig: the character has no HumanoidRootPart")
	return root
end

-- Takes the hitch off the character the cart was hitched to, if any.
local function unhitchCharacter(rig: Rig)
	local character = rig.hitchedTo
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local hitch = if root then root:FindFirstChild(ROOT_HITCH) else nil
	if hitch then
		hitch:Destroy()
	end
	rig.hitchedTo = nil
end

local function rodOf(rig: Rig): RodConstraint
	local found = rig.body:FindFirstChildWhichIsA("RodConstraint")
	if found then
		return found
	end
	local onCart = rig.body:FindFirstChild("Hitch")
	assert(onCart and onCart:IsA("Attachment"), "Rig: the body has no Hitch")
	local rod = Instance.new("RodConstraint")
	rod.Name = "Rod"
	rod.Length = CartsConfig.HitchLength
	rod.Attachment1 = onCart
	rod.Parent = rig.body
	return rod
end

-- Hitches the cart behind the root of `character`, unanchored, with a rod of HitchLength. The
-- body goes where the two hitches are HitchLength apart, facing where the character faces.
function Rig.hitch(rig: Rig, character: Model)
	local root = rootOf(character)
	if rig.hitchedTo ~= character then
		unhitchCharacter(rig)
	end
	local found = root:FindFirstChild(ROOT_HITCH)
	local onRoot = if found and found:IsA("Attachment")
		then found
		else attach(ROOT_HITCH, CFrame.new(ROOT_HITCH_AT), root)
	rodOf(rig).Attachment0 = onRoot
	local back = ROOT_HITCH_AT.Z + CartsConfig.HitchLength + rig.body.Size.Z / 2
	rig.body.CFrame = root.CFrame * CFrame.new(0, BEHIND_DROP, back)
	rig.body.AssemblyLinearVelocity = Vector3.zero
	rig.body.AssemblyAngularVelocity = Vector3.zero
	rig.body.Anchored = false
	rig.hitchedTo = character
end

-- Takes the rod off and anchors the cart at `at`.
function Rig.park(rig: Rig, at: CFrame)
	unhitchCharacter(rig)
	local rod = rig.body:FindFirstChildWhichIsA("RodConstraint")
	if rod then
		rod:Destroy()
	end
	rig.body.Anchored = true
	rig.body.CFrame = at
end

-- Puts the cart behind `character` again, after a teleport or a new character: the rod would
-- otherwise drag it across the map, or hang from a character that is gone.
function Rig.placeBehind(rig: Rig, character: Model)
	Rig.hitch(rig, character)
end

-- Shows on the model the mode of the cart and whether anything in it is restless or awake.
function Rig.setFlags(rig: Rig, mode: CartTypes.CartMode, restless: boolean, awake: boolean)
	rig.model:SetAttribute("Mode", mode)
	rig.model:SetAttribute("Restless", restless)
	rig.model:SetAttribute("Awake", awake)
end

-- Takes the cart out of the world, and the hitch off its character.
function Rig.destroy(rig: Rig)
	unhitchCharacter(rig)
	rig.model:Destroy()
end

return Rig
