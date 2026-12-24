--!strict
-- Tests for the pace of the requests (E09): a client that calls without rest gets through what the
-- action allows and no more, and spends nobody else's share.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local Samples = require(ReplicatedStorage.Tests.security.Samples)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local CALLS = 100
local RATE_LIMITED = "rate_limited"

local h: ServerHarness.Harness
local scene: Scene.Scene

-- Whether the server let a call of `name` through to the checks that follow the pace.
local function passes(session: Context.Session, name: string): boolean
	local answer = ServerHarness.act(h, session, name, Samples.args[name])
	return answer.ok or answer.code ~= RATE_LIMITED
end

beforeEach(function()
	-- As in Mayhem.spec: a long run without yielding is stopped.
	task.wait()
	jest.resetModules()
	h = ServerHarness.boot()
	scene = Scene.enter(h, {
		arrange = function(): Scene.Args
			return {}
		end,
	})
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("A client that calls without rest", function()
	it("lets through no more than its limit out of 100 calls in a second", function()
		for name, action in Actions do
			local burst, seconds = action.rate[1], action.rate[2]
			local through = 0
			for _ = 1, CALLS do
				h.clock:advance(1 / CALLS)
				through += if passes(scene.session, name) then 1 else 0
			end
			-- The burst, and what the second that passed gives back.
			local limit = burst + math.floor(burst / seconds)
			local isWithin = through >= burst and through <= limit
			expect({ name, through, isWithin }).toEqual({ name, through, true })
		end
	end)

	it("does not spend the calls of the neighbour", function()
		for name in Actions do
			for _ = 1, CALLS do
				passes(scene.session, name)
			end
			expect({ name, passes(scene.session, name) }).toEqual({ name, false })
			expect({ name, passes(scene.neighbour, name) }).toEqual({ name, true })
		end
	end)
end)
