--!strict
-- PlotScene: the plots as the server shows them and what PlotView puts on them, for its specs, over a
-- ClientHarness with every piece of the map.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

type Harness = ClientHarness.Harness

local FRAME = 1 / 60

local PlotScene = {}

-- The local player of ClientHarness, and another player of the server.
PlotScene.Own = 8000000001
PlotScene.Other = 8000000002

-- A harness with the pieces of the map, where nothing is too far to be drawn.
function PlotScene.new(): Harness
	local h = ClientHarness.new()
	h.mapPieces = MapPieces
	h.ownPosition = nil
	return h
end

-- Plot `index` as World/PenShow shows it.
function PlotScene.plot(h: Harness, index: number, owner: number?, rebirths: number?): Model
	local model = Instance.new("Model")
	model.Name = `Plot{index}`
	model:SetAttribute("PlotIndex", index)
	model:SetAttribute("OwnerUserId", owner)
	model:SetAttribute("Rebirths", rebirths)
	CollectionService:AddTag(model, "Plot")
	model.Parent = h.serverRoot
	return model
end

function PlotScene.boot(h: Harness): ClientContext.ClientContext
	local ctx = ClientHarness.boot(h)
	task.wait()
	return ctx
end

-- Lets `seconds` go by, frame after frame.
function PlotScene.frames(h: Harness, seconds: number)
	task.wait()
	for _ = 1, math.ceil(seconds / FRAME) do
		h.frame:Fire(FRAME)
	end
end

-- The folder of what PlotView draws.
function PlotScene.views(h: Harness): Folder
	return assert(h.viewRoot:FindFirstChild("PlotViews"), "expected the looks") :: Folder
end

-- The looks that are now over plot `index`, by their names.
function PlotScene.looksOn(h: Harness, index: number): { string }
	local names = {}
	for _, home in PlotScene.views(h):GetChildren() do
		if home.Name == `Plot{index}` then
			for _, child in home:GetChildren() do
				if child:IsA("Model") then
					table.insert(names, child.Name)
				end
			end
		end
	end
	table.sort(names)
	return names
end

-- The look over plot `index`, which has one.
function PlotScene.lookOn(h: Harness, index: number): Model
	local home = assert(PlotScene.views(h):FindFirstChild(`Plot{index}`), "expected a look")
	return assert(home:FindFirstChildOfClass("Model"), "expected its model")
end

-- The piece that stands for the next look of the player's pen.
function PlotScene.token(h: Harness): Model?
	return PlotScene.views(h):FindFirstChild("NextLook") :: Model?
end

-- The mesh of the piece `name` does not come until the returned function is called; the rest do at once.
function PlotScene.holdBack(h: Harness, name: string): () -> ()
	local waiting: thread? = nil
	h.createMeshPart = function(meshId: string): BasePart
		if meshId == MapPieces[name].MeshId then
			waiting = coroutine.running()
			coroutine.yield()
		end
		return Instance.new("Part")
	end
	return function()
		task.spawn(assert(waiting, "expected the mesh to be asked for"))
	end
end

return PlotScene
