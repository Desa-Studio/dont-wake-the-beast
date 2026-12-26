--!strict
-- Tests for BeastView and the beasts laid for one player in the tutorial (spec 013): nobody else sees them
-- but in the arms of that player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OTHER = 8000000002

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

-- A sleeping beast laid for `userId`, `x` studs from the local character.
local function laid(userId: number, x: number): Model
	local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(x, 0, 0))
	model:SetAttribute("LaidFor", userId)
	return model
end

describe("BeastView and a beast laid for one player", function()
	it("shows it to its player, who may take it", function()
		local mine = laid(assert(ctx.deps.userId, "expected a player"), 4)
		ClientHarness.check(harness)

		expect(ctx.BeastView.drawingOf(mine)).toBeDefined()
		expect(ctx.BeastView.nearestCapturable()).toBe(mine.Name)
		expect(#ctx.BeastView.sleepingNear(100)).toBe(1)
	end)

	it("is not there for anybody else, but while its player carries it", function()
		local theirs = laid(OTHER, 4)
		ClientHarness.check(harness)

		expect(ctx.BeastView.drawingOf(theirs)).toBeNil()
		expect(ctx.BeastView.nearestCapturable()).toBeNil()
		expect(ctx.BeastView.sleepingNear(100)).toEqual({})

		theirs:SetAttribute("Carrier", OTHER)
		theirs:SetAttribute("State", "Carried")
		ClientHarness.check(harness)
		expect(ctx.BeastView.carried()).toEqual({ [theirs] = OTHER })

		local escapes = 0
		ctx.BeastView.Escaped:Connect(function()
			escapes += 1
		end)
		theirs:SetAttribute("Carrier", nil)
		theirs:SetAttribute("Awake", true)
		theirs:SetAttribute("State", "Loose")
		ClientHarness.check(harness)
		expect(ctx.BeastView.drawingOf(theirs)).toBeNil()
		expect(ctx.BeastView.nearestCapturable()).toBeNil()
		expect(ctx.BeastView.catchable()).toEqual({})
		-- Nor is its tantrum heard where nothing is seen.
		expect(escapes).toBe(0)
	end)
end)
