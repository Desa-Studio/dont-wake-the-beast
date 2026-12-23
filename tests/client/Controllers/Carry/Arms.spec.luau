--!strict
-- Tests for Carry/Arms: the arms of whoever carries a beast hold it, with both kinds of avatar, and
-- are theirs again once they do not carry it.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local CARRIER = 8000000002
local SIDES = { "Left", "Right" }
-- How many frames the engine gets to move an arm.
local FRAMES = 30
-- The shoulders of an R6 avatar turn in the simulation steps of the engine, which hidden Studio (the
-- local gate) runs and the cloud place of the CI does not, as in tests/shared/Infra/HumanoidEvents.
local itWhereTheEngineSteps = if RunService:IsStudio() then it else it.skip

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- A character of `CARRIER` with the parts `names` besides its root, all where the root is.
local function characterWith(names: { string }): Model
	local character = Instance.new("Model")
	local humanoid = Instance.new("Humanoid")
	Instance.new("Animator").Parent = humanoid
	humanoid.Parent = character
	local root = ClientHarness.character(harness, CARRIER, harness.here)
	root.Parent = character
	for _, name in names do
		local part = Instance.new("Part")
		part.Name = name
		part.CFrame = root.CFrame
		part.Parent = character
	end
	character.Parent = harness.serverRoot
	return character
end

local function r15(): Model
	return characterWith({ "LeftUpperArm", "LeftHand", "RightUpperArm", "RightHand" })
end

local function jointIn(owner: BasePart, name: string, part: BasePart): Motor6D
	local joint = Instance.new("Motor6D")
	joint.Name = name
	joint.Part0 = owner
	joint.Part1 = part
	joint.Parent = owner
	return joint
end

local function partOf(character: Model, name: string): BasePart
	return character:FindFirstChild(name) :: BasePart
end

-- An R6 character, with the joints of its arms where the engine puts them.
local function r6(): Model
	local character = characterWith({ "Torso", "Left Arm", "Right Arm" })
	local root, torso = partOf(character, "HumanoidRootPart"), partOf(character, "Torso")
	jointIn(root, "RootJoint", torso)
	for _, side in SIDES do
		local way = if side == "Left" then -1 else 1
		local arm = partOf(character, `{side} Arm`)
		arm.Size = Vector3.new(1, 2, 1)
		local joint = jointIn(torso, `{side} Shoulder`, arm)
		local turn = CFrame.Angles(0, way * math.rad(90), 0)
		joint.C0 = CFrame.new(way, 0.5, 0) * turn
		joint.C1 = CFrame.new(-way * 0.5, 0.5, 0) * turn
	end
	return character
end

-- A beast that `CARRIER` carries, once every controller has seen it.
local function carried(): Model
	local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
	model:SetAttribute("Carrier", CARRIER)
	ClientHarness.check(harness)
	return model
end

-- The IKControl of `character` whose end is `hand`, or nil.
local function controlOf(character: Model, hand: string): IKControl?
	for _, found in character:GetDescendants() do
		if found:IsA("IKControl") and found.EndEffector == character:FindFirstChild(hand) then
			return found
		end
	end
	return nil
end

-- How many instances that only a held beast needs `character` has.
local function extrasOf(character: Model): number
	local count = 0
	for _, found in character:GetDescendants() do
		if found:IsA("IKControl") or found:IsA("Attachment") then
			count += 1
		end
	end
	return count
end

local function expectHeld(character: Model)
	local look = BeastLook.Hold
	for _, side in SIDES do
		local control = assert(controlOf(character, `{side}Hand`), `the {side} hand is free`)
		expect(control.ChainRoot).toBe(character:FindFirstChild(`{side}UpperArm`))
		expect(control.Enabled).toBe(true)
		local target = control.Target :: Attachment
		expect(target.Parent).toBe(character:FindFirstChild("HumanoidRootPart"))
		expect(math.abs(target.Position.X)).toBeCloseTo(look.HandSpread, 4)
		expect(target.Position.X < 0).toBe(side == "Left")
		expect(target.Position.Y).toBeCloseTo(look.Forearm, 4)
		expect(target.Position.Z).toBeCloseTo(-look.HandDepth, 4)
	end
end

local function drawn(model: Model): boolean
	return harness.viewRoot:FindFirstChild(model.Name, true) ~= nil
end

