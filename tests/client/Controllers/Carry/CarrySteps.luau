--!strict
-- CarrySteps: what the specs of Carry/Follow share: a cart with a seat, a carried beast and the box its
-- drawing takes.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local expect = JestGlobals.expect

type Harness = ClientHarness.Harness

-- The UserId of whoever carries.
local CARRIER = 8000000002

local CarrySteps = {}

CarrySteps.carrier = CARRIER
-- How far a breath may move the side of a beast.
CarrySteps.breathStuds = 0.05

-- The least and the greatest corners of the parts of `drawing` that show, along the axes of the world.
function CarrySteps.cornersOf(drawing: Model): (Vector3, Vector3)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in drawing:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			for _, x in { -0.5, 0.5 } do
				for _, y in { -0.5, 0.5 } do
					for _, z in { -0.5, 0.5 } do
						local corner = part.CFrame * (part.Size * Vector3.new(x, y, z))
						low = low:Min(corner)
						high = high:Max(corner)
					end
				end
			end
		end
	end
	return low, high
end

-- A cart of the carrier with one slot of `room` studs, its floor `up` studs over its middle.
function CarrySteps.cartWith(harness: Harness, room: Vector3, up: number): (BasePart, Attachment)
	local cart = Instance.new("Model")
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.CFrame = CFrame.new(harness.here + Vector3.new(0, 0, 28))
	local slot = Instance.new("Attachment")
	slot.Name = "Slot1"
	slot.CFrame = CFrame.new(0, up, 0)
	slot:SetAttribute("Room", room)
	slot.Parent = body
	body.Parent = cart
	cart:SetAttribute("OwnerUserId", CARRIER)
	CollectionService:AddTag(cart, "Cart")
	cart.Parent = harness.serverRoot
	return body, slot
end

-- The drawing of a beast of `species` and `size` that CARRIER carries, in slot 1 if `inCart`.
function CarrySteps.heldAs(
	harness: Harness,
	species: string,
	size: string?,
	inCart: boolean
): (Model, Model)
	local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
	model:SetAttribute("Species", species)
	model:SetAttribute("Size", size)
	model:SetAttribute("Carrier", CARRIER)
	model:SetAttribute("CartSlot", if inCart then 1 else nil)
	ClientHarness.character(harness, CARRIER, harness.here)
	ClientHarness.check(harness)
	local drawing = harness.viewRoot:FindFirstChild(model.Name, true)
	assert(drawing and drawing:IsA("Model"), "expected the carried beast to be drawn")
	return drawing, model
end

-- Expects `drawing` to lie against the chest of the carrier at `root`, who faces -Z: across it, its
-- near side as far into it as Config/BeastLook says, and on the forearms. It is asleep, so its
-- breath moves its sides a little.
function CarrySteps.expectAtChest(drawing: Model, root: BasePart)
	local look = BeastLook.Hold
	local low, high = CarrySteps.cornersOf(drawing)
	local near = Vector3.new((low.X + high.X) / 2, low.Y, high.Z) - root.Position
	local wanted = Vector3.new(0, look.Forearm, look.Overlap - look.BodyDepth)
	expect((near - wanted).Magnitude < CarrySteps.breathStuds).toBe(true)
end

return CarrySteps
