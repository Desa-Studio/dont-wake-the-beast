--!strict
-- Tests for what the player reads when the beast that the arrows led to is lost (R011-AK).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

describe("TutorialHint and the beast the arrows led to", function()
	it("says that somebody else got it, or that it is gone", function()
		jest.resetModules()
		local harness = ClientHarness.new()
		local ctx = ClientHarness.boot(harness)
		local stage = Stage.mount()
		local toasts: { string } = {}
		jest.spyOn(require(UI.Primitives.Toast), "show")
			.mockImplementation(function(text: string, tone: string)
				table.insert(toasts, `{tone} {text}`)
			end)
		local screen = require(UI.Hud.TutorialHint).build(stage, ctx)

		-- Reason: the signal TutorialView fires; a spec stands for the beast.
		local lost = ctx.TutorialView.Lost :: any
		lost:Fire(true)
		lost:Fire(false)
		expect(toasts).toEqual({ "bad Somebody else got it!", "bad It's gone! Find another one!" })

		screen.destroy()
		stage:Destroy()
		ClientHarness.destroy(harness)
	end)
end)