describe("Carry arms", function()
	it("moves both hands while a beast is carried", function()
		local character = r15()

		carried()

		expectHeld(character)
	end)

	it("lets go when it is delivered", function()
		local character = r15()
		local model = carried()

		model:SetAttribute("State", "Penned")
		model:SetAttribute("Carrier", nil)
		ClientHarness.check(harness)

		expect(extrasOf(character)).toBe(0)
	end)

	it("leaves nothing in a character that drops the beast", function()
		local character = r15()
		local before = #character:GetDescendants()
		local model = carried()

		model:SetAttribute("State", "Loose")
		task.wait()

		expect(extrasOf(character)).toBe(0)
		expect(#character:GetDescendants()).toBe(before)
	end)

	it("holds the beast without a character that has arms", function()
		local character = characterWith({ "Torso" })

		local model = carried()
		harness.frame:Fire(1 / 60)

		expect(drawn(model)).toBe(true)
		expect(extrasOf(character)).toBe(0)
	end)
end)

describe("Carry arms and the cart", function()
	it("frees the arms once the cart takes the beast", function()
		local character = r15()
		local cart = Instance.new("Model")
		local body = Instance.new("Part")
		body.Name = "Body"
		body.Anchored = true
		body.Position = harness.here + Vector3.new(0, 0, 20)
		local slot = Instance.new("Attachment")
		slot.Name = "Slot1"
		slot.Parent = body
		body.Parent = cart
		cart:SetAttribute("OwnerUserId", CARRIER)
		CollectionService:AddTag(cart, "Cart")
		cart.Parent = harness.serverRoot
		local model = carried()

		model:SetAttribute("CartSlot", 1)
		task.wait()
		expect(extrasOf(character)).toBe(0)

		model:SetAttribute("CartSlot", nil)
		task.wait()
		expectHeld(character)
	end)
end)

describe("Carry arms as the character changes", function()
	it("takes the arms again after a respawn", function()
		local first = r15()
		carried()

		first:Destroy()
		local second = r15()
		ClientHarness.check(harness)

		expectHeld(second)
	end)

	it("takes the arms again when the avatar changes its hands", function()
		local character = r15()
		carried()

		-- As the engine does when the look of a player arrives after their character.
		for _, name in { "LeftHand", "RightHand" } do
			partOf(character, name):Destroy()
			local hand = Instance.new("Part")
			hand.Name = name
			hand.Parent = character
		end
		ClientHarness.check(harness)

		expectHeld(character)
	end)
end)

describe("Carry arms and the root of the character", function()
	it("takes the arms again when only the root is replaced", function()
		local character = r15()
		carried()

		partOf(character, "HumanoidRootPart"):Destroy()
		ClientHarness.character(harness, CARRIER, harness.here).Parent = character
		ClientHarness.check(harness)

		expectHeld(character)
	end)

	it("frees the arms when the character loses its root", function()
		local character = r15()
		local model = carried()

		harness.roots[CARRIER] = nil
		partOf(character, "HumanoidRootPart"):Destroy()
		harness.frame:Fire(1 / 60)

		expect(drawn(model)).toBe(false)
		expect(extrasOf(character)).toBe(0)
	end)
end)

local function shoulderOf(character: Model, side: string): Motor6D
	return partOf(character, "Torso"):FindFirstChild(`{side} Shoulder`) :: Motor6D
end

-- How far the end of the arm of `side` of `character` is from the line from its shoulder to
-- where its hand goes, in studs, with its joint as it is now.
local function missOf(character: Model, side: string): number
	local joint = shoulderOf(character, side)
	local look = BeastLook.Hold
	local way = if side == "Left" then -1 else 1
	local target = Vector3.new(way * look.HandSpread, look.Forearm, -look.HandDepth)
	local tip = joint.C0 * joint.Transform * joint.C1:Inverse() * Vector3.new(0, -1, 0)
	return (tip - target).Magnitude
end

-- How far the worse arm of `character` still is from the beast, once it had time to reach it.
local function missAfterReaching(character: Model): number
	local worst = math.huge
	for _ = 1, FRAMES do
		task.wait()
		worst = math.max(missOf(character, "Left"), missOf(character, "Right"))
		if worst < 0.3 then
			break
		end
	end
	return worst
end

-- Expects nothing to turn the shoulders `joints` any more, now nor in the next frames.
local function expectAtRest(joints: { Motor6D })
	for _ = 1, 3 do
		for _, joint in joints do
			expect(joint.Transform:FuzzyEq(CFrame.identity, 1e-4)).toBe(true)
		end
		task.wait()
	end
end

describe("Carry arms of an R6 avatar", function()
	itWhereTheEngineSteps("turns both shoulders towards the beast", function()
		local character = r6()

		carried()

		expect(missAfterReaching(character) < 0.3).toBe(true)
	end)

	itWhereTheEngineSteps("puts the shoulders back when it lets go", function()
		local character = r6()
		local model = carried()
		expect(missAfterReaching(character) < 0.3).toBe(true)

		model:SetAttribute("State", "Loose")
		task.wait()

		expectAtRest({ shoulderOf(character, "Left"), shoulderOf(character, "Right") })
	end)

	itWhereTheEngineSteps("lets go of the shoulders of a carrier that leaves", function()
		local character = r6()
		carried()
		expect(missAfterReaching(character) < 0.3).toBe(true)
		local joints = { shoulderOf(character, "Left"), shoulderOf(character, "Right") }

		harness.roots[CARRIER] = nil
		character:Destroy()
		harness.frame:Fire(1 / 60)

		expectAtRest(joints)
	end)
end)

describe("Carry arms of an R6 avatar under Server Authority", function()
	local before: Enum.AuthorityMode
	local overwriting: { RBXScriptConnection }

	beforeEach(function()
		before, overwriting = Workspace.AuthorityMode, {}
		Workspace.AuthorityMode = Enum.AuthorityMode.Server
	end)

	afterEach(function()
		for _, connection in overwriting do
			connection:Disconnect()
		end
		Workspace.AuthorityMode = before
	end)

	-- Has what is written to `joints` in PreSimulation be lost, as the animations of the game do
	-- there. Twice, before and after the arms are taken, whatever the order of the handlers.
	local function overwrite(joints: { Motor6D })
		table.insert(
			overwriting,
			RunService.PreSimulation:Connect(function()
				for _, joint in joints do
					joint.Transform = CFrame.identity
				end
			end)
		)
	end

	itWhereTheEngineSteps(
		"turns the shoulders in the fixed step, and stops when it lets go",
		function()
			local character = r6()
			local joints = { shoulderOf(character, "Left"), shoulderOf(character, "Right") }
			overwrite(joints)
			local model = carried()
			overwrite(joints)
			expect(missAfterReaching(character) < 0.3).toBe(true)

			for _, connection in overwriting do
				connection:Disconnect()
			end
			model:SetAttribute("State", "Loose")
			task.wait()

			expectAtRest(joints)
		end
	)
end)
