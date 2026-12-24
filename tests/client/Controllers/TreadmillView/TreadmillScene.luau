--!strict
-- TreadmillScene: the treadmill of a plot as the server shows it, and what TreadmillView draws of it, for
-- the specs of that controller.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local TreadmillScene = {}

-- Another player of the server, who trains.
TreadmillScene.RUNNER = 8000000002

-- An anchored part of the server's body, standing on the ground at `at`.
local function solid(name: string, size: Vector3, at: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = Vector3.new(at.X, size.Y / 2, at.Z)
	return part
end

-- A plot as the server shows it: a model tagged `Plot` with its treadmill of `level`, `offset` studs from
-- the camera, with `runner` training on it when given.
function TreadmillScene.plot(
	harness: ClientHarness.Harness,
	index: number,
	offset: Vector3,
	runner: number?,
	level: number?
): Model
	local model = Instance.new("Model")
	model.Name = `Plot{index}`
	model:SetAttribute("PlotIndex", index)
	local treadmill = Instance.new("Model")
	treadmill.Name = "Treadmill"
	treadmill:SetAttribute("Level", level or 0)
	treadmill:SetAttribute("TrainingUserId", runner)
	local at = harness.here + offset
	local body = Looks.Body
	solid("Frame", body.FrameSize, at).Parent = treadmill
	solid("Belt", body.BeltSize, at + Vector3.new(0, 0, body.BeltShift)).Parent = treadmill
	treadmill.Parent = model
	CollectionService:AddTag(model, "Plot")
	model.Parent = harness.serverRoot
	return model
end

-- The server's treadmill in `plot`.
function TreadmillScene.treadmillOf(plot: Model): Instance
	return assert(plot:FindFirstChild("Treadmill"), "expected the treadmill")
end

-- What the client draws of the treadmill of plot `index`, or nil.
function TreadmillScene.drawn(harness: ClientHarness.Harness, index: number): Instance?
	local views = harness.viewRoot:FindFirstChild("TreadmillViews")
	return if views then views:FindFirstChild(`Plot{index}`) else nil
end

-- The part `name` drawn for plot `index`.
function TreadmillScene.part(harness: ClientHarness.Harness, index: number, name: string): BasePart
	local view = assert(TreadmillScene.drawn(harness, index), `expected the drawing of {index}`)
	local part = view:FindFirstChild(name)
	assert(part and part:IsA("BasePart"), `expected {name}`)
	return part
end

-- The marks on the belt of blocks of plot `index`, in order: where each is along it.
function TreadmillScene.marks(harness: ClientHarness.Harness, index: number): { number }
	local view = TreadmillScene.drawn(harness, index)
	local list: { number } = {}
	while view and view:FindFirstChild(`Mark{#list + 1}`) do
		table.insert(list, TreadmillScene.part(harness, index, `Mark{#list + 1}`).Position.Z)
	end
	return list
end

return TreadmillScene
