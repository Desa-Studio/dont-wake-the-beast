--!strict
-- Tests for the beasts that sleep already as a Golden Moon falls (spec 017, LU): some of each biome turn Golden, one by
-- one, and turn back as the next night falls, but for those somebody has or may have picked.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.GoldenHour)
local Night = require(ReplicatedStorage.Shared.Config.Night)
local Switches = require(ReplicatedStorage.Shared.Config.Switches)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER = 8000000001
local SPAWN = Vector3.new(0, 3, 0)
local TURNS = Config.Turns
-- How many turn in all.
local TURNED = 0
for _, count in Night.MoonTurns do
	TURNED += count
end
-- How many of each biome have a mutation in a Golden Hour.
local HOUR_SHARE = 4
-- How long all of them take to turn back.
local BACK_SECONDS = TURNED * TURNS.BackSeconds + 0.5

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	-- Of the beasts the server starts with, and of those that come later, none has a mutation.
	local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
	jest.spyOn(SpawnRules, "rollMutation").mockReturnValue(nil)
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- Lets the clock get to `seconds` after the night `index` falls, in one frame.
local function goTo(index: number, seconds: number)
	ServerHarness.step(h, index * Night.EverySeconds + seconds - h.clock:now())
end

-- The first night after the next one that is `kind`, after one that is not Golden and before one that is, or is not.
local function nightOf(kind: NightRules.Kind, isNextGolden: boolean): number
	local index = math.ceil(h.clock:now() / Night.EverySeconds) + 1
	while
		NightRules.kindOf(index) ~= kind
		or NightRules.kindOf(index - 1) == "Golden"
		or (NightRules.kindOf(index + 1) == "Golden") ~= isNextGolden
	do
		index += 1
	end
	return index
end

-- The beasts asleep with a mutation, and how many of them each biome has.
local function mutated(): ({ Beast.Record }, { [string]: number })
	local found: { Beast.Record } = {}
	local byBiome: { [string]: number } = {}
	for _, record in h.ctx.Beasts.all() do
		if record.mutation and record.state == "Sleeping" then
			local biome = BeastRegistry.get(record.species).biome
			table.insert(found, record)
			byBiome[biome] = (byBiome[biome] or 0) + 1
		end
	end
	return found, byBiome
end

describe("The beasts asleep as a Golden Moon falls", function()
	it("turn Golden one by one until each biome has some", function()
		goTo(nightOf("Golden", false), -0.5)
		expect(#mutated()).toBe(0)
		local before = 0
		for _ = 1, TURNS.ForSeconds * 5 do
			ServerHarness.step(h, 0.2)
			local now = #mutated()
			expect(now - before <= 1).toBe(true)
			before = now
		end
		local all, byBiome = mutated()
		for index, biome in WorldLayout.biomes() do
			expect({ biome, byBiome[biome] }).toEqual({ biome, Night.MoonTurns[index] })
		end
		for _, record in all do
			expect(record.mutation).toBe("Golden")
		end
	end)

	it("turn no more than those, whoever takes the first ones", function()
		goTo(nightOf("Golden", false), 0)
		local turned: { [string]: boolean } = {}
		local count = 0
		for _ = 1, TURNS.ForSeconds do
			ServerHarness.run(h, 1)
			for _, record in mutated() do
				count += if turned[record.id] then 0 else 1
				turned[record.id] = true
				h.ctx.Beasts.apply(record.id, "Captured")
			end
		end
		expect(count).toBe(TURNED)
	end)

	it("stay as they are in any other night", function()
		-- Two in a row are not, and no more.
		goTo(nightOf("Normal", true), -0.5)
		ServerHarness.run(h, TURNS.ForSeconds + 1)
		expect(#mutated()).toBe(0)
	end)
end)

describe("The golden beasts of a Golden Moon", function()
	it("turn back one by one as the next night falls", function()
		local index = nightOf("Golden", false)
		goTo(index, 0)
		ServerHarness.run(h, TURNS.ForSeconds)
		goTo(index + 1, -0.1)
		local before = #mutated()
		expect(before).toBe(TURNED)
		for _ = 1, BACK_SECONDS / 0.1 do
			ServerHarness.step(h, 0.1)
			local now = #mutated()
			expect(before - now <= 1).toBe(true)
			before = now
		end
		expect(before).toBe(0)
	end)

	it("stay for another one, which fills what is missing", function()
		local index = nightOf("Golden", true)
		goTo(index, 0)
		ServerHarness.run(h, TURNS.ForSeconds)
		local first = mutated()
		-- Another beast comes to its place.
		h.ctx.Beasts.apply(first[1].id, "Captured")
		goTo(index + 1, 0)
		ServerHarness.run(h, TURNS.ForSeconds)
		local now = mutated()
		expect(#now).toBe(TURNED)
		local still = 0
		for _, record in now do
			for _, one in first do
				still += if one.id == record.id then 1 else 0
			end
		end
		expect(still).toBe(TURNED - 1)
	end)
end)

describe("The golden beasts that do not turn back", function()
	it("are the one somebody is near and the one in their arms", function()
		local index = nightOf("Golden", false)
		goTo(index, 0)
		ServerHarness.run(h, TURNS.ForSeconds)
		local found = mutated()
		local near, taken = found[1], found[#found]
		h.ctx.Beasts.apply(taken.id, "Captured")
		local player = ServerHarness.enter(h, USER, SPAWN)
		ServerHarness.moveTo(h, player, near.position + Vector3.new(6, 2, 0))
		goTo(index + 1, 0)
		ServerHarness.run(h, BACK_SECONDS)
		local function mutationOf(id: string): string?
			return assert(h.ctx.Beasts.get(id), "expected it").mutation
		end
		expect({ mutationOf(near.id), mutationOf(taken.id) }).toEqual({ "Golden", "Golden" })
		for _, record in mutated() do
			local far = ((record.position - near.position) * Vector3.new(1, 0, 1)).Magnitude
			expect(far <= TURNS.ClearStuds + 6).toBe(true)
		end
	end)

	it("are those that were golden before", function()
		local index = nightOf("Golden", false)
		goTo(index, -20)
		local own = h.ctx.Beasts.all()[1]
		h.ctx.Beasts.mutate(own.id, "Golden")
		goTo(index, 0)
		ServerHarness.run(h, TURNS.ForSeconds)
		goTo(index + 1, 0)
		ServerHarness.run(h, BACK_SECONDS)
		local left = mutated()
		expect(#left).toBe(1)
		expect(left[1].id).toBe(own.id)
	end)
end)

describe("A Golden Hour that begins in a Golden Moon", function()
	it("keeps the golden beasts and turns some more", function()
		h.switches:publish({ [Switches.Keys.GoldenHour] = true })
		ServerHarness.step(h, 0)
		local Rules = require(ReplicatedStorage.Shared.Rules.NightRules)
		jest.spyOn(Rules, "moonOf").mockReturnValue(1)
		local startsAt = GoldenHourRules.spanOf(h.clock:now())
		ServerHarness.step(h, startsAt - 200 - h.clock:now())
		ServerHarness.run(h, TURNS.ForSeconds + 1)
		local before = mutated()
		expect(#before).toBe(TURNED)

		ServerHarness.step(h, startsAt - h.clock:now())
		ServerHarness.run(h, TURNS.ForSeconds + 1)
		expect(#mutated()).toBe(HOUR_SHARE * 5)
		for _, record in before do
			local now = assert(h.ctx.Beasts.get(record.id), "expected it")
			expect(now.mutation).toBe("Golden")
		end
	end)
end)
