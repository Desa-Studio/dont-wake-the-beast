--!strict
-- Tests for CollectionControls: what the collection panel reads and asks for (decision D95).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OBTAINED = { meadow_common = { Normal = true, Golden = true } }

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

local function push(collection: unknown)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = { collection = collection }, cleared = {} })
end

-- Has the server hold its answer to a claim, and returns the function that gives it.
local function holdAnswer(): (result: unknown) -> ()
	local answers: { (result: unknown) -> () } = {}
	harness.answers.ClaimCollectionReward = function(): unknown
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

describe("CollectionControls state", function()
	it("reads the collection state", function()
		local controls, changes = ctx.CollectionControls, 0
		controls.Changed:Connect(function()
			changes += 1
		end)
		local before = controls.isLoaded()

		push({ obtained = OBTAINED, claimed = { Meadow = true } })

		expect(before).toBe(false)
		expect(controls.isLoaded()).toBe(true)
		expect(controls.view()).toEqual({ obtained = OBTAINED, claimed = { Meadow = true } })
		expect(changes).toBe(1)
	end)

	it("ignores a broken one", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		push({ obtained = OBTAINED, claimed = {} })

		push("everything")
		push({ obtained = OBTAINED })
		push({ obtained = { meadow_common = true }, claimed = {} })
		push({ obtained = { meadow_common = { Normal = 1 } }, claimed = {} })
		push({ obtained = {}, claimed = { "Meadow" } })

		expect(ctx.CollectionControls.view()).toEqual({ obtained = OBTAINED, claimed = {} })
		expect(#warn.mock.calls).toBe(5)
	end)
end)

describe("CollectionControls claim", function()
	it("sends one claim for a double tap", function()
		local controls = ctx.CollectionControls
		local answer = holdAnswer()

		controls.claim("Meadow")
		controls.claim("Meadow")
		local whileWaiting = controls.claiming()
		answer(Result.ok(5000))
		local untilTheState = controls.claiming()
		push({ obtained = {}, claimed = { Meadow = true } })

		expect(ClientHarness.sentNames(harness)).toEqual({ "ClaimCollectionReward" })
		expect(harness.sent[1].args).toEqual({ biome = "Meadow" })
		expect(whileWaiting).toBe("Meadow")
		expect(untilTheState).toBe("Meadow")
		expect(controls.claiming()).toBeNil()
	end)
end)

describe("CollectionControls answers", function()
	it("fires Claimed with the coins", function()
		local controls = ctx.CollectionControls
		local paid: { { biome: string, coins: number } } = {}
		controls.Claimed:Connect(function(biome: string, coins: number)
			table.insert(paid, { biome = biome, coins = coins })
		end)
		local answer = holdAnswer()

		controls.claim("Swamp")
		-- The state may come before the answer.
		push({ obtained = {}, claimed = { Swamp = true } })
		answer(Result.ok(40000))

		expect(paid).toEqual({ { biome = "Swamp", coins = 40000 } })
		expect(controls.claiming()).toBeNil()
	end)
end)

describe("CollectionControls refusals", function()
	it("keeps the claim that waits when an older one is refused late", function()
		local controls = ctx.CollectionControls
		local codes: { string } = {}
		controls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)
		local answer = holdAnswer()

		controls.claim("Meadow")
		-- The server paid it: the state says so before the answer, which gets lost.
		push({ obtained = {}, claimed = { Meadow = true } })
		controls.claim("Swamp")
		answer(Result.fail("timeout"))

		expect(controls.claiming()).toBe("Swamp")
		expect(codes).toEqual({})
	end)

	it("fires Refused with the code", function()
		local controls = ctx.CollectionControls
		local codes: { string } = {}
		controls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)
		harness.answers.ClaimCollectionReward = function()
			return Result.fail("incomplete")
		end

		controls.claim("Canyon")
		controls.claim("Canyon")

		expect(codes).toEqual({ "incomplete", "incomplete" })
		expect(controls.claiming()).toBeNil()
	end)
end)
