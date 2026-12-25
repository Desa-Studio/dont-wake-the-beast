--!strict
-- Tests for PeddlerView: the night peddler in the plaza, his post, and the window that opens by his side (spec 009, K).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Danger = require(ReplicatedStorage.Shared.Config.Danger)
local Config = require(ReplicatedStorage.Shared.Config.Peddler)
local StandsConfig = require(ReplicatedStorage.Shared.Config.Stands)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PeddlerScene = require(ReplicatedStorage.Tests.client.PeddlerScene)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	harness.ownPosition = Steps.home
	Steps.push(harness, { plot = 1, coins = 5000 })
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function folder(): Instance
	return assert(harness.viewRoot:FindFirstChild("PeddlerViews"), "expected what is his")
end

local function him(): Model?
	return folder():FindFirstChild("Peddler") :: Model?
end

-- The middle of his cart, over the ground.
local function standsAt(): Vector2
	local bed =
		assert(assert(him(), "expected him"):FindFirstChild("Bed", true), "expected his cart")
	local at = (bed :: BasePart).Position
	return Vector2.new(at.X, at.Z)
end

local function circle(): Instance?
	return folder():FindFirstChild("Circle", true)
end

-- Stops in his circle for as long as it takes to open.
local function stopByHim()
	PeddlerScene.toHim(harness)
	ClientHarness.advance(harness, 0)
	-- A little more: the clock of the night is a large number, and its sums are not exact.
	ClientHarness.advance(harness, StandsConfig.OpenSeconds + 0.01)
end

describe("The night peddler in the plaza", function()
	it("is nowhere while he is away, but for his post, which says when he is back", function()
		local moment = PeddlerScene.moment(harness)
		PeddlerScene.goTo(harness, moment.opensAt - 125)
		expect(him()).toBeNil()
		expect(circle()).toBeNil()
		expect(Probe.shows(folder(), "2:05")).toBe(true)
	end)

	it("walks from the woods to his place, and back once he closes", function()
		local moment = PeddlerScene.moment(harness)
		PeddlerScene.goTo(harness, moment.opensAt - Config.ComeSeconds)
		expect((standsAt() - Config.From).Magnitude).toBeLessThan(1)

		PeddlerScene.goTo(harness, moment.opensAt + 1)
		expect((standsAt() - Config.At).Magnitude).toBeLessThan(1)

		PeddlerScene.goTo(harness, moment.closesAt + Config.LeaveSeconds - 0.05)
		expect((standsAt() - Config.From).Magnitude).toBeLessThan(3)
		PeddlerScene.goTo(harness, moment.closesAt + Config.LeaveSeconds)
		expect(him()).toBeNil()
	end)

	it("bumps into nobody and stops no ray", function()
		PeddlerScene.open(harness, 5000)
		local count = 0
		for _, piece in folder():GetDescendants() do
			if piece:IsA("BasePart") then
				count += 1
				expect(piece.CanCollide or piece.CanTouch or piece.CanQuery).toBe(false)
				expect(piece.Anchored).toBe(true)
			end
		end
		expect(count).toBeGreaterThan(30)
	end)
end)

