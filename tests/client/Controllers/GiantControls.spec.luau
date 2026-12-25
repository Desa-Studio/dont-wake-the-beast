--!strict
-- Tests for GiantControls: what this client knows of the giant that wakes up and when a press of Calm is
-- for it (spec 007, G1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local GiantSteps = require(ReplicatedStorage.Tests.client.GiantSteps)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BAR = { id = "beast-1", species = "meadow_common", value = 60, at = 1000, rate = 2 }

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

local function pressCalm()
	-- Reason: the signal Input fires; a spec stands for the key.
	(ctx.Input.ActionBegan :: any):Fire("Calm")
	task.wait()
end

-- Puts the player in a light, with someone who carries a beast at their side.
local function beside()
	local light = GiantSteps.light()
	harness.ownPosition = light
	local offset = light + Vector3.new(4, 0, 0) - harness.here
	ClientHarness.beast(harness, "Carried", offset):SetAttribute("Carrier", 77)
	ClientHarness.character(harness, 77, harness.here + offset)
	ClientHarness.check(harness)
end

describe("GiantControls", function()
	it("works out the calm and the help from what the server said and the clock", function()
		GiantSteps.push(harness, {
			bar = { value = 5, at = 1000, rate = 2 },
			calming = true,
			helped = 3,
		})
		ClientHarness.advance(harness, 4)
		expect(ctx.GiantControls.stage()).toBe("Waking")
		expect(ctx.GiantControls.calmShare()).toBeCloseTo(13 / 25)
		expect(ctx.GiantControls.helped()).toBeCloseTo(7)
	end)

	it("ignores what does not have the shape of a giant", function()
		Probe.muteLog()
		for _, wrong in
			{
				"Bull",
				GiantSteps.view({ name = "Whale" }),
				GiantSteps.view({ goal = 0 }),
				GiantSteps.view({ endsAt = 0 / 0 }),
				GiantSteps.view({ bar = { value = 1 } }),
				GiantSteps.view({ ending = "Exploded" }),
				GiantSteps.view({ ending = "Calmed" }),
			} :: { unknown }
		do
			ShopSteps.pushRaw(harness, { giant = wrong })
			expect(ctx.GiantControls.view()).toBeNil()
		end
	end)

	it("offers to calm it only beside it, awake and with empty arms", function()
		GiantSteps.push(harness)
		expect(ctx.GiantControls.offers()).toBe(false)
		harness.ownPosition = GiantSteps.light()
		expect(ctx.GiantControls.offers()).toBe(true)

		ShopSteps.pushRaw(harness, { trip = { BAR } })
		expect(ctx.GiantControls.offers()).toBe(false)
		ShopSteps.pushRaw(harness, { trip = {} })
		GiantSteps.push(harness, { wakesAt = 1010, endsAt = 1070 })
		expect(ctx.GiantControls.offers()).toBe(false)
		GiantSteps.push(harness, { ending = "Calmed", endedAt = 999 })
		expect(ctx.GiantControls.offers()).toBe(false)
	end)
end)

describe("GiantControls and the Calm action", function()
	it("never asks to stop, though it is pressed five times in a second", function()
		harness.ownPosition = GiantSteps.light()
		GiantSteps.push(harness)
		local isCalming = false
		harness.answers.GiantCalm = function(args: any)
			isCalming = args.on
			return { ok = true, data = true }
		end
		for _ = 1, 5 do
			pressCalm()
			GiantSteps.push(harness, { calming = isCalming })
			ClientHarness.advance(harness, 0.2)
		end
		expect(ctx.GiantControls.calming()).toBe(true)
		for _, request in harness.sent do
			expect(request.args).toEqual({ on = true })
		end
	end)

	it("begins again for who stepped aside, before the server tells that it let go", function()
		harness.ownPosition = GiantSteps.light()
		GiantSteps.push(harness, { calming = true })
		pressCalm()
		expect(ClientHarness.sentNames(harness)).toEqual({ "GiantCalm" })
		expect(harness.sent[1].args).toEqual({ on = true })
	end)

	it("leaves the press to the beast in the arms", function()
		harness.ownPosition = GiantSteps.light()
		GiantSteps.push(harness, nil, { trip = { BAR }, calmCharges = 2 })
		pressCalm()
		expect(ClientHarness.sentNames(harness)).toEqual({ "CalmStart" })
	end)

	it("asks for nothing from far away", function()
		GiantSteps.push(harness)
		pressCalm()
		expect(ClientHarness.sentNames(harness)).toEqual({})
	end)
end)

describe("GiantControls.calls", function()
	local FAR = Vector3.new(0, 0, -900)

	it(
		"calls who gets there in time, and nobody for the rest of that one once they are late",
		function()
			harness.ownPosition = GiantSteps.light() + Vector3.new(0, 0, 60)
			expect(ctx.GiantControls.calls()).toBe(false)
			GiantSteps.push(harness)
			expect(ctx.GiantControls.calls()).toBe(true)
			harness.ownPosition = GiantSteps.light() + FAR
			expect(ctx.GiantControls.calls()).toBe(false)
			harness.ownPosition = GiantSteps.light() + Vector3.new(0, 0, 60)
			expect(ctx.GiantControls.calls()).toBe(false)
		end
	)

	it("goes on with who was there, though they step aside when it is nearly calm", function()
		harness.ownPosition = GiantSteps.light()
		GiantSteps.push(harness, { goal = 95, bar = { value = 80, at = 1000, rate = 7 } })
		expect(ctx.GiantControls.calls()).toBe(true)
		harness.ownPosition = GiantSteps.light() + Vector3.new(20, 0, 0)
		expect(ctx.GiantControls.calls()).toBe(true)
	end)

	it("does not count who only went by while it stirred as there", function()
		harness.ownPosition = GiantSteps.light()
		GiantSteps.push(harness, { stirsAt = 995, wakesAt = 1010, endsAt = 1070 })
		expect(ctx.GiantControls.calls()).toBe(true)
		harness.ownPosition = GiantSteps.light() + FAR
		expect(ctx.GiantControls.calls()).toBe(false)
	end)

	it("does not call who would find it calm already", function()
		harness.ownPosition = GiantSteps.light() + Vector3.new(20, 0, 0)
		GiantSteps.push(harness, { goal = 95, bar = { value = 80, at = 1000, rate = 7 } })
		expect(ctx.GiantControls.calls()).toBe(false)
	end)
end)

describe("GiantControls beside someone who carries a beast", function()
	it("keeps the press while someone carries a beast beside, and spends no charge", function()
		beside()
		GiantSteps.push(harness, { calming = true }, { calmCharges = 2 })
		pressCalm()
		expect(ClientHarness.sentNames(harness)).toEqual({ "GiantCalm" })
	end)

	it("leaves the press to who needs help, while there is a charge to help with", function()
		beside()
		GiantSteps.push(harness, nil, { calmCharges = 1 })
		expect(ctx.GiantControls.offers()).toBe(false)
		GiantSteps.push(harness, nil, { calmCharges = 0 })
		expect(ctx.GiantControls.offers()).toBe(true)
	end)
end)

describe("GiantControls and what the server refuses", function()
	it("tells why the server refused, when that helps", function()
		local told = {}
		ctx.GiantControls.Refused:Connect(function(code)
			table.insert(told, code)
		end)
		harness.ownPosition = GiantSteps.light()
		GiantSteps.push(harness)
		for _, code in { "too_far", "rate_limited" } do
			harness.answers.GiantCalm = function()
				return { ok = false, code = code }
			end
			pressCalm()
		end
		expect(told).toEqual({ "too_far" })
	end)
end)
