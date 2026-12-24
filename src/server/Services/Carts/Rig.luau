--!strict
-- Rig: the server's body of a cart, hitched to its owner (decision D77) by a stiff tongue: the cart turns
-- round the hitch of the owner, always facing it, and a servo swings it to the back of whoever turns.
-- With the rod of trial D40 it folded on itself and its owner walked through it (spec 007, J2).
-- Only Carts uses it. One invisible body on two skids is the whole assembly: each client draws the look
-- over it (CartView) and the carried beasts on its slots (Carry/Follow). Server Authority
-- simulates it with the character, so it never gets a network owner (D40).
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local CartsConfig = require(ReplicatedStorage.Shared.Config.Carts)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local CartRoom = require(ReplicatedStorage.Shared.Rules.CartRoom)
local CartSeats = require(ReplicatedStorage.Shared.Rules.CartSeats)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)

-- A cart in the world: its model, its one body with mass and the character it is hitched to.
export type Rig = { read model: Model, read body: BasePart, hitchedTo: Model? }

local TAG = "Cart"
local MODEL_NAME = "Cart"
local ROOT_HITCH = "CartHitch"
local TONGUE = "Tongue"
-- What turns the axis of an attachment up.
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
-- The skids of trial D40: slippery, so the character pulls the cart without effort.
local SKID_FRICTION = 0.08
local SKID_ELASTICITY = 0.1
-- How far under the body its skids reach, in studs: deeper than a cart sinks into the ground at rest
-- (0.014) and too little to see it float.
local SKID_DROP = 0.05
-- Where the hitch sits on the character's root (trial D40): low and just behind it.
local ROOT_HITCH_AT = Vector3.new(0, -1.2, 0.6)
-- Where the body goes from the root: low enough for its skids to rest on the ground.
local BEHIND_DROP = -1.6
-- How high the hitch is on the front of the body.
local CART_HITCH_HEIGHT = 0.2
-- Every ground of the map has its top at 0: what a cart rests on ends under this height, and what is
-- in its way does not.
local GROUND_LIMIT = 0.05
-- What stands farther than this from the owner, in studs, is out of reach of any cart.
local REACH = 24
local SLOT_TURN = CFrame.Angles(0, math.rad(CartLooks.SeatTurn), 0)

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

-- What `body` rests on: a round skid across each end. The flat front of a box catches on the seam of
-- two pieces of ground, even at the same height, and holds a slow owner there (R005-T019).
local function addSkids(body: BasePart)
	local size = body.Size
	local radius = size.Y / 2 + SKID_DROP
	for _, side in { -1, 1 } do
		local skid = Instance.new("Part")
		skid.Name = "Skid"
		skid.Shape = Enum.PartType.Cylinder
		skid.Size = Vector3.new(size.X, radius * 2, radius * 2)
		skid.Transparency = 1
		skid.Massless = true
		skid.CustomPhysicalProperties = body.CustomPhysicalProperties
		skid.CollisionGroup = body.CollisionGroup
		skid.CanTouch = false
		skid.CanQuery = false
		-- A Weld and not a WeldConstraint: it says where the skid goes, whenever the cart enters the world.
		local weld = Instance.new("Weld")
		weld.C0 = CFrame.new(0, 0, side * (size.Z / 2 - radius))
		weld.Part0 = body
		weld.Part1 = skid
		skid.CFrame = body.CFrame * weld.C0
		weld.Parent = skid
		skid.Parent = body
	end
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
	addSkids(body)
	attach("Hitch", CFrame.new(0, CART_HITCH_HEIGHT, -size.Z / 2), body)
	local tip = Vector3.new(0, CART_HITCH_HEIGHT, -size.Z / 2 - CartsConfig.HitchLength)
	attach(TONGUE, CFrame.new(tip) * UPRIGHT, body)
	for k, seat in CartSeats.of(size, slots) do
		-- The floor of the slot; each client fits the drawing of its beast into the room over it.
		local slot = attach(`Slot{k}`, CFrame.new(seat.at) * SLOT_TURN, body)
		slot:SetAttribute("Room", seat.room)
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

-- What holds the tip of the tongue on the owner: it slides up and down, so that a jump lifts no cart, and
-- turns the cart to the back of the owner.
local function jointOf(rig: Rig): CylindricalConstraint
	local found = rig.body:FindFirstChildWhichIsA("CylindricalConstraint")
	if found then
		return found
	end
	local onCart = rig.body:FindFirstChild(TONGUE)
	assert(onCart and onCart:IsA("Attachment"), "Rig: the body has no tongue")
	local joint = Instance.new("CylindricalConstraint")
	joint.Name = "Joint"
	joint.AngularActuatorType = Enum.ActuatorType.Servo
	joint.TargetAngle = 0
	joint.AngularSpeed = CartsConfig.TurnSpeed
	joint.ServoMaxTorque = CartsConfig.TurnTorque
	joint.AngularResponsiveness = CartsConfig.TurnResponse
	joint.Attachment1 = onCart
	joint.Parent = rig.body
	return joint
