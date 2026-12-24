--!strict
-- Tests for Carts/Rig: the server's body of a cart, hitched to its owner by a stiff tongue.
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local CartsConfig = require(ReplicatedStorage.Shared.Config.Carts)
local CartSeats = require(ReplicatedStorage.Shared.Rules.CartSeats)
local Rig = require(ServerScriptService.Server.Services.Carts.Rig)
local Characters = require(ServerScriptService.Server.Services.World.Characters)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local OWNER = 8000000001
local GROUP = CartsConfig.CollisionGroup

-- Out of the Workspace, so no physics step moves what a test looks at.
local root: Folder

beforeEach(function()
	-- Rig and Characters keep no state; World registers the groups when the game boots.
	Characters.registerGroup()
	root = Instance.new("Folder")
end)

afterEach(function()
	root:Destroy()
end)

-- A character like the harness's: a model whose anchored root part stands at `cframe`.
local function character(cframe: CFrame): (Model, BasePart)
	local model = Instance.new("Model")
	local part = Instance.new("Part")
	part.Name = "HumanoidRootPart"
	part.Anchored = true
	part.CFrame = cframe
	part.Parent = model
	model.PrimaryPart = part
	model.Parent = root
	return model, part
end

local function partsOf(model: Model): { BasePart }
	local parts = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(parts, item)
		end
	end
	return parts
end

local function jointOf(rig: Rig.Rig): CylindricalConstraint?
	return rig.model:FindFirstChildWhichIsA("CylindricalConstraint", true)
end

describe("Carts/Rig.build", function()
	it("builds one invisible body that is the only part with mass", function()
		local rig = Rig.build(1, OWNER, root)

		for _, part in partsOf(rig.model) do
			expect(part.Massless).toBe(part ~= rig.body)
		end
		expect(rig.model.PrimaryPart).toBe(rig.body)
		expect(rig.body.Transparency).toBe(1)
		expect(rig.body.Massless).toBe(false)
		expect(rig.body.Size).toEqual(CartLooks.Looks[1].Size)
		-- The skids of trial D40, at the density of its cart.
		local physics = assert(rig.body.CustomPhysicalProperties, "expected its own physics")
		expect(physics.Density).toBeCloseTo(0.5, 4)
		expect(physics.Friction).toBeCloseTo(0.08, 4)
		expect({ physics.FrictionWeight, physics.ElasticityWeight }).toEqual({ 1, 1 })
		expect(rig.model.Name).toBe("Cart")
		expect(CollectionService:HasTag(rig.model, "Cart")).toBe(true)
		expect(rig.model:GetAttribute("OwnerUserId")).toBe(OWNER)
		expect(rig.model:GetAttribute("Index")).toBe(1)
		expect(rig.model:GetAttribute("Slots")).toBe(2)
		expect(rig.model:GetAttribute("Mode")).toBe("parked")
	end)
end)

