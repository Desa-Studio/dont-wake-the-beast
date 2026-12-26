--!strict
-- Tests for the offer of a Second Chance that comes back while it leaves, for the time it gives, and for what it
-- takes the place of on a phone, which comes back when the player closes it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local PHONE = Vector2.new(832, 395)
-- Longer than the offer ignores presses once a window started.
local READY = 0.5

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local layer: Frame
local watch: Probe.Watch
local built: { ClientContext.ScreenHandle }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	watch = Probe.watch()
	stage = Stage.mount()
	layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(PHONE.X, PHONE.Y)
	layer.Parent = stage
	task.wait()
	-- In the order of App.
	built = {
		require(UI.Hud.Announcement).build(layer, ctx),
		require(UI.Hud.SecondChanceButton).build(layer, ctx),
		require(UI.Hud.TutorialHint).build(layer, ctx),
	}
end)

afterEach(function()
	for _, screen in built do
		screen.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function pieceOf(name: string): GuiObject
	local piece = layer:FindFirstChild(name)
	assert(piece and piece:IsA("GuiObject"), `expected {name}`)
	return piece
end

-- Waits until the piece `name` shows, or until it does not.
local function becomes(name: string, shown: boolean): boolean
	return Stage.waitFor(function()
		ClientHarness.advance(harness, 0)
		return pieceOf(name).Visible == shown
	end)
end

-- Opens a window the way the server does, and lets the moment pass in which the offer ignores presses.
local function open()
	local now = harness.clock:now()
	ShopSteps.pushRaw(
		harness,
		{ escape = { openedAt = now, endsAt = now + 10, requested = false } }
	)
	harness.clock:advance(READY)
end

local function close()
	ShopSteps.pushRaw(harness, {}, { "escape" })
end

describe("SecondChanceButton that comes back while it leaves", function()
	it("comes in whole, and leaves when its window closes", function()
		local offer = pieceOf("SecondChanceButton")
		local pop = offer:FindFirstChild("Pop", true)
		assert(pop and pop:IsA("UIScale"), "expected the scale it pops with")
		local function size(): number
			return pop.Scale
		end
		open()
		expect(Stage.settle(size, 1)).toBeCloseTo(1, 3)
		for _ = 1, 3 do
			close()
			Stage.startsToMove(size)
			open()
			expect(Stage.settle(size, 1)).toBeCloseTo(1, 3)
			expect(offer.Visible).toBe(true)
		end

		close()

		expect(becomes("SecondChanceButton", false)).toBe(true)
	end)
end)

describe("The time a Second Chance gives", function()
	it("empties a bar and hurries nobody with a number", function()
		open()
		local offer = pieceOf("SecondChanceButton")
		local fill = offer:FindFirstChild("Fill", true)
		assert(fill and fill:IsA("GuiObject"), "expected the bar")
		ClientHarness.advance(harness, 0)
		Stage.rest(offer)
		local start = fill.AbsoluteSize.X

		ClientHarness.advance(harness, 5)
		Stage.rest(offer)

		-- From 9.5 s of 10 to 4.5.
		expect(fill.AbsoluteSize.X / start).toBeCloseTo(4.5 / 9.5, 1)
		expect(Probe.shows(offer, "Save your beast!")).toBe(true)
	end)
end)

describe("What a phone hides for the offer", function()
	it("shows the hint of the tutorial again once the player closed it", function()
		ShopSteps.pushRaw(harness, { tutorial = { step = 5, goal = "bring" } })
		expect(becomes("TutorialHint", true)).toBe(true)
		open()
		expect(becomes("TutorialHint", false)).toBe(true)

		Probe.handlers(watch, pieceOf("SecondChanceButton"), "NoThanks").activate(nil)

		expect(ctx.ShopControls.escape()).never.toBeNil()
		expect(becomes("TutorialHint", true)).toBe(true)
	end)

	it("shows a Legendary that is still news again once the player closed it", function()
		ShopSteps.pushRaw(harness, { pen = {} })
		ClientHarness.check(harness)
		ShopSteps.pushRaw(harness, {
			legendary = { species = "meadow_legendary", biome = "Meadow" },
		})
		expect(becomes("Announcement", true)).toBe(true)
		open()
		expect(becomes("Announcement", false)).toBe(true)

		Probe.handlers(watch, pieceOf("SecondChanceButton"), "NoThanks").activate(nil)

		expect(ctx.ShopControls.escape()).never.toBeNil()
		expect(becomes("Announcement", true)).toBe(true)
	end)
end)

local REQUEST, DECLINE = "SecondChanceRequest", "SecondChanceDecline"
-- What says no to the player: the X, and Back for who has a gamepad.
local closes: { [string]: () -> () } = {
	X = function()
		Probe.handlers(watch, pieceOf("SecondChanceButton"), "NoThanks").activate(nil)
	end,
	Back = function()
		ClientHarness.press(harness, "Back")
	end,
}

-- Asks for a Second Chance and says no with `decline` meanwhile; returns how the server gives `answer`.
local function changeMind(decline: () -> (), answer: { ok: boolean, code: string? }): () -> ()
	local waiting: thread? = nil
	harness.answers[REQUEST] = function()
		waiting = coroutine.running()
		coroutine.yield()
		-- Reason: an answer of the server as the harness wants it.
		return answer :: any
	end
	open()
	Probe.handlers(watch, pieceOf("SecondChanceButton"), "SaveBeast").activate(nil)
	decline()
	expect(becomes("SecondChanceButton", false)).toBe(true)
	expect(ClientHarness.sentNames(harness)).toEqual({ REQUEST })
	return function()
		task.spawn(assert(waiting, "nobody asked"))
		ClientHarness.advance(harness, 0)
	end
end

describe("An offer closed before the server answers", function()
	for name, decline in closes do
		it(`lets the beast go once the server refuses, closed with {name}`, function()
			changeMind(decline, { ok = false, code = "busy" })()

			expect(ClientHarness.sentNames(harness)).toEqual({ REQUEST, DECLINE })
			-- Once, and not for the window after it.
			ctx.ShopControls.Refused:Fire("busy")
			ClientHarness.advance(harness, 0)
			expect(#ClientHarness.sentNames(harness)).toBe(2)
			ShopSteps.pushRaw(harness, {}, { "escape" })
			open()
			expect(#ClientHarness.sentNames(harness)).toBe(2)
			expect(becomes("SecondChanceButton", true)).toBe(true)
		end)

		it(`leaves alone what Roblox charges, closed with {name}`, function()
			changeMind(decline, { ok = true })()

			ShopSteps.pushRaw(harness, {
				escape = {
					openedAt = assert(ctx.ShopControls.escape(), "no window").openedAt,
					endsAt = harness.clock:now() + 30,
					requested = true,
				},
			})
			ClientHarness.advance(harness, 1)

			expect(ClientHarness.sentNames(harness)).toEqual({ REQUEST })
		end)
	end
end)
