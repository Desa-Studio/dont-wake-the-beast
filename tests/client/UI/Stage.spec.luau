--!strict
-- Tests for Stage: what a spec measures after `rest` no longer moves, and what it waits for comes on a machine
-- that is busy with something else too.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local Window = require(StarterPlayer.StarterPlayerScripts.Client.UI.Primitives.Window)

local stage: ScreenGui
local window: Window.Handle

beforeEach(function()
	stage = Stage.mount()
	window = Window.new(stage, { title = "Rebirth", header = "gold" })
end)

afterEach(function()
	window.destroy()
	stage:Destroy()
end)

describe("Stage.rest", function()
	it("waits until a window that opens is at its own size and in its place", function()
		window.open()

		Stage.rest(stage)

		local content = window.instance:FindFirstChild("Content")
		assert(content and content:IsA("Frame"), "expected what a window moves")
		local scale = content:FindFirstChildOfClass("UIScale")
		assert(scale, "expected the scale of a window")
		expect({ scale = scale.Scale, offset = content.Position.Y.Offset }).toEqual({
			scale = 1,
			offset = 0,
		})
	end)

	it("does not wait for a window that is closed", function()
		window.open()
		window.close()
		expect(Stage.waitFor(function()
			return not window.instance.Visible
		end)).toBe(true)

		local frames = 0
		local counting = RunService.Heartbeat:Connect(function()
			frames += 1
		end)
		Stage.rest(stage)
		counting:Disconnect()

		expect(frames).toBeLessThan(10)
	end)
end)

describe("Stage on a machine that is busy", function()
	local busy: RBXScriptConnection
	-- What a tween moves from 0 to 1.
	local hand: NumberValue

	beforeEach(function()
		hand = Instance.new("NumberValue")
		-- Each frame takes this long, whatever else there is to do.
		busy = RunService.Heartbeat:Connect(function()
			-- Jest writes down each call to `os.clock`: a loop of them would take all the memory.
			local start = Workspace:GetServerTimeNow()
			repeat
				local spent = Workspace:GetServerTimeNow() - start
			until spent >= 0.15
		end)
	end)

	afterEach(function()
		busy:Disconnect()
	end)

	local function play(seconds: number)
		TweenService:Create(hand, TweenInfo.new(seconds), { Value = 1 }):Play()
	end

	local function read(): number
		return hand.Value
	end

	it("plays out every tween that takes less", function()
		play(0.4)
		Stage.playOut(0.5)
		expect(hand.Value).toBe(1)
	end)

	it("gives what comes within the time of the tweens all of it", function()
		play(0.4)
		expect(Stage.comesWithin(function(): boolean
			return hand.Value == 1
		end, 0.5)).toBe(true)
	end)

	it("stops while a motion is on its way", function()
		play(5)
		Stage.startsToMove(read)
		expect(hand.Value).toBeGreaterThan(0)
		expect(hand.Value).toBeLessThan(1)
	end)
end)

describe("Stage.still", function()
	it("waits until what comes in is at its place and size", function()
		local piece, scale = Instance.new("Frame"), Instance.new("UIScale")
		piece.Size = UDim2.fromOffset(100, 100)
		scale.Scale = 0.5
		scale.Parent = piece
		piece.Parent = stage
		-- It goes past its size and comes back.
		local spring = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		TweenService:Create(scale, spring, { Scale = 1 }):Play()
		Stage.still(stage)
		expect(piece.AbsoluteSize).toEqual(Vector2.new(100, 100))
	end)

	it("tells what never stops", function()
		local piece = Instance.new("Frame")
		piece.Name = "Restless"
		piece.Size = UDim2.fromOffset(100, 100)
		piece.Parent = stage
		local turn = TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, true)
		local tween = TweenService:Create(piece, turn, { Position = UDim2.fromOffset(300, 0) })
		tween:Play()
		expect(function()
			Stage.still(stage, 1)
		end).toThrow("Restless")
		tween:Cancel()
	end)
end)

describe("Stage.comesWithin", function()
	it("does not wait for what comes later", function()
		local hand = Instance.new("NumberValue")
		TweenService:Create(hand, TweenInfo.new(5), { Value = 1 }):Play()
		expect(Stage.comesWithin(function(): boolean
			return hand.Value == 1
		end, 0.1)).toBe(false)
	end)
end)

describe("Stage with the clock of the spec stopped", function()
	afterEach(function()
		jest.useRealTimers()
	end)

	it("still waits, and gives up", function()
		jest.useFakeTimers()
		local looks = 0
		expect(Stage.waitFor(function(): boolean
			looks += 1
			return looks > 3
		end)).toBe(true)
		expect(Stage.waitFor(function(): boolean
			return false
		end, 0.1)).toBe(false)
	end)
end)
