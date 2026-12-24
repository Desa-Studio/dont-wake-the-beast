--!strict
-- Tests for GoalControls (spec 006): the goal in course as the client works it out from what the server
-- already sends, how much of the next rebirth there is, and the claim, which asks once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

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

local function push(values: { [string]: unknown }, cleared: { string }?)
	ShopSteps.pushRaw(harness, values, cleared)
end

-- `count` Commons, as a pen has them.
local function pen(count: number): { { species: string } }
	local beasts = {}
	for index = 1, count do
		beasts[index] = { species = "meadow_common" }
	end
	return beasts
end

-- The goal in course as "<number> <have> <met or not>".
local function shown(): string
	local view = ctx.GoalControls.view()
	return if view then `{view.number} {view.have} {view.isMet}` else "none"
end

-- Has the server hold its answers to the claims, and returns the function that gives the first of them.
local function holdAnswer(): (result: unknown) -> ()
	local answers: { (result: unknown) -> () } = {}
	harness.answers.ClaimGoal = function(): unknown
		local waiting = coroutine.running()
		table.insert(answers, function(result: unknown)
			task.spawn(waiting, result)
		end)
		return coroutine.yield()
	end
	return function(result: unknown)
		assert(table.remove(answers, 1), "expected a claim that waits")(result)
	end
end

describe("GoalControls.view", function()
	it("has no goal until the server says the tutorial is over, nor after the last one", function()
		push({ pen = pen(4) })
		expect(ctx.GoalControls.hasStarted()).toBe(false)
		expect(shown()).toBe("none")

		push({ goals = 0 })
		expect(ctx.GoalControls.hasStarted()).toBe(true)
		expect(shown()).toBe("1 4 true")

		push({ goals = #Goals.List })
		expect(ctx.GoalControls.hasStarted()).toBe(true)
		expect(shown()).toBe("none")
	end)

	it("follows what the player has and says that it changed", function()
		push({ goals = 0, pen = pen(2) })
		local changes = 0
		ctx.GoalControls.Changed:Connect(function()
			changes += 1
		end)

		push({ pen = pen(3) })

		expect(shown()).toBe("1 3 false")
		expect(changes).toBeGreaterThan(0)
	end)
end)

describe("GoalControls.view between messages", function()
	it("counts the Speed that training makes without a message of the server", function()
		push({
			goals = 1,
			speed = 290,
			training = { speed = 290, at = harness.clock:now(), rate = 5, boostedUntil = 0 },
		})
		expect(shown()).toBe("2 290 false")
		local changes = 0
		ctx.GoalControls.Changed:Connect(function()
			changes += 1
		end)

		ClientHarness.advance(harness, 2)

		expect(shown()).toBe("2 300 true")
		expect(changes).toBe(1)
	end)

	it("says what the goal pays with the pen as it is", function()
		push({ goals = 0, uncollected = { value = 0, at = 1000, rate = 12 } })
		local view = assert(ctx.GoalControls.view(), "expected a goal")
		expect(view.reward).toBe(360)
	end)

	it("ignores a count that is not one", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		push({ goals = 2 })
		for _, value in { "three", -1, 1.5, 0 / 0 } :: { any } do
			push({ goals = value })
		end
		expect(shown()).toBe("3 0 false")
		expect(#warn.mock.calls).toBe(4)
	end)
end)

describe("GoalControls.rebirthProgress", function()
	it("is the worse of the Speed and the coins, and falls as the coins are spent", function()
		push({ rebirths = 0, speed = 1000, coins = 20000 })
		expect(ctx.GoalControls.rebirthProgress()).toBeNil()

		push({ goals = 0 })
		expect(ctx.GoalControls.rebirthProgress()).toBe(0.5)
		push({ coins = 5000 })
		expect(ctx.GoalControls.rebirthProgress()).toBe(0.25)
	end)

	it("is nothing after the last rebirth", function()
		push({ goals = 0, rebirths = 10, speed = 1e9, coins = 1e12 })
		expect(ctx.GoalControls.rebirthProgress()).toBeNil()
	end)
end)

describe("GoalControls.claim", function()
	it("asks once for the goal that is met, and is busy until the next one comes", function()
		push({ goals = 0, pen = pen(4), speed = 400 })
		local answer = holdAnswer()
		local paid: { number } = {}
		ctx.GoalControls.Claimed:Connect(function(coins: number)
			table.insert(paid, coins)
		end)

		ctx.GoalControls.claim()
		ctx.GoalControls.claim()
		expect(ClientHarness.sentNames(harness)).toEqual({ "ClaimGoal" })
		expect(harness.sent[1].args).toEqual({ goal = 1 })
		expect(ctx.GoalControls.isClaiming()).toBe(true)

		answer({ ok = true, value = 120 })
		expect(paid).toEqual({ 120 })
		-- The answer and the state that moves on come apart: until then a press asks for nothing.
		ctx.GoalControls.claim()
		expect(#harness.sent).toBe(1)

		push({ goals = 1 })
		expect(ctx.GoalControls.isClaiming()).toBe(false)
		ctx.GoalControls.claim()
		expect(harness.sent[2].args).toEqual({ goal = 2 })
	end)

	it("asks for nothing while the goal is not met", function()
		push({ goals = 0, pen = pen(3) })
		ctx.GoalControls.claim()
		expect(ClientHarness.sentNames(harness)).toEqual({})
	end)

	it("tells why it was refused, and lets the player ask again", function()
		push({ goals = 0, pen = pen(4) })
		local why: { string } = {}
		ctx.GoalControls.Refused:Connect(function(code: string)
			table.insert(why, code)
		end)
		harness.answers.ClaimGoal = function(): unknown
			return { ok = false, code = "incomplete" }
		end

		ctx.GoalControls.claim()

		expect(why).toEqual({ "incomplete" })
		expect(ctx.GoalControls.isClaiming()).toBe(false)
	end)
end)

describe("GoalControls.lead", function()
	it("leads to where the goal in course is done, and to the rebirth", function()
		local leadTo = jest.spyOn(ctx.TutorialView, "leadTo")
		push({ goals = 4 })
		ctx.GoalControls.lead()
		expect(leadTo).toHaveBeenLastCalledWith("Beast", { isEpic = true })
		push({ goals = 8 })
		ctx.GoalControls.lead()
		expect(leadTo).toHaveBeenLastCalledWith("Beast", { biome = "Swamp", isEpic = false })
		push({ goals = 2 })
		ctx.GoalControls.lead()
		expect(leadTo).toHaveBeenLastCalledWith("Upgrades", { isEpic = false })
		ctx.GoalControls.leadToRebirth()
		expect(leadTo).toHaveBeenLastCalledWith("Rebirth")
	end)
end)
