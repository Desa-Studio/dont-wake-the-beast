--!strict
-- Tests for Beasts, population: every biome fills from the seed at start, each spot refills 45 s
-- after its beast is captured, and the records of beasts that left the world are dropped.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local COMMON = "meadow_common"
-- How many spots the biomes have together: 5, 3, 2 and 1 of the four species of each.
local SPOTS = 0
for _, biome in WorldLayout.biomes() do
	for _, band in Biomes[biome].Species do
		SPOTS += band.count
	end
end
-- A single step from the capture to past the refill at 45 s, so exactly one check runs there.
local REFILL_SECONDS = 45.5
-- A single step to the next check of Beasts (0.2 s), with room for the clock's rounding.
local NEXT_CHECK_SECONDS = 0.5

local h: ServerHarness.Harness
-- Required again after each reset of the modules, so a spy reaches the copy the services use.
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
local SpawnRules: typeof(require(ReplicatedStorage.Shared.Rules.SpawnRules))

-- Resets the modules and requires the ones a test reads or spies on.
local function freshModules()
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
end

-- The sleeping beasts of `species`, in the order they were made.
local function sleeping(species: string): { Beast.Record }
	local found = {}
	for _, record in h.ctx.Beasts.all() do
		if record.species == species and record.state == "Sleeping" then
			table.insert(found, record)
		end
	end
	return found
end

-- Whether `position` is on the strip of `biome`.
local function isIn(position: Vector3, biome: string): boolean
	local strip = WorldLayout.biome(biome)
	return WorldLayout.biomeAt(position.Z) == biome and math.abs(position.X) <= strip.width / 2
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- The mutation of every beast, in the order they were made; "none" for a beast without one.
local function mutationsOf(harness: ServerHarness.Harness): { string }
	local mutations = {}
	for _, record in harness.ctx.Beasts.all() do
		table.insert(mutations, record.mutation or "none")
	end
	return mutations
end

-- What SPOTS rolls of a generator seeded with `seed` give, in the text of `mutationsOf`.
local function rolledFrom(seed: number): { string }
	local rng = Random.new(seed)
	local mutations = {}
	for _ = 1, SPOTS do
		table.insert(mutations, SpawnRules.mutationFor(rng:NextNumber()) or "none")
	end
	return mutations
end

-- The first seed whose rolls for the biomes give some beast a mutation, so a test of the roll
-- cannot pass with none rolled.
local function seedWithMutation(): number
	for seed = 1, 100 do
		for _, mutation in rolledFrom(seed) do
			if mutation ~= "none" then
				return seed
			end
		end
	end
	error("no seed from 1 to 100 rolls a mutation")
end

-- The modules every test of this file boots, with `seed` if given.
local function optionsWith(seed: number?): ServerHarness.Options
	return { modules = { "PlayerSession", "Beasts" }, seed = seed }
end

-- Boots the modules again, fresh, with `seed`.
local function rebootWith(seed: number)
	ServerHarness.destroy(h)
	freshModules()
	h = ServerHarness.boot(optionsWith(seed))
end

beforeEach(function()
	freshModules()
	h = ServerHarness.boot(optionsWith(nil))
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Beasts population", function()
	it(
		"puts 5, 3, 2 and 1 sleeping beasts of the four species of each biome in it at start",
		function()
			for _, biome in WorldLayout.biomes() do
				local counts = {}
				for _, band in Biomes[biome].Species do
					table.insert(counts, #sleeping(band.species))
				end
				expect(counts).toEqual({ 5, 3, 2, 1 })
			end
			expect(#h.ctx.Beasts.all()).toBe(SPOTS)
			for _, record in h.ctx.Beasts.all() do
				expect(isIn(record.position, BeastRegistry.get(record.species).biome)).toBe(true)
			end
		end
	)

	it("refills a captured beast's spot 45 s after the capture, at another point", function()
		local old = sleeping(COMMON)[1]
		h.ctx.Beasts.apply(old.id, "Captured")
		ServerHarness.run(h, 44.9)
		expect(#sleeping(COMMON)).toBe(4)
		ServerHarness.run(h, 0.2)
		local now = sleeping(COMMON)
		expect(#now).toBe(5)
		expect(flatDistance(now[5].position, old.position) >= 20).toBe(true)
	end)

	it("drops the record of a delivered beast 60 s later", function()
		local id = sleeping(COMMON)[1].id
		h.ctx.Beasts.apply(id, "Captured")
		h.ctx.Beasts.apply(id, "Delivered")
		ServerHarness.run(h, 59.9)
		expect(h.ctx.Beasts.get(id)).never.toBeNil()
		ServerHarness.run(h, 0.2)
		expect(h.ctx.Beasts.get(id)).toBeNil()
	end)
end)

describe("Beasts population edges", function()
	it("drops a Gone record 60 s later", function()
		local beast = sleeping(COMMON)[1]
		h.ctx.Beasts.apply(beast.id, "Captured")
		h.ctx.Beasts.apply(beast.id, "Cancelled")
		ServerHarness.run(h, 59.9)
		expect(h.ctx.Beasts.get(beast.id)).never.toBeNil()
		ServerHarness.run(h, 0.2)
		expect(h.ctx.Beasts.get(beast.id)).toBeNil()
	end)

	it("refills a spot once per capture", function()
		local beast = sleeping(COMMON)[1]
		h.ctx.Beasts.apply(beast.id, "Captured")
		h.ctx.Beasts.release(beast.id, beast.position, 8000000001, false)
		h.ctx.Beasts.apply(beast.id, "Caught")
		ServerHarness.step(h, REFILL_SECONDS)
		expect(#sleeping(COMMON)).toBe(5)
		ServerHarness.run(h, 50)
		expect(#sleeping(COMMON)).toBe(5)
	end)

	it("tries a spot again when its new point cannot be drawn", function()
		jest.spyOn(SpawnRules, "respawnPoint").mockImplementationOnce(function()
			error("no point of the band is far enough")
		end)
		h.ctx.Beasts.apply(sleeping(COMMON)[1].id, "Captured")
		ServerHarness.step(h, REFILL_SECONDS)
		expect({ #sleeping(COMMON), Log.counter("Beasts", "respawn_failed") }).toEqual({ 4, 1 })
		ServerHarness.step(h, NEXT_CHECK_SECONDS)
		expect(#sleeping(COMMON)).toBe(5)
	end)
end)

describe("Beasts population mutations", function()
	it("rolls each beast's mutation from the server's seed when it fills a spot", function()
		local seed = seedWithMutation()
		rebootWith(seed)
		local first = mutationsOf(h)
		rebootWith(seed)

		expect(mutationsOf(h)).toEqual(first)
		expect(first).toEqual(rolledFrom(seed))
	end)

	it("rolls a mutation for the new beast when it refills a spot", function()
		jest.spyOn(SpawnRules, "rollMutation").mockReturnValue("Crystal")
		h.ctx.Beasts.apply(sleeping(COMMON)[1].id, "Captured")
		ServerHarness.step(h, REFILL_SECONDS)
		local refilled = sleeping(COMMON)[5]

		expect(refilled.mutation).toBe("Crystal")
	end)
end)
