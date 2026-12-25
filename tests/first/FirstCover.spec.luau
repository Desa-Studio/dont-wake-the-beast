--!strict
-- Tests for FirstCover (spec 009, H): what the player sees from the first instant, until the client says that
-- there is a world to see, or alone when no client ever comes.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local First = ReplicatedFirst.First
local LOOK = require(First.CoverLook).Cover
local FirstCover = require(First.FirstCover)

local stage: ScreenGui
local cover: FirstCover.Handle
local frame: Packages.Signal<number>
local now: number
local isStill: boolean
local isLoaded: boolean
local hasFont: boolean
local gone: number

beforeEach(function()
	jest.resetModules()
	FirstCover = require(First.FirstCover)
	stage = Stage.mount()
	frame = Signal.new()
	now, isStill, isLoaded, hasFont, gone = 100, false, false, false, 0
	cover = FirstCover.show(stage, {
		clock = function()
			return now
		end,
		frame = frame,
		isStill = function()
			return isStill
		end,
		isLoaded = function()
			return isLoaded
		end,
		hasFont = function()
			return hasFont
		end,
		onGone = function()
			gone += 1
		end,
	})
end)

afterEach(function()
	cover.destroy()
	stage:Destroy()
end)

-- Lets `seconds` go by, a frame every tenth of a second.
local function wait(seconds: number)
	for _ = 1, math.ceil(seconds * 10) do
		now += 0.1
		frame:Fire(0.1)
	end
end

local function isUp(): boolean
	return stage:FindFirstChild("FirstCover") ~= nil
end

describe("FirstCover", function()
	it("covers the whole screen with the beast and its hush, at once", function()
		local root = cover.instance
		expect(root.Size).toEqual(UDim2.fromScale(1, 1))
		expect(root.BackgroundTransparency).toBe(0)
		expect(root:FindFirstChild("Beast", true)).never.toBeNil()
		local hush = root:FindFirstChild("Hush", true) :: TextLabel
		expect(hush.Text).toBe("Shh…")
	end)

	it("fits the screen it is on before the first frame that follows a change of size", function()
		local fit = cover.instance:FindFirstChild("Fit", true) :: UIScale
		local screen = Instance.new("Frame")
		screen.Size = UDim2.fromOffset(2000, 2 * LOOK.Tall)
		screen.Parent = stage
		cover.instance.Parent = screen
		wait(0.1)
		expect(fit.Scale).toBeCloseTo(2)
	end)

	it("draws nothing that has to be downloaded", function()
		for _, piece in cover.instance:GetDescendants() do
			expect(piece:IsA("ImageLabel") or piece:IsA("ViewportFrame")).toBe(false)
			if piece:IsA("TextLabel") then
				expect(string.sub(piece.FontFace.Family, 1, 11)).toBe("rbxasset://")
			end
		end
	end)

	it("takes the touches meant for what is under it, and no focus", function()
		local shield = cover.instance:FindFirstChildOfClass("TextButton")
		assert(shield, "expected a button under the drawing")
		expect(shield.Size).toEqual(UDim2.fromScale(1, 1))
		expect(shield.Selectable).toBe(false)
	end)
end)

describe("FirstCover on the move", function()
	it("brings the words in once their font is there, also without motion", function()
		isStill = true
		local hush = cover.instance:FindFirstChild("Hush", true) :: TextLabel
		local outline = hush:FindFirstChildOfClass("UIStroke") :: UIStroke
		-- However long the first frames take.
		wait(3)
		expect({ hush.TextTransparency, outline.Transparency }).toEqual({ 1, 1 })
		hasFont = true
		wait(LOOK.HushIn + 0.2)
		expect({ hush.TextTransparency, outline.Transparency }).toEqual({ 0, 0 })
	end)

	it("brings no words in while it leaves", function()
		cover.leave()
		hasFont = true
		wait(0.2)
		local hush = cover.instance:FindFirstChild("Hush", true) :: TextLabel
		expect(hush.TextTransparency).toBe(1)
	end)

	it("breathes, but for who asked for less motion", function()
		local breath = cover.instance:FindFirstChild("Breath", true) :: UIScale
		wait(0.5)
		local before = breath.Scale
		wait(0.4)
		expect(breath.Scale).never.toBe(before)
		isStill = true
		before = breath.Scale
		wait(0.4)
		expect(breath.Scale).toBe(before)
	end)
end)

describe("FirstCover with a client", function()
	it("stays until it is told to leave, and goes up", function()
		isLoaded = true
		cover.take(LOOK.Most)
		wait(LOOK.Most - 1)
		expect(cover.instance.Position).toEqual(UDim2.fromScale(0, 0))
		cover.leave()
		wait(LOOK.Leave / 2)
		expect(cover.instance.Position.Y.Scale).toBeLessThan(0)
		expect(isUp()).toBe(true)
		wait(LOOK.Leave)
		expect(isUp()).toBe(false)
		expect(gone).toBe(1)
		expect(FirstCover.current()).toBeNil()
		expect(#frame:GetConnections()).toBe(0)
	end)

	it("does not come down again for a client that comes while it goes up", function()
		cover.leave()
		wait(LOOK.Leave / 2)
		cover.take(LOOK.Most)
		wait(LOOK.Leave)
		expect(isUp()).toBe(false)
	end)

	it("leaves in one step for who asked for less motion", function()
		isStill = true
		cover.leave()
		wait(0.1)
		expect(isUp()).toBe(false)
	end)

	it("never stays longer than the time it was given", function()
		cover.take(3)
		wait(3 + LOOK.Leave + 0.2)
		expect(isUp()).toBe(false)
	end)

	it("is the one the client finds", function()
		expect(FirstCover.current()).toBe(cover)
	end)
end)

describe("FirstCover without a client", function()
	it("waits for the game as long as it takes to come", function()
		wait(LOOK.Alone * 2)
		expect(isUp()).toBe(true)
	end)

	it("leaves alone once the game came and nobody took it", function()
		isLoaded = true
		wait(LOOK.Alone - 1)
		expect(isUp()).toBe(true)
		wait(1 + LOOK.Leave + 0.3)
		expect(isUp()).toBe(false)
		expect(gone).toBe(1)
	end)
end)
