--!strict
-- BedScene: the Dream Beds BedView draws and what the server says of who slept in them, for its specs, over a
-- ClientHarness.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PenHarness = require(ReplicatedStorage.Tests.client.PenHarness)

type Harness = ClientHarness.Harness

local BedScene = {}

-- Plot `index` of `owner` with nobody in the pen, and the camera over it.
function BedScene.plot(harness: Harness, index: number, owner: number): Model
	PenHarness.cameraNear(harness, index, 20)
	return PenHarness.plotWith(harness, index, PenHarness.coins(owner, 0), {})
end

function BedScene.bedOf(harness: Harness, index: number): Instance
	local views = assert(harness.viewRoot:FindFirstChild("BedViews"), "expected the beds")
	return assert(views:FindFirstChild(`Plot{index}`), "expected a bed")
end

function BedScene.drawingOf(harness: Harness, index: number): Model?
	return BedScene.bedOf(harness, index):FindFirstChild("BedBeast", true) :: Model?
end

-- What the sign of the bed says, or nil when it does not show.
function BedScene.signOf(harness: Harness, index: number): string?
	local bed = BedScene.bedOf(harness, index)
	local gui = assert(bed:FindFirstChildWhichIsA("BillboardGui", true), "expected a sign")
	local label = assert(gui:FindFirstChildWhichIsA("TextLabel", true), "expected its text")
	return if gui.Enabled then label.Text else nil
end

-- Lets `seconds` go by, frame after frame.
function BedScene.frames(harness: Harness, seconds: number)
	for _ = 1, math.ceil(seconds / PenHarness.Frame) do
		harness.frame:Fire(PenHarness.Frame)
	end
end

-- Sends `values` of the state of the player and takes the keys `cleared` from it, as the server does.
function BedScene.push(harness: Harness, values: { [string]: unknown }, cleared: { string }?)
	local listener = assert(harness.stateListener, "BedScene: ClientState is not listening")
	listener({ values = values, cleared = cleared or {} })
end

return BedScene
