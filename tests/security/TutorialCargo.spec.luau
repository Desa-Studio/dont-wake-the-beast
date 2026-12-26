--!strict
-- Tests for what the tutorial protects (E09): the beast it asks for, and nothing else that rides with it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- The steps done when the tutorial asks for a Rare.
local ASKS_FOR_RARE = 5

describe("What the tutorial protects", function()
	it("is the Rare it asks for, and not the Epic that rides beside it", function()
		jest.resetModules()
		local h = ServerHarness.boot()
		local scene = Scene.enter(h, {
			saved = { rebirths = 2, speed = 1e5, tutorialStep = ASKS_FOR_RARE },
			arrange = Scene.none,
		})
		CartSteps.capture(h, scene.session, "meadow_epic")
		CartSteps.capture(h, scene.session, "meadow_rare")

		CartSteps.untilAwake(h, scene.session, 1)

		expect(CartSteps.bar(h, scene.session, 1)).toBe(0)
		expect(CartSteps.bar(h, scene.session, 2) >= TripConfig.ProtectedSleep).toBe(true)
		ServerHarness.destroy(h)
	end)
end)
