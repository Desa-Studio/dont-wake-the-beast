--!strict
-- Tests for Poses with Carry: whoever carries a beast holds it with both hands, with every kind of
-- avatar, crouches to catch it, puts it down when it is delivered, jumps when it wakes up, and has their
-- body back afterwards.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Avatars = require(ReplicatedStorage.Tests.client.Avatars)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PoseSteps = require(ReplicatedStorage.Tests.client.Controllers.Poses.PoseSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest
local itWhereTheEngineSteps = PoseSteps.itWhereTheEngineSteps

local CARRIER = PoseSteps.Player
local HOLD = BeastLook.Hold
local HAND = Vector3.new(HOLD.HandSpread, HOLD.Forearm, -HOLD.HandDepth)
-- How near its place a hand counts as on the beast.
local NEAR = 0.3

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function play(seconds: number)
	PoseSteps.play(harness, seconds)
end

-- A beast that `CARRIER` carries, once every controller has seen it and it is off the ground.
local function carried(species: string?): Model
	local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
	model:SetAttribute("Species", species or "meadow_common")
	model:SetAttribute("Carrier", CARRIER)
	ClientHarness.check(harness)
	play(1)
	return model
end

-- A cart of `CARRIER` with one slot.
local function cartOf()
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
end

local function lose(model: Model, state: string)
	model:SetAttribute("State", state)
	model:SetAttribute("Carrier", nil)
	task.wait()
end

local function drawingOf(model: Model): Model?
	local found = harness.viewRoot:FindFirstChild(model.Name, true)
	return if found and found:IsA("Model") then found else nil
end

describe("Poses of who carries", function()
	for _, rig in PoseSteps.Rigs do
		itWhereTheEngineSteps(`puts both hands of an avatar {rig} on the beast`, function()
			local character = PoseSteps.avatarOf(harness, CARRIER, rig)

			carried()

			expect(PoseSteps.missOf(character, HAND)).toBeLessThan(NEAR)
		end)

		itWhereTheEngineSteps(`gives the body of an avatar {rig} back`, function()
			local character = PoseSteps.avatarOf(harness, CARRIER, rig)
			local before = #character:GetDescendants()
			local model = carried()

			lose(model, "Loose")
			play(0.4)

			PoseSteps.expectAtRest(character)
			expect(#character:GetDescendants()).toBe(before)
		end)
	end
end)

describe("Poses of other carriers", function()
	it("draws the beast of a carrier whose body it does not know", function()
		ClientHarness.character(harness, CARRIER, harness.here)

		local model = carried()

		expect(drawingOf(model)).never.toBeNil()
	end)

	itWhereTheEngineSteps("frees the hands once the cart takes the beast", function()
		local character = Avatars.r15(harness, CARRIER)
		cartOf()
		local model = carried()

		model:SetAttribute("CartSlot", 1)
		task.wait()
		play(0.4)

		PoseSteps.expectAtRest(character)
	end)
end)

describe("Poses of who carries one beast in the arms and another in the cart", function()
	itWhereTheEngineSteps("keeps both hands on the one in the arms", function()
		local character = Avatars.r15(harness, CARRIER)
		cartOf()
		carried()

		local other = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
		other:SetAttribute("CartSlot", 1)
		other:SetAttribute("Carrier", CARRIER)
		ClientHarness.check(harness)
		play(0.6)

		expect(PoseSteps.missOf(character, HAND)).toBeLessThan(NEAR)
	end)
end)

describe("Poses of a carrier who changes", function()
	itWhereTheEngineSteps("holds the beast again after a respawn", function()
		local first = Avatars.r15(harness, CARRIER)
		carried()

		first:Destroy()
		local second = Avatars.r6(harness, CARRIER)
		play(0.8)

		expect(PoseSteps.missOf(second, HAND)).toBeLessThan(NEAR)
	end)

	itWhereTheEngineSteps("holds the beast again when a part of the avatar is another", function()
		local character = Avatars.r15(harness, CARRIER)
		carried()

		-- As the engine does when the look of a player arrives after their character.
		local joint = Avatars.joint(character, "LeftWrist")
		local hand = Instance.new("Part")
		hand.Name = "LeftHand"
		hand.Size = Vector3.new(1, 0.3, 1)
		local again = joint:Clone()
		again.Part0, again.Part1 = joint.Part0, hand
		local old = assert(joint.Part1, "the wrist moves no hand")
		old:Destroy()
		again.Parent = hand
		hand.Parent = character
		play(0.8)

		expect(PoseSteps.missOf(character, HAND)).toBeLessThan(NEAR)
	end)

	itWhereTheEngineSteps("writes in the fixed step under Server Authority", function()
		local before = Workspace.AuthorityMode
		Workspace.AuthorityMode = Enum.AuthorityMode.Server
		ClientHarness.destroy(harness)
		jest.resetModules()
		harness = ClientHarness.new()
		ClientHarness.boot(harness)
		local character = Avatars.r15(harness, CARRIER)

		carried()
		local miss = PoseSteps.missOf(character, HAND)
		Workspace.AuthorityMode = before

		expect(miss).toBeLessThan(NEAR)
	end)
end)

describe("Poses around a beast", function()
	itWhereTheEngineSteps("puts a delivered beast on the ground before it goes", function()
		local character = Avatars.r15(harness, CARRIER)
		local model = carried()
		local held = assert(drawingOf(model), "expected the beast to be drawn"):GetPivot().Y

		lose(model, "Penned")
		play(0.25)
		local drawing = assert(drawingOf(model), "expected the beast to be on its way down")
		expect(drawing:GetPivot().Y).toBeLessThan(held - 0.8)
		expect(PoseSteps.turnOf(character, "Waist")).toBeGreaterThan(5)

		play(0.6)
		expect(drawingOf(model)).toBeNil()
		PoseSteps.expectAtRest(character)
	end)

	itWhereTheEngineSteps("puts a heavy beast down from where it hangs", function()
		Avatars.r15(harness, CARRIER)
		local model = carried("meadow_epic")
		-- Past the moment it is hitched up.
		play(1.5)
		local held = assert(drawingOf(model), "expected the beast to be drawn"):GetPivot().Y

		lose(model, "Penned")
		play(0.05)

		local drawing = assert(drawingOf(model), "expected the beast to be on its way down")
		expect(drawing:GetPivot().Y).toBeLessThan(held)
	end)

	itWhereTheEngineSteps("jumps when the beast it carries wakes up", function()
		local character = Avatars.r15(harness, CARRIER)
		local model = carried()

		model:SetAttribute("LostBy", CARRIER)
		model:SetAttribute("Awake", true)
		lose(model, "Loose")
		local most = 0
		for _ = 1, 10 do
			play(0.05)
			most = math.max(most, PoseSteps.turnOf(character, "LeftShoulder"))
		end
		expect(most).toBeGreaterThan(110)

		play(1)
		PoseSteps.expectAtRest(character)
	end)
end)

describe("Poses of a fright on top of another", function()
	itWhereTheEngineSteps("jumps again when another beast wakes up", function()
		local character = Avatars.r15(harness, CARRIER)
		local first, second = carried(), ClientHarness.beast(harness, "Carried", Vector3.zero)
		second:SetAttribute("Carrier", CARRIER)
		ClientHarness.check(harness)
		for _, model in { first, second } do
			model:SetAttribute("LostBy", CARRIER)
			model:SetAttribute("Awake", true)
			lose(model, "Loose")
			play(0.6)
			model:Destroy()
		end

		-- The first fright alone would be over by now.
		expect(PoseSteps.turnOf(character, "LeftShoulder")).toBeGreaterThan(40)
	end)
end)

describe("Poses of who catches a beast", function()
	itWhereTheEngineSteps("crouches while the server says that a player catches a beast", function()
		local character = Avatars.r15(harness, CARRIER)
		local player = Instance.new("Folder")
		harness.players[CARRIER] = player
		player:SetAttribute("Act", "capture")

		play(0.6)
		expect(PoseSteps.turnOf(character, "LeftKnee")).toBeGreaterThan(40)

		player:SetAttribute("Act", nil)
		play(0.4)
		PoseSteps.expectAtRest(character)
		player:Destroy()
	end)

	itWhereTheEngineSteps("raises the arms while a player calms the giant that wakes up", function()
		local character = Avatars.r15(harness, CARRIER)
		local player = Instance.new("Folder")
		harness.players[CARRIER] = player
		player:SetAttribute("CalmsGiant", true)

		play(0.6)
		expect(PoseSteps.turnOf(character, "LeftShoulder")).toBeGreaterThan(20)

		player:SetAttribute("CalmsGiant", nil)
		play(0.6)
		PoseSteps.expectAtRest(character)
		player:Destroy()
	end)

	itWhereTheEngineSteps("crouches at once while the local player holds Capture", function()
		local character = Avatars.r15(harness, harness.userId)
		ClientHarness.beast(harness, "Sleeping", Vector3.new(0, 0, -4))
		ClientHarness.check(harness)

		ctx.Carry.beginCapture()
		play(0.4)

		expect(PoseSteps.turnOf(character, "LeftKnee")).toBeGreaterThan(40)
	end)
end)
