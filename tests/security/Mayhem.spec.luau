--!strict
-- Tests for what must hold whatever two modified clients ask for (E09): see Mayhem for what they do.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Failures = require(ReplicatedStorage.Tests.security.Failures)
local Mayhem = require(ReplicatedStorage.Tests.security.Mayhem)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local RebirthSteps = require(ReplicatedStorage.Tests.server.Services.RebirthSteps)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local SEEDS = 12
local STEPS = 250
-- How much of the story a failure tells.
local TOLD = 12

-- What is wrong with the beasts: one in two arms, in the arms of somebody else, or in nobody's.
local function beastProblems(m: Mayhem.Mayhem): { string }
	local problems, carriers = {}, {} :: { [string]: number }
	for _, session in m.h.ctx.PlayerSession.all() do
		for _, id in m.h.ctx.Trip.cargoOf(session) do
			if carriers[id] then
				table.insert(problems, `{id} is carried twice`)
			end
			carriers[id] = session.userId
		end
	end
	for id, holder in carriers do
		if m.h.ctx.Beasts.get(id) == nil then
			table.insert(problems, `{holder} carries {id}, which is not in the world`)
		end
	end
	for _, beast in m.h.ctx.Beasts.all() do
		local holder = carriers[beast.id]
		if (beast.state == "Carried") ~= (holder ~= nil) or beast.carrier ~= holder then
			table.insert(problems, `{beast.id} is {beast.state}, of {beast.carrier} and {holder}`)
		end
	end
	return problems
end

-- What is wrong with what each player has.
local function playerProblems(m: Mayhem.Mayhem): { string }
	local problems = {}
	for _, session in m.h.ctx.PlayerSession.all() do
		local profile = assert(session.profile, "expected a profile")
		-- As the next server reads it, on a copy: it refuses what it cannot, and names what it mends.
		local ok, _, mended = pcall(ProfileRules.migrate, RebirthSteps.copy(profile))
		if not ok or #mended > 0 then
			table.insert(problems, `the profile of {session.userId} does not load as it is`)
		end
		table.move(ProfileRules.validate(profile), 1, 99, #problems + 1, problems)
		local capacity = m.h.ctx.Pen.capacityOf(session)
		if #profile.beasts > capacity then
			table.insert(problems, `{#profile.beasts} beasts in a pen of {capacity}`)
		end
		local seen: { [string]: true } = {}
		for _, id in profile.purchaseIds do
			if seen[id] then
				table.insert(problems, `the receipt {id} is there twice`)
			end
			seen[id] = true
		end
		for index, code in profile.codes do
			if table.find(profile.codes, code) ~= index then
				table.insert(problems, `the code {code} paid twice`)
			end
		end
		if m.h.ctx.Trip.calmChargesOf(session) < 0 then
			table.insert(problems, "less than no Calm charges")
		end
	end
	return problems
end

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
				local problems = beastProblems(m)
				table.move(playerProblems(m), 1, 99, #problems + 1, problems)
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
		expect(never).toEqual({})
	end)
end)
