--!strict
-- Tests for what must hold whatever two modified clients ask for (E09): see Mayhem for what they do.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local Failures = require(ReplicatedStorage.Tests.security.Failures)
local Mayhem = require(ReplicatedStorage.Tests.security.Mayhem)
local WholeServer = require(ReplicatedStorage.Tests.security.WholeServer)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local SEEDS = 12
local STEPS = 250
-- How much of the story a failure tells.
local TOLD = 12

-- How many times the server took each action, over every seed.
local taken: { [string]: number } = {}

describe("What the services count", function()
	it("is heard: without this, no failure would ever be seen", function()
		jest.resetModules()
		local failures = Failures.listen(require(ReplicatedStorage.Shared.Infra.Log))
		-- A router alone: nobody answers any action but Ping.
		local h = ServerHarness.boot({ modules = { "PlayerSession", "NetRouter", "Persistence" } })
		local _, session = ServerHarness.enter(h, 8000000001, Vector3.zero)

		ServerHarness.act(h, session, "Rebirth", {})

		expect(table.find(failures, "NetRouter server_error") ~= nil).toBe(true)
		ServerHarness.destroy(h)
	end)
end)

describe("Two modified clients that ask for anything", function()
	for seed = 1, SEEDS do
		it(`leave the server whole (seed {seed})`, function()
			-- Roblox stops a script that runs for long without yielding, and the suite goes on in one thread.
			task.wait()
			jest.resetModules()
			-- Reason: the copy the services of this boot write on.
			local failures = Failures.listen(require(ReplicatedStorage.Shared.Infra.Log))
			local m = Mayhem.start(ServerHarness.boot({ seed = seed }), seed)
			for _ = 1, STEPS do
				Mayhem.step(m)
				local problems = WholeServer.problems(m.h)
				table.move(failures, 1, #failures, #problems + 1, problems)
				if #problems > 0 then
					local from = math.max(1, #m.story - TOLD)
					local story = table.concat(m.story, "\n", from)
					error(`{table.concat(problems, "; ")}\nafter\n{story}`)
				end
			end
			ServerHarness.destroy(m.h)
			for name, times in m.taken do
				taken[name] = (taken[name] or 0) + times
			end
			expect(#m.story).toBe(STEPS)
		end)
	end

	-- Without this, a mayhem that only collects refusals would pass too.
	it("get through with every action at least once", function()
		local never: { string } = {}
		for name in Actions do
			if taken[name] == nil then
				table.insert(never, name)
			end
		end
		expect(table.concat(never, ", ")).toBe("")
	end)
end)
