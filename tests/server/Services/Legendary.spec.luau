--!strict
-- Tests for Legendary: one alive at a time, told to every session, that vanishes when the next one
-- comes unless a player got it first (decision D81).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local LegendaryConfig = require(ReplicatedStorage.Shared.Config.Legendary)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local FIRST_USER = 8000000001
local SECOND_USER = 8000000002
local LATE_USER = 8000000003
local SPAWN = Vector3.new(0, 3, 0)
-- One step long enough for PlayerStateSync to send what changed.
local SEND_SECONDS = 0.2

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- What the client of `player` knows of the Legendary once everything was sent.
local function toldTo(player: Player): unknown
	ServerHarness.step(h, SEND_SECONDS)
	return ServerHarness.lastState(h, player, "legendary")
end

-- The beast `beastId`, which the server still holds.
local function beast(beastId: string): Beast.Record
	return assert(h.ctx.Beasts.get(beastId), `expected the beast {beastId}`)
end

-- What every client must know while the Legendary `beastId` is alive.
local function viewOf(beastId: string): unknown
	local species, position = beast(beastId).species, beast(beastId).position
	return {
		species = species,
		biome = BeastRegistry.get(species).biome,
		at = { x = position.X, z = position.Z },
	}
end

-- The Legendary that spawns now.
local function spawnNow(): string
	return assert(h.ctx.Legendary.spawnNow(), "expected a Legendary")
end

-- How long until the next dawn that brings a Legendary.
local function toDawn(): number
	local now = h.clock:now()
	return NightRules.nextLegendaryAt(now) - now
end

-- The player of `session`, with every biome open, holds next to the beast `beastId` long enough.
local function hold(session: Context.Session, beastId: string)
	for _, biome in WorldLayout.biomes() do
		h.ctx.Biomes.open(session, biome)
	end
	local at = beast(beastId).position + Vector3.new(0, 2, 2)
	h.ctx.Movement.teleport(session, CFrame.new(at))
	local started = ServerHarness.act(h, session, "CaptureStart", { beastId = beastId })
	assert(started.ok, "expected the capture to start")
	h.clock:advance(TripConfig.CaptureHoldSeconds)
end

describe("Legendary", function()
	it("comes with the dawn of its night and is told to every session", function()
		local first = ServerHarness.enter(h, FIRST_USER, SPAWN)
		local second = ServerHarness.enter(h, SECOND_USER, SPAWN)

		ServerHarness.step(h, toDawn() - 1)
		expect(h.ctx.Legendary.current()).toBeNil()
		expect(toldTo(first)).toBeNil()
		ServerHarness.step(h, 1)
		local id = assert(h.ctx.Legendary.current(), "expected a Legendary")

		local legendary = beast(id)
		expect(legendary.state).toBe("Sleeping")
		expect(BeastRegistry.get(legendary.species).rarity).toBe("Legendary")
		expect(toldTo(first)).toEqual(viewOf(id))
		expect(toldTo(second)).toEqual(viewOf(id))
	end)

	it("puts it on the ground of its biome, between From and To of the strip", function()
		for _ = 1, 20 do
			local legendary = beast(spawnNow())
			local biome = BeastRegistry.get(legendary.species).biome
			local strip = WorldLayout.biome(biome)
			local along = (-legendary.position.Z - strip.start) / strip.length

			expect(along >= LegendaryConfig.From and along <= LegendaryConfig.To).toBe(true)
			expect(math.abs(legendary.position.X) < strip.width / 2).toBe(true)
			-- As high as the beasts of the biomes, whose middle is over the ground.
			expect(legendary.position.Y).toBe(h.ctx.Beasts.all()[1].position.Y)
		end
	end)

	it("gives it the mutation it rolls", function()
		local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
		jest.spyOn(SpawnRules, "rollMutation").mockReturnValue("Crystal")

		expect(beast(spawnNow()).mutation).toBe("Crystal")
	end)
end)

describe("Legendary when the next one comes", function()
	it("vanishes the sleeping one when the next one comes", function()
		local player = ServerHarness.enter(h, FIRST_USER, SPAWN)
		local old = spawnNow()

		ServerHarness.step(h, toDawn())
		local new = assert(h.ctx.Legendary.current(), "expected a Legendary")

		expect(new).never.toBe(old)
		expect(beast(old).state).toBe("Gone")
		expect(beast(new).state).toBe("Sleeping")
		expect(toldTo(player)).toEqual(viewOf(new))
	end)

	it("leaves 600 and 900 s in turns between one and the next", function()
		local last, gaps = nil :: number?, {}
		for _ = 1, 5 do
			ServerHarness.step(h, toDawn())
			expect(h.ctx.Legendary.current()).never.toBeNil()
			if last then
				table.insert(gaps, h.clock:now() - last)
			end
			last = h.clock:now()
		end
		expect(gaps[1] + gaps[2]).toBe(1500)
		expect({ gaps[3], gaps[4] }).toEqual({ gaps[1], gaps[2] })
		expect(math.min(gaps[1], gaps[2])).toBe(600)
	end)

	it("keeps its hour when a trial brought one before", function()
		ServerHarness.step(h, toDawn() - 5)
		local id = spawnNow()
		ServerHarness.step(h, 5)
		expect(h.ctx.Legendary.current()).never.toBe(id)
	end)
end)