end

-- The rectangle `part` takes on the ground, whichever way it is turned.
local function zoneOf(part: BasePart): WorldLayout.Zone
	local frame, size = part.CFrame, part.Size
	local reach = frame.RightVector:Abs() * size.X
		+ frame.UpVector:Abs() * size.Y
		+ frame.LookVector:Abs() * size.Z
	return {
		center = { x = frame.Position.X, z = frame.Position.Z },
		size = { x = reach.X, z = reach.Z },
	}
end

-- What stands in `map` near `at` where no cart appears if it can help it: what stops one, and what
-- stands on a plot, such as a treadmill, which carts go through but look broken inside. The parts are
-- read one by one because the engine does not answer for those with CanQuery off, such as a treadmill
-- or the edge of the map.
local function solidsNear(map: Instance, at: Vector3): { WorldLayout.Zone }
	local solids: { WorldLayout.Zone } = {}
	for _, part in map:GetDescendants() do
		if not (part:IsA("BasePart") and part.CanCollide) then
			continue
		end
		if part.Position.Y + part.Size.Y / 2 <= GROUND_LIMIT then
			continue
		end
		local zone = zoneOf(part)
		local isNear = math.abs(zone.center.x - at.X) <= zone.size.x / 2 + REACH
			and math.abs(zone.center.z - at.Z) <= zone.size.z / 2 + REACH
		if not isNear then
			continue
		end
		local group = part.CollisionGroup
		if
			group == WorldConfig.FurnitureGroup
			or PhysicsService:CollisionGroupsAreCollidable(group, CartsConfig.CollisionGroup)
		then
			table.insert(solids, zone)
		end
	end
	return solids
end

-- Where the body of `rig` goes on the root of its owner: its hitch HitchLength from the one of the
-- owner, facing it, behind them or on the nearest side with room among what stands in `map`.
local function placeOf(rig: Rig, root: BasePart, map: Instance?): CFrame
	local hitch = root.CFrame * ROOT_HITCH_AT
	local look = root.CFrame.LookVector
	local flat = Vector3.new(-look.X, 0, -look.Z)
	-- Lying down, a character looks at the sky or at the ground: any side is behind it.
	local back = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
	local size = rig.body.Size
	local side = CartRoom.side(
		{ x = hitch.X, z = hitch.Z },
		{ x = back.X, z = back.Z },
		{ x = size.X, z = size.Z },
		if map then solidsNear(map, hitch) else {}
	)
	local towards = Vector3.new(side.x, 0, side.z)
	local at = Vector3.new(hitch.X, root.Position.Y + BEHIND_DROP, hitch.Z)
		+ towards * (CartsConfig.HitchLength + size.Z / 2)
	return CFrame.lookAlong(at, -towards)
end

-- Hitches the cart to the root of `character`, unanchored, with a tongue of HitchLength. It appears
-- behind them, or beside them where something solid of `map` stands: a cart inside a rock holds its
-- owner (R001-T070), and one inside a treadmill holds nobody but looks broken.
function Rig.hitch(rig: Rig, character: Model, map: Instance?)
	local root = rootOf(character)
	if rig.hitchedTo ~= character then
		unhitchCharacter(rig)
	end
	local found = root:FindFirstChild(ROOT_HITCH)
	local onRoot = if found and found:IsA("Attachment")
		then found
		else attach(ROOT_HITCH, CFrame.new(ROOT_HITCH_AT) * UPRIGHT, root)
	jointOf(rig).Attachment0 = onRoot
	rig.body.CFrame = placeOf(rig, root, map)
	rig.body.AssemblyLinearVelocity = Vector3.zero
	rig.body.AssemblyAngularVelocity = Vector3.zero
	rig.body.Anchored = false
	rig.hitchedTo = character
end

-- Takes the cart off its owner and anchors it at `at`.
function Rig.park(rig: Rig, at: CFrame)
	unhitchCharacter(rig)
	local joint = rig.body:FindFirstChildWhichIsA("CylindricalConstraint")
	if joint then
		joint:Destroy()
	end
	rig.body.Anchored = true
	rig.body.CFrame = at
end

-- Puts the cart behind `character` again, after a teleport or a new character: the tongue would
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

-- Shows on the model its cage, a function of time that holds `max` when it is whole: every client draws
-- the damage from it, and only its owner is told about it by the state (spec 005).
function Rig.setCage(rig: Rig, cage: CartTypes.CageState, max: number)
	rig.model:SetAttribute("Cage", cage.value)
	rig.model:SetAttribute("CageAt", cage.at)
	rig.model:SetAttribute("CageRate", cage.rate)
	rig.model:SetAttribute("CageMax", max)
end

-- Takes the cart out of the world, and the hitch off its character.
function Rig.destroy(rig: Rig)
	unhitchCharacter(rig)
	rig.model:Destroy()
end

return Rig
