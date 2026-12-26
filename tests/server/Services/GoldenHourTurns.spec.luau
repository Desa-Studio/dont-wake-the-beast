--!strict
-- Tests for the beasts that sleep already as a Golden Hour begins (spec 012, AS): within its first minute, and one by
-- one, one of every three has a mutation, but for those somebody may have picked.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.GoldenHour)
local Switches = require(ReplicatedStorage.Shared.Config.Switches)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)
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
local KEY = Switches.Keys.GoldenHour
local TURNS = Config.Turns

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	-- Of the beasts the server starts with, none has a mutation.
	local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
	jest.spyOn(SpawnRules, "rollMutation").mockReturnValue(nil)
	-- A Golden Moon has its own spec (GoldenMoonTurns).
	local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
	jest.spyOn(NightRules, "moonOf").mockReturnValue(nil)
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function switchOn()
	h.switches:publish({ [KEY] = true })
	ServerHarness.step(h, 0)
end

-- Lets the clock get to `seconds` after the next hour begins, or before it, in one frame.
local function goTo(seconds: number)
	local startsAt = GoldenHourRules.spanOf(h.clock:now())
	ServerHarness.step(h, startsAt + seconds - h.clock:now())
end

-- A player for whom no star falls: they still learn the game.
local function enter(): Player
	local player, session = ServerHarness.enter(h, USER, SPAWN)
	assert(session.profile, "expected a profile").tutorialStep = 0
	return player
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

describe("The beasts asleep as the Golden Hour begins", function()
	it("stay as they are with it switched off, and until it begins", function()
		goTo(-1)
		ServerHarness.run(h, TURNS.ForSeconds + 1)
		expect(#mutated()).toBe(0)

		switchOn()
		goTo(-20)
		ServerHarness.run(h, 19)
		expect(#mutated()).toBe(0)
	end)

	it("turn one by one until every biome has one of every three, within the minute", function()
		switchOn()
		goTo(-0.5)
		local before = 0
		for _ = 1, TURNS.ForSeconds * 5 do
			ServerHarness.step(h, 0.2)
			local now = #mutated()
			expect(now - before <= 1).toBe(true)
			before = now
		end
		local _, byBiome = mutated()
		for _, biome in WorldLayout.biomes() do
			expect({ biome, byBiome[biome] }).toEqual({ biome, 4 })
		end
	end)

	it("turn too when it is switched on in the middle of it", function()
		goTo(1800)
		switchOn()
		ServerHarness.run(h, TURNS.ForSeconds)
		expect(#mutated()).toBe(20)
	end)
end)

describe("The Golden Hour past its first minute", function()
	it("turns no more, whatever is captured", function()
		switchOn()
		goTo(0)
		ServerHarness.run(h, TURNS.ForSeconds + 1)
		for _, record in mutated() do
			h.ctx.Beasts.apply(record.id, "Vanished")
		end
		ServerHarness.run(h, 30)
		expect(#mutated()).toBe(0)
	end)

	it("turns no more once it is switched off", function()
		switchOn()
		goTo(0)
		ServerHarness.run(h, TURNS.FirstSeconds + 5)
		local before = #mutated()
		expect(before).toBeGreaterThan(0)
		h.switches:publish({})
		ServerHarness.run(h, 30)
		expect(#mutated()).toBe(before)
	end)
end)

describe("The beasts that do not turn", function()
	it("are those near a player", function()
		local player = enter()
		local near: { [string]: boolean } = {}
		local count = 0
		-- Beside the first beast of Meadow.
		local here = h.ctx.Beasts.all()[1].position + Vector3.new(6, 2, 0)
		ServerHarness.moveTo(h, player, here)
		switchOn()
		goTo(0)
		for _, record in h.ctx.Beasts.all() do
			if ((record.position - here) * Vector3.new(1, 0, 1)).Magnitude <= TURNS.ClearStuds then
				near[record.id] = true
				count += 1
			end
		end
		expect(count).toBeGreaterThan(0)
		ServerHarness.run(h, TURNS.ForSeconds)
		local found = mutated()
		expect(#found).toBeGreaterThan(15)
		for _, record in found do
			expect(near[record.id]).toBeNil()
		end
	end)
end)

describe("The beasts the hour may not turn", function()
	it("are the one a star comes for and the one somebody holds", function()
		local HourTurnRules = require(ReplicatedStorage.Shared.Rules.HourTurnRules)
		local asked: ((record: Beast.Record) -> boolean)? = nil
		jest.spyOn(HourTurnRules, "next")
			.mockImplementation(function(_records: unknown, _biome: unknown, _roll: unknown, canTurn: any): nil
				asked = canTurn
				return nil
			end)
		local player = enter()
		switchOn()
		goTo(0)
		assert(h.ctx.Wonders.callStar(), "expected a star")
		ServerHarness.run(h, TURNS.FirstSeconds + 1)
		local star = ServerHarness.lastState(h, player, "star") :: { id: string }
		local held: string? = nil
		local may = assert(asked, "expected it to ask")
		jest.spyOn(h.ctx.Trip, "isCapturing").mockImplementation(function(beastId: string): boolean
			return beastId == held
		end)
		local free = {}
		for _, record in h.ctx.Beasts.all() do
			if may(record) then
				table.insert(free, record)
			else
				expect(record.id).toBe(star.id)
			end
		end
		expect(may(assert(h.ctx.Beasts.get(star.id), "expected its beast"))).toBe(false)
		held = free[1].id
		expect({ may(free[1]), may(free[2]) }).toEqual({ false, true })
	end)
end)

describe("A beast that turns into a Crystal or a Shadow", function()
	it("is told to all, as any other", function()
		local HourTurnRules = require(ReplicatedStorage.Shared.Rules.HourTurnRules)
		jest.spyOn(HourTurnRules, "mutationFor").mockReturnValue("Crystal")
		local player = enter()
		switchOn()
		goTo(0)
		ServerHarness.run(h, TURNS.ForSeconds + 1)
		local wonders = ServerHarness.lastState(h, player, "wonders") :: { any }
		expect(#wonders).toBe(20)
		expect({ wonders[1].kind, wonders[1].fell }).toEqual({ "Crystal", false })
	end)
end)
