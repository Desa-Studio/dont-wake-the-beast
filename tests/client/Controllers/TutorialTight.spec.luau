--!strict
-- Tests for the trail of TutorialView for a player who leaves it and gets in where its usual room does not fit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Two seconds, in frames of a sixtieth of a second.
local SETTLED = 120
local FRAME = 1 / 60

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function push()
	local at = { x = -69.88, z = -210.95 }
	ShopSteps.pushRaw(harness, { tutorial = { step = 1, goal = "capture", at = at } })
end

local function frames(count: number)
	for _ = 1, count do
		harness.frame:Fire(FRAME)
	end
end

-- Where every arrow on the ground is.
local function arrows(): { Vector3 }
	local places: { Vector3 } = {}
	for _, model in harness.viewRoot:GetDescendants() do
		if model:IsA("Model") and model.Name == "Arrow" then
			table.insert(places, model:GetPivot().Position)
		end
	end
	return places
end

describe("TutorialView for who gets in a tight spot", function()
	-- Behind the stalls of the market, against the wall of the plaza, where a player who walks on without
	-- looking ends up.
	local BEHIND = Vector3.new(-124.04, 3, -59.52)

	it("leads out from between a stall and the wall, not through the wall", function()
		harness.ownPosition = BEHIND
		push()
		frames(SETTLED)

		local places = arrows()
		expect(#places).toBeGreaterThan(3)
		for _, place in places do
			-- The ground beside the strip is behind the wall.
			local isOut = place.X < -WorldConfig.StageWidth / 2
				and place.Z < -WorldConfig.PlazaDepth
			expect(isOut).toBe(false)
		end
	end)

	it("looks for that way once, not at every look", function()
		harness.ownPosition = BEHIND
		-- The one of this boot.
		local rules = require(ReplicatedStorage.Shared.Rules.PathRules)
		local around = jest.spyOn(rules, "around")
		push()
		frames(1)
		local searches = #around.mock.calls
		-- Four looks more, a second each.
		frames(4 * SETTLED / 2)

		expect(searches).toBeGreaterThan(0)
		expect(#around.mock.calls).toBe(searches)
	end)

	it("does not look for a way that is not there at every look", function()
		-- Out of the map, behind its walls.
		harness.ownPosition = Vector3.new(-150, 3, -70)
		local rules = require(ReplicatedStorage.Shared.Rules.PathRules)
		local around = jest.spyOn(rules, "around")
		jest.spyOn(rules, "isOpen").mockReturnValue(false)
		push()
		frames(1)
		local searches = #around.mock.calls
		frames(4 * SETTLED / 2)

		-- The usual room and the least one, and once more in four seconds at most.
		expect(#around.mock.calls - searches).toBeLessThanOrEqual(2)
	end)
end)
