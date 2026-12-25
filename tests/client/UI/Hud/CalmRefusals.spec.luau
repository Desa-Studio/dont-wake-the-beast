--!strict
-- Tests for what Calm says when it cannot: the words of the refusal, with the sound of every other one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
-- What the player was told, as "tone text".
local told: { string }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	told = {}
	jest.spyOn(require(UI.Primitives.Toast), "show")
		.mockImplementation(function(text: string, tone: string)
			table.insert(told, `{tone} {text}`)
		end)
	screen = require(UI.Hud.CalmButton).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

describe("Calm refusals", function()
	it("says why the server refused one", function()
		ShopSteps.carry(harness, 1)
		ShopSteps.pushRaw(harness, { calmCharges = 1 })
		harness.answers.CalmStart = function()
			return { ok = false, code = "nothing_to_calm" }
		end

		ctx.Input.ActionBegan:Fire("Calm")

		expect(told).toEqual({ "bad Everyone's asleep already!" })
	end)

	it("says where to get more to who has none left", function()
		ShopSteps.carry(harness, 1)
		ShopSteps.pushRaw(harness, { calmCharges = 0 })

		ctx.Input.ActionBegan:Fire("Calm")

		expect(told).toEqual({ "bad Out of Calm! Go home to refill it." })
	end)
end)

describe("Calm refusals beside somebody to help", function()
	local OTHER = 8000000002

	beforeEach(function()
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(0, 0, 4))
		model:SetAttribute("Carrier", OTHER)
		ClientHarness.character(harness, OTHER, harness.here + Vector3.new(0, 0, 4))
	end)

	it("says how long until the next free help to who has no charge", function()
		ShopSteps.pushRaw(harness, { calmCharges = 0, freeHelp = harness.clock:now() + 34 })
		ClientHarness.check(harness)
		ctx.Input.ActionBegan:Fire("Calm")
		expect(told).toEqual({ "bad Help in 34s" })
	end)

	it("says how long to who has to wait to help that one", function()
		local pauses = { { userId = OTHER, at = harness.clock:now() + 28 } }
		ShopSteps.pushRaw(harness, { calmCharges = 2, helpPauses = pauses })
		ClientHarness.check(harness)
		ctx.Input.ActionBegan:Fire("Calm")
		expect(told).toEqual({ "bad Help in 28s" })
		expect(ClientHarness.sentNames(harness)).toEqual({})
	end)
end)
