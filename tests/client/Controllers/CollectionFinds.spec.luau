--!strict
-- Tests for the rewards of new species in CollectionControls and in the collection panel (spec 007):
-- what waits, a claim that is asked once and paid once, and how the panel and its button say so.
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

local RARE = "meadow_rare"
local ACTION = "ClaimSpeciesReward"

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- What was paid, as "<species> <coins>", and the codes of the refusals.
local paid: { string }
local codes: { string }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	paid, codes = {}, {}
	ctx.CollectionControls.SpeciesClaimed:Connect(function(species: string, coins: number)
		table.insert(paid, `{species} {coins}`)
	end)
	ctx.CollectionControls.Refused:Connect(function(code: string)
		table.insert(codes, code)
	end)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function push(due: unknown)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = { collectionDue = due }, cleared = {} })
end

-- Has the server hold its answers, and returns the function that gives the oldest one.
local function holdAnswer(): (result: unknown) -> ()
	local answers: { (result: unknown) -> () } = {}
	harness.answers[ACTION] = function(): unknown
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

describe("CollectionControls.due", function()
	it("says what waits and ignores what is not that", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		expect(ctx.CollectionControls.due()).toEqual({})

		push({ [RARE] = { Normal = true } })
		push("everything")
		push({ [RARE] = true })

		expect(ctx.CollectionControls.due()).toEqual({ [RARE] = { Normal = true } })
		expect(#warn.mock.calls).toBe(2)
	end)
end)

describe("CollectionControls.claimSpecies", function()
	it("asks once for a double tap, and never for what does not wait", function()
		local controls, answer = ctx.CollectionControls, holdAnswer()
		push({ [RARE] = { Normal = true } })

		controls.claimSpecies("meadow_epic")
		controls.claimSpecies(RARE)
		controls.claimSpecies(RARE)
		local isWaiting = controls.isClaiming(RARE)
		answer(Result.ok(480))

		expect(ClientHarness.sentNames(harness)).toEqual({ ACTION })
		expect(harness.sent[1].args).toEqual({ species = RARE })
		expect({ isWaiting, controls.isClaiming(RARE) }).toEqual({ true, false })
		expect(paid).toEqual({ `{RARE} 480` })
	end)

	it("does not offer again what was paid while the state is on its way", function()
		local controls, answer = ctx.CollectionControls, holdAnswer()
		push({ [RARE] = { Normal = true }, meadow_epic = { Normal = true } })
		controls.claimSpecies(RARE)
		answer(Result.ok(480))

		expect(controls.due()).toEqual({ meadow_epic = { Normal = true } })
		-- One from before the claim, and one with a mutation delivered after it.
		push({ [RARE] = { Normal = true } })
		expect(controls.due()).toEqual({})
		push({ [RARE] = { Golden = true } })
		expect(controls.due()).toEqual({ [RARE] = { Golden = true } })
	end)

	it("says why it was refused, and nothing of what no longer waits", function()
		local controls, answer = ctx.CollectionControls, holdAnswer()
		push({ [RARE] = { Normal = true } })
		controls.claimSpecies(RARE)
		answer(Result.fail("not_ready"))
		expect(codes).toEqual({ "not_ready" })

		controls.claimSpecies(RARE)
		push({})
		answer(Result.fail("already_claimed"))
		expect(codes).toEqual({ "not_ready" })
		expect(paid).toEqual({})
	end)
end)