describe("The night peddler as he comes and goes", function()
	it("never says 0:00 on his post: he is on his way, or says good night", function()
		local moment = PeddlerScene.moment(harness)
		PeddlerScene.goTo(harness, moment.opensAt - 3)
		expect(Probe.shows(folder(), "On his way!")).toBe(true)
		PeddlerScene.goTo(harness, moment.closesAt + 1)
		expect(Probe.shows(folder(), "Good night!")).toBe(true)
	end)

	it(
		"stands on both feet by his cart, also for who comes back to the game once he is there",
		function()
			local moment = PeddlerScene.moment(harness)
			PeddlerScene.goTo(harness, moment.opensAt - Config.ComeSeconds / 2 + 0.07)
			PeddlerScene.goTo(harness, moment.opensAt + 60)
			local feet = {}
			for _, piece in assert(him(), "expected him"):GetChildren() do
				if piece.Name == "Slipper" then
					table.insert(feet, (piece :: BasePart).Position.Z)
				end
			end
			expect(#feet).toBe(2)
			expect(feet[1]).toBeCloseTo(feet[2], 2)
			expect(math.abs(feet[1] - Config.At.Y)).toBeLessThan(10)
		end
	)

	it("says on his post how long he stays", function()
		local moment = PeddlerScene.moment(harness)
		PeddlerScene.goTo(harness, moment.closesAt - 61)
		expect(Probe.shows(folder(), "1:01")).toBe(true)
	end)
end)

-- Where each part of him is, one after the other.
local function pose(): string
	local places = {}
	for _, piece in assert(him(), "expected him"):GetChildren() do
		table.insert(places, tostring((piece :: BasePart).CFrame))
	end
	return table.concat(places, "\n")
end

-- Expects him only while he sells, in his place and without a move.
local function expectStill()
	local moment = PeddlerScene.moment(harness)
	PeddlerScene.goTo(harness, moment.opensAt - Config.ComeSeconds / 2)
	expect(him()).toBeNil()
	expect(Probe.shows(folder(), "On his way!")).toBe(true)

	PeddlerScene.goTo(harness, moment.opensAt + 1)
	expect((standsAt() - Config.At).Magnitude).toBeLessThan(1)
	local before = pose()
	ClientHarness.advance(harness, 0.7)
	expect(pose()).toBe(before)

	PeddlerScene.goTo(harness, moment.closesAt + 0.1)
	expect(him()).toBeNil()
	expect(Probe.shows(folder(), "Good night!")).toBe(true)
end

describe("The night peddler for who wants less motion or few effects", function()
	beforeEach(function()
		-- Near enough to see him breathe.
		harness.here = Vector3.new(Config.At.X, 8, Config.At.Y + 15)
	end)

	it("breathes and sways for the others", function()
		PeddlerScene.goTo(harness, PeddlerScene.moment(harness).opensAt + 1)
		local before = pose()
		ClientHarness.advance(harness, 0.7)
		expect(pose()).never.toBe(before)
	end)

	it("is in his place while he sells, still, with less motion", function()
		local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
		jest.spyOn(CameraShot, "isStill").mockReturnValue(true)
		expectStill()
	end)

	it("is in his place while he sells, still, with few effects", function()
		ctx.SettingsControls.setEffects("Low")
		expectStill()
	end)

	it("goes and comes back as the player changes their mind while he walks", function()
		local settings, moment = ctx.SettingsControls, PeddlerScene.moment(harness)
		PeddlerScene.goTo(harness, moment.opensAt - Config.ComeSeconds / 2)
		expect(him()).never.toBeNil()

		settings.setEffects("Low")
		ClientHarness.advance(harness, 0)
		expect(him()).toBeNil()

		settings.setEffects("High")
		ClientHarness.advance(harness, 0)
		local half = Config.From:Lerp(Config.At, 0.5)
		expect((standsAt() - half).Magnitude).toBeLessThan(1)
	end)
end)

describe("The window of the night peddler", function()
	it("opens for who stops in his circle and closes when they leave", function()
		PeddlerScene.open(harness, 5000)
		stopByHim()
		expect(ctx.PanelControls.current()).toBe("Peddler")

		harness.ownPosition = Steps.home
		ClientHarness.advance(harness, 0.1)
		expect(ctx.PanelControls.current()).toBeNil()
	end)

	it("closes when he does", function()
		PeddlerScene.open(harness, 5000)
		stopByHim()

		PeddlerScene.goTo(harness, PeddlerScene.moment(harness).closesAt)

		expect(ctx.PanelControls.current()).toBeNil()
		expect(circle()).toBeNil()
	end)

	it("stays shut before he opens", function()
		PeddlerScene.goTo(harness, PeddlerScene.moment(harness).opensAt - 2)
		stopByHim()
		expect(ctx.PanelControls.current()).toBeNil()
	end)

	it("is not there for who still learns the game", function()
		Steps.push(harness, { tutorial = { step = 1, goal = "capture" } })
		PeddlerScene.open(harness, 5000)
		expect(circle()).toBeNil()
		stopByHim()
		expect(ctx.PanelControls.current()).toBeNil()
	end)
end)

describe("The night peddler and what the player brings", function()
	it("opens for who pulls an empty cart: here it is in the way of nothing", function()
		PeddlerScene.open(harness, 5000)
		local pulled = Steps.trip(0)
		-- Reason: Steps.trip always has a cart.
		local cart = pulled.cart :: { mode: string }
		cart.mode = "out"
		Steps.push(harness, pulled)
		stopByHim()
		expect(ctx.PanelControls.current()).toBe("Peddler")
		ClientHarness.advance(harness, 1)
		expect(ctx.PanelControls.current()).toBe("Peddler")
	end)

	it("tells who stops with a beast what to do first, once, and nothing who walks by", function()
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		PeddlerScene.open(harness, 5000)
		Steps.push(harness, Steps.trip(1))
		PeddlerScene.toHim(harness)
		ClientHarness.advance(harness, 0)
		harness.ownPosition = Steps.home
		ClientHarness.advance(harness, 1)
		expect(show).never.toHaveBeenCalled()

		stopByHim()
		ClientHarness.advance(harness, 1)
		ClientHarness.advance(harness, 1)

		expect(ctx.PanelControls.current()).toBeNil()
		expect(show.mock.calls).toEqual({ { "Drop off your beast first.", "bad" } })
	end)
end)

describe("The night peddler and a beast that needs its player", function()
	-- What the bar of the beast loses each second.
	local RATE = 5

	-- Stops by him with a beast that wakes up in `seconds`, and `more`; returns how many times he spoke.
	local function speaks(seconds: number, more: { [string]: unknown }?): number
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		PeddlerScene.open(harness, 5000)
		local now = harness.clock:now()
		local bar =
			{ id = "b1", species = "meadow_common", value = seconds * RATE, at = now, rate = RATE }
		local values = table.clone(more or {})
		values.trip = { bar }
		Steps.push(harness, Steps.trip(1, values))
		stopByHim()
		ClientHarness.advance(harness, 0.1)
		return #show.mock.calls
	end

	it("says nothing over the order to calm it, nor right before it", function()
		expect(speaks(4)).toBe(0)
	end)

	it("says nothing that would still be there when the order comes", function()
		expect(speaks(Danger.Seconds + 2)).toBe(0)
	end)

	it("speaks while the beast sleeps well", function()
		expect(speaks(18)).toBe(1)
	end)

	-- Longer than any wait for him to come.
	local LATER = 1000000000000
	local helps: { [string]: { [string]: unknown } } = {
		["the player calms it"] = { calm = { endsAt = LATER } },
		["somebody else does"] = { helper = { name = "Kid2", endsAt = LATER } },
	}
	for name, help in helps do
		it(`says nothing while {name}`, function()
			expect(speaks(18, help)).toBe(0)
		end)
	end
end)

describe("The night peddler switched off", function()
	it("takes him, his post, his circle and his window, and has them all back", function()
		PeddlerScene.open(harness, 5000)
		stopByHim()
		expect(ctx.PanelControls.current()).toBe("Peddler")

		Steps.push(harness, { switchedOff = { Sam = true } })
		ClientHarness.advance(harness, 0)
		ClientHarness.advance(harness, 0)
		expect(ctx.PanelControls.current()).toBeNil()
		expect(#folder():GetChildren()).toBe(0)

		Steps.push(harness, { switchedOff = {} })
		ClientHarness.advance(harness, 0)
		ClientHarness.advance(harness, 0)
		expect(him()).toBeDefined()
		expect(folder():FindFirstChild("PeddlerPost")).toBeDefined()
	end)
end)