describe("Legendary that a player got to when the next one comes", function()
	it("keeps the one a player is carrying when the next one comes", function()
		local player, session = ServerHarness.enter(h, FIRST_USER, SPAWN)
		local caught = spawnNow()
		hold(session, caught)
		local finished = ServerHarness.act(h, session, "CaptureFinish", { beastId = caught })
		-- The next one comes in the same instant, before any frame.
		local new = spawnNow()

		expect(finished.ok).toBe(true)
		expect(beast(caught).state).toBe("Carried")
		expect(h.ctx.Trip.cargoOf(session)).toEqual({ caught })
		expect(beast(new).state).toBe("Sleeping")
		expect(h.ctx.Legendary.current()).toBe(new)
		expect(toldTo(player)).toEqual(viewOf(new))
	end)

	it("lets a loose one go on its way when the next one comes", function()
		local player, session = ServerHarness.enter(h, FIRST_USER, SPAWN)
		local caught = spawnNow()
		hold(session, caught)
		ServerHarness.act(h, session, "CaptureFinish", { beastId = caught })
		ServerHarness.die(h, player)
		local before = beast(caught).state

		local new = spawnNow()

		expect(before).toBe("Loose")
		expect(beast(caught).state).toBe("Loose")
		expect(beast(new).state).toBe("Sleeping")
		expect(h.ctx.Legendary.current()).toBe(new)
	end)

	it("tells who was holding next to it that it vanished, not that somebody got it", function()
		local _, session = ServerHarness.enter(h, FIRST_USER, SPAWN)
		local old = spawnNow()
		hold(session, old)
		spawnNow()

		local finished = ServerHarness.act(h, session, "CaptureFinish", { beastId = old })

		expect(finished).toEqual({ ok = false, code = "vanished" })
	end)
end)

describe("Legendary and the players", function()
	it("lets only a player with its biome open capture it", function()
		local LegendaryRules = require(ReplicatedStorage.Shared.Rules.LegendaryRules)
		jest.spyOn(LegendaryRules, "pick").mockReturnValue("Swamp")
		local _, session = ServerHarness.enter(h, FIRST_USER, SPAWN)
		local id = spawnNow()
		local at = beast(id).position + Vector3.new(0, 2, 2)
		h.ctx.Movement.teleport(session, CFrame.new(at))

		local closed = ServerHarness.act(h, session, "CaptureStart", { beastId = id })
		h.ctx.Biomes.open(session, "Swamp")
		local opened = ServerHarness.act(h, session, "CaptureStart", { beastId = id })

		expect(closed).toEqual({ ok = false, code = "locked" })
		expect(opened.ok).toBe(true)
	end)

	it("tells every session that it is gone once a player captures it", function()
		local _, session = ServerHarness.enter(h, FIRST_USER, SPAWN)
		local other = ServerHarness.enter(h, SECOND_USER, SPAWN)
		local id = spawnNow()
		expect(toldTo(other)).toEqual(viewOf(id))

		hold(session, id)
		ServerHarness.act(h, session, "CaptureFinish", { beastId = id })

		expect(h.ctx.Legendary.current()).toBeNil()
		expect(toldTo(other)).toBeNil()
	end)

	it("tells a player who joins late where it is", function()
		local id = spawnNow()
		ServerHarness.step(h, toDawn() / 2)

		local late = ServerHarness.enter(h, LATE_USER, SPAWN)

		expect(toldTo(late)).toEqual(viewOf(id))
	end)
end)

describe("Legendary among the obstacles", function()
	it("never comes inside a rock nor on the run of a wild beast", function()
		local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
		local seed = SpawnRules.seedOf(h.ctx.deps)
		for _ = 1, 200 do
			local beastId = spawnNow()
			local at = beast(beastId).position
			local blocked =
				SpawnRules.blocked(seed, BeastRegistry.get(beast(beastId).species).biome)
			for _, zone in blocked do
				expect(WorldLayout.inRectangle({ x = at.X, z = at.Z }, zone.center, zone.size)).toBe(
					false
				)
			end
		end
	end)
end)