describe("Carts/Rig.build for each cart", function()
	it("weighs the same whatever its size, so a player pulls the biggest as the first", function()
		-- A cart of 62, what the fifth weighed at the density of the first, does not move.
		local first = Rig.build(1, OWNER, root).body.Mass

		for index = 2, #CartsConfig.Carts do
			expect(Rig.build(index, OWNER, root).body.Mass).toBeCloseTo(first, 2)
		end
		expect(first).toBeCloseTo(CartsConfig.BodyMass, 2)
	end)

	it("gives the cart one slot attachment per slot of its row", function()
		local rig = Rig.build(2, OWNER, root)

		local slots = {}
		for _, item in rig.body:GetChildren() do
			if item:IsA("Attachment") and string.match(item.Name, "^Slot%d+$") then
				table.insert(slots, item)
			end
		end
		expect(#slots).toBe(3)
		local size = CartLooks.Looks[2].Size
		local seats = CartSeats.of(size, 3)
		for k = 1, 3 do
			local slot = rig.body:FindFirstChild(`Slot{k}`)
			assert(slot and slot:IsA("Attachment"), `expected Slot{k}`)
			expect(math.abs(slot.Position.Z) < size.Z / 2).toBe(true)
			expect(slot.Position.Y >= size.Y / 2).toBe(true)
			-- The seat of the rules, and the room the clients fit the drawing of the beast into.
			expect((slot.Position - seats[k].at).Magnitude < 0.001).toBe(true)
			local room = slot:GetAttribute("Room")
			assert(typeof(room) == "Vector3", "expected the room of the slot")
			expect((room - seats[k].room).Magnitude < 0.001).toBe(true)
			expect(room.X >= size.X / 2 and room.X < size.X).toBe(true)
			expect(room.Z >= size.Z / 2 and room.Z < size.Z).toBe(true)
		end
		-- Spread along the body, front to back.
		local first, last = rig.body:FindFirstChild("Slot1"), rig.body:FindFirstChild("Slot3")
		assert(first and first:IsA("Attachment"), "expected Slot1")
		assert(last and last:IsA("Attachment"), "expected Slot3")
		expect(first.Position.Z < last.Position.Z).toBe(true)
		expect(rig.body:FindFirstChild("Hitch")).never.toBeNil()
	end)
end)

-- The parts of `rig` that touch the ground: all but its body.
local function skidsOf(rig: Rig.Rig): { Part }
	local skids = {}
	for _, part in partsOf(rig.model) do
		if part ~= rig.body then
			assert(part:IsA("Part"), "expected a Part")
			table.insert(skids, part)
		end
	end
	return skids
end

describe("Carts/Rig on the seams of the ground", function()
	-- Two pieces of ground at the same height still stop the flat front of a box that sinks a hair into
	-- the first: a loaded player stood still until the cage broke (R005-T019).
	it("rests on a round skid at each end, so its edge does not catch on one", function()
		for index in CartsConfig.Carts do
			local rig = Rig.build(index, OWNER, root)
			local body = rig.body
			local bottom = body.Position.Y - body.Size.Y / 2
			local ends = {}
			for _, skid in skidsOf(rig) do
				expect(skid.Shape).toBe(Enum.PartType.Cylinder)
				expect(skid.CanCollide).toBe(true)
				expect(skid.Size.X).toBeCloseTo(body.Size.X, 3)
				expect(math.abs(skid.CFrame.RightVector:Dot(body.CFrame.RightVector))).toBeCloseTo(
					1,
					3
				)
				-- Deeper than a cart sinks at rest, 0.014, and too little to see.
				local under = bottom - (skid.Position.Y - skid.Size.Y / 2)
				expect(under > 0.03 and under < 0.1).toBe(true)
				-- Flush with the end, or the body tips and its edge is down again.
				local along = skid.Position.Z - body.Position.Z
				expect(math.abs(along) + skid.Size.Z / 2).toBeCloseTo(body.Size.Z / 2, 3)
				table.insert(ends, math.sign(along))
			end
			table.sort(ends)
			expect(ends).toEqual({ -1, 1 })
		end
	end)

	it("takes along skids as slippery and as out of the way as the body", function()
		local rig = Rig.build(3, OWNER, root)

		local skids = skidsOf(rig)
		expect(#skids).toBe(2)
		for _, skid in skids do
			local weld = assert(skid:FindFirstChildWhichIsA("Weld"), "expected a weld")
			expect({ weld.Part0, weld.Part1 }).toEqual({ rig.body, skid })
			local offset = rig.body.CFrame:ToObjectSpace(skid.CFrame)
			expect((weld.C0.Position - offset.Position).Magnitude < 0.001).toBe(true)
			expect(skid.Anchored).toBe(false)
			expect({ skid.CanQuery, skid.CanTouch }).toEqual({ false, false })
			expect(skid.Transparency).toBe(1)
			expect(skid.CustomPhysicalProperties).toEqual(rig.body.CustomPhysicalProperties)
		end
	end)
end)

describe("Carts/Rig.hitch", function()
	it("hitches the cart behind the character with a stiff tongue of 4 studs", function()
		local rig = Rig.build(1, OWNER, root)
		local model = character(CFrame.new(0, 3, 0))

		Rig.hitch(rig, model)

		local position = rig.body.Position
		expect(position.Z).toBeCloseTo(8.1, 3)
		expect(position.X).toBeCloseTo(0, 3)
		expect(position.Y).toBeCloseTo(1.4, 3)
		local joint = assert(jointOf(rig), "expected a joint")
		expect(CartsConfig.HitchLength).toBe(4)
		expect(rig.body.Anchored).toBe(false)
		expect(rig.hitchedTo).toBe(model)
		local onRoot = assert(joint.Attachment0, "expected the joint on the root")
		local onCart = assert(joint.Attachment1, "expected the joint on the cart")
		expect(onRoot.Name).toBe("CartHitch")
		expect(onRoot.Parent).toBe(model.PrimaryPart)
		expect(onCart.Parent).toBe(rig.body)
		-- The tip of the tongue is on the owner, wherever it is in height, and 4 studs off the front.
		local apart = onRoot.WorldPosition - onCart.WorldPosition
		expect(Vector3.new(apart.X, 0, apart.Z).Magnitude).toBeCloseTo(0, 3)
		expect(-onCart.Position.Z - rig.body.Size.Z / 2).toBeCloseTo(4, 3)
		-- Both turn round the vertical, the only way the joint lets go: a jump lifts no cart.
		for _, attachment in { onRoot, onCart } do
			expect(attachment.WorldAxis.Y).toBeCloseTo(1, 3)
		end
		expect({ joint.LimitsEnabled, joint.InclinationAngle }).toEqual({ false, 0 })
	end)
end)

describe("Carts/Rig on the way", function()
	it("swings to the back of who turns, instead of being pushed along", function()
		local rig = Rig.build(2, OWNER, root)
		Rig.hitch(rig, (character(CFrame.new(0, 3, 0))))

		local joint = assert(jointOf(rig), "expected a joint")
		local onRoot = assert(joint.Attachment0, "expected the joint on the root")
		local onCart = assert(joint.Attachment1, "expected the joint on the cart")
		expect(joint.AngularActuatorType).toBe(Enum.ActuatorType.Servo)
		expect({ joint.TargetAngle, joint.AngularSpeed }).toEqual({ 0, CartsConfig.TurnSpeed })
		expect(onRoot.WorldSecondaryAxis:Dot(onCart.WorldSecondaryAxis)).toBeCloseTo(1, 3)
	end)

	it(
		"puts every part in the Carts group, which collides with no character nor other cart",
		function()
			local rig = Rig.build(3, OWNER, root)

			for _, part in partsOf(rig.model) do
				expect(part.CollisionGroup).toBe(GROUP)
			end
			expect(GROUP).toBe("Carts")
			expect(PhysicsService:IsCollisionGroupRegistered(GROUP)).toBe(true)
			expect(PhysicsService:CollisionGroupsAreCollidable(GROUP, "Characters")).toBe(false)
			expect(PhysicsService:CollisionGroupsAreCollidable(GROUP, GROUP)).toBe(false)
			expect(PhysicsService:CollisionGroupsAreCollidable(GROUP, "Default")).toBe(true)
		end
	)
end)

describe("Carts/Rig.park and placeBehind", function()
	it("parks the cart anchored without its joint", function()
		local rig = Rig.build(1, OWNER, root)
		local model, rootPart = character(CFrame.new(0, 3, 0))
		Rig.hitch(rig, model)
		local at = CFrame.new(-12, 1, 15)

		Rig.park(rig, at)

		expect(rig.body.Anchored).toBe(true)
		expect((rig.body.Position - at.Position).Magnitude < 0.001).toBe(true)
		expect(jointOf(rig)).toBeNil()
		expect(rootPart:FindFirstChild("CartHitch")).toBeNil()
		expect(rig.hitchedTo).toBeNil()
	end)

	it("places the cart behind the character after a teleport", function()
		local rig = Rig.build(1, OWNER, root)
		local model, rootPart = character(CFrame.new(0, 3, 0))
		Rig.hitch(rig, model)
		local to = CFrame.new(50, 3, -100) * CFrame.Angles(0, math.rad(90), 0)
		rootPart.CFrame = to

		Rig.placeBehind(rig, model)

		local behind = to * CFrame.new(0, -1.6, 8.1)
		expect((rig.body.Position - behind.Position).Magnitude < 0.001).toBe(true)
		expect(rig.body.CFrame.LookVector:Dot(to.LookVector)).toBeCloseTo(1, 3)
		expect(rig.body.Anchored).toBe(false)
		local count = 0
		for _, item in rootPart:GetChildren() do
			if item.Name == "CartHitch" then
				count += 1
			end
		end
		expect(count).toBe(1)
		expect(jointOf(rig)).never.toBeNil()
	end)
end)

describe("Carts/Rig on a new character", function()
	it("moves the hitch to a new character", function()
		local rig = Rig.build(1, OWNER, root)
		local old, oldRoot = character(CFrame.new(0, 3, 0))
		Rig.hitch(rig, old)
		local new, newRoot = character(CFrame.new(20, 3, 0))

		Rig.placeBehind(rig, new)

		expect(oldRoot:FindFirstChild("CartHitch")).toBeNil()
		local joint = assert(jointOf(rig))
		expect(joint.Attachment0).toBe(newRoot:FindFirstChild("CartHitch"))
		expect(rig.hitchedTo).toBe(new)
	end)
end)

describe("Carts/Rig.setFlags and destroy", function()
	it("shows the mode and the mood of the cart on its model", function()
		local rig = Rig.build(1, OWNER, root)

		Rig.setFlags(rig, "out", true, false)

		expect(rig.model:GetAttribute("Mode")).toBe("out")
		expect(rig.model:GetAttribute("Restless")).toBe(true)
		expect(rig.model:GetAttribute("Awake")).toBe(false)
	end)

	it("shows its cage as a function of time, for whoever draws its damage", function()
		local rig = Rig.build(1, OWNER, root)

		Rig.setCage(rig, { value = 40, at = 12, rate = 3 }, 100)

		expect(rig.model:GetAttribute("Cage")).toBe(40)
		expect(rig.model:GetAttribute("CageAt")).toBe(12)
		expect(rig.model:GetAttribute("CageRate")).toBe(3)
		expect(rig.model:GetAttribute("CageMax")).toBe(100)
	end)

	it("destroys the cart and the hitch on the character", function()
		local rig = Rig.build(1, OWNER, root)
		local model, rootPart = character(CFrame.new(0, 3, 0))
		Rig.hitch(rig, model)

		Rig.destroy(rig)

		expect(rig.model.Parent).toBeNil()
		expect(rootPart:FindFirstChild("CartHitch")).toBeNil()
	end)
end)
