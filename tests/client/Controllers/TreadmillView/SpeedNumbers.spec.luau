--!strict
-- Tests for the numbers of Speed of TreadmillView: what the player gains goes up by their head, together
-- and never many at once, and nothing shows for who does not train.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TreadmillEffects = require(ReplicatedStorage.Shared.Config.TreadmillEffects)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local FRAME = 0.1
-- What the player gains per second.
local RATE = 1000

local harness: ClientHarness.Harness
local guiRoot: Folder

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	guiRoot = Instance.new("Folder")
	guiRoot.Parent = harness.viewRoot
	harness.guiRoot = guiRoot
	ClientHarness.boot(harness)
	ClientHarness.character(harness, harness.userId, harness.here)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Tells the client that the player trains from now on, or that they stopped.
local function train(on: boolean)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	local now = harness.clock:now()
	local training = { speed = 0, at = now, rate = RATE, boostedUntil = 0 }
	listener(
		if on
			then { values = { speed = 0, training = training }, cleared = {} }
			else { values = {}, cleared = { "training" } }
	)
	task.wait()
end

local function pass(seconds: number)
	for _ = 1, math.round(seconds / FRAME) do
		harness.clock:advance(FRAME)
		harness.frame:Fire(FRAME)
	end
end

-- What the numbers on the screen say.
local function shown(): { string }
	local texts = {}
	local folder = guiRoot:FindFirstChild("SpeedNumbers")
	for _, gui in if folder then folder:GetChildren() else {} do
		if gui:IsA("BillboardGui") and gui.Enabled then
			for _, item in gui:GetDescendants() do
				if item:IsA("TextLabel") and item.Name == "Text" then
					table.insert(texts, item.Text)
				end
			end
		end
	end
	return texts
end

describe("TreadmillView numbers", function()
	it("shows together what was gained since the last one", function()
		train(true)
		pass(TreadmillEffects.Numbers.Every + 2 * FRAME)

		local texts = shown()
		expect(#texts).toBe(1)
		local amount = tonumber((string.gsub(texts[1], "[+,]", "")))
		expect(amount).toBeGreaterThan(RATE * TreadmillEffects.Numbers.Every - 2 * RATE * FRAME)
		expect(amount).toBeLessThan(RATE * TreadmillEffects.Numbers.Every + 3 * RATE * FRAME)
	end)

	it("never fills the screen", function()
		train(true)
		for _ = 1, 100 do
			pass(FRAME)
			expect(#shown()).toBeLessThanOrEqual(2)
		end
		local folder = assert(guiRoot:FindFirstChild("SpeedNumbers"), "expected the numbers")
		expect(#folder:GetChildren()).toBeLessThanOrEqual(3)
	end)

	it("shows none to who does not train", function()
		pass(3)
		expect(#shown()).toBe(0)

		train(true)
		pass(2)
		train(false)
		pass(TreadmillEffects.Numbers.Seconds + FRAME)

		expect(#shown()).toBe(0)
	end)
end)
