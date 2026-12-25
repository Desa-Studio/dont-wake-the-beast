--!strict
-- Tests for Beasts, strays: after every other night a Common of the next biome sleeps at the end of each biome but
-- the last one, and who has that biome open may capture it (spec 007, J1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local NightConfig = require(ReplicatedStorage.Shared.Config.Night)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local StarRules = require(ReplicatedStorage.Shared.Rules.StarRules)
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

type Session = Context.Session

local USER = 8000000001
local SPAWN = Vector3.new(0, 3, 0)

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot({ world = true })
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- Lets the clock get past the next dawn, to the day, and returns the number of that night.
local function nextDawn(): number
	local night = NightRules.at(h.clock:now())
	ServerHarness.step(h, night.endsAt + NightConfig.DawnSeconds + 0.5 - h.clock:now())
	return night.index
end

-- The same until a dawn that brings strays.
local function dawn()
	repeat
		local index = nextDawn()
	until NightRules.bringsStray(index)
end

-- The strays that sleep now, by the biome they wandered into.
local function strays(): { [string]: Beast.Record }
	local found = {}
	for _, record in h.ctx.Beasts.all() do
		if record.stray and record.state == "Sleeping" then
			assert(found[record.stray] == nil, `two strays in {record.stray}`)
			found[record.stray] = record
		end
	end
	return found
end

-- The player of `session` stands by `beast` and holds until it is theirs.
local function capture(session: Session, beast: Beast.Record): Context.ActionResult
	h.ctx.Movement.teleport(session, CFrame.new(beast.position + Vector3.new(0, 2, 2)))
	local started = ServerHarness.act(h, session, "CaptureStart", { beastId = beast.id })
	if not started.ok then
		return started
	end
	h.clock:advance(TripConfig.CaptureHoldSeconds)
	return ServerHarness.act(h, session, "CaptureFinish", { beastId = beast.id })
end

describe("Strays", function()
	it(
		"come at dawn, one Common of the next biome at the end of each biome but the last",
		function()
			expect(next(strays())).toBeNil()
			dawn()
			local found, order = strays(), WorldLayout.biomes()
			for index, biome in order do
				local stray = found[biome]
				if index == #order then
					expect(stray).toBeNil()
					continue
				end
				local species = BeastRegistry.get(stray.species)
				expect({ species.biome, species.rarity }).toEqual({ order[index + 1], "Common" })
				expect({ stray.size, stray.mutation }).toEqual({ "Small" })
				local strip = WorldLayout.biome(biome)
				local along = (-stray.position.Z - strip.start) / strip.length
				expect(along >= NightConfig.StrayFrom and along <= NightConfig.StrayTo).toBe(true)
			end
		end
	)

	it(
		"go with the next night if nobody caught them, and others come with the one after",
		function()
			dawn()
			local old = strays().Meadow
			nextDawn()
			expect((h.ctx.Beasts.get(old.id) :: any).state).toBe("Gone")
			expect(next(strays())).toBeNil()
			nextDawn()
			expect(strays().Meadow.id).never.toBe(old.id)
		end
	)

	it("never sleep there when a star falls, which would turn one", function()
		dawn()
		local now = h.clock:now()
		expect(StarRules.nextFall(now) > NightRules.at(now).endsAt).toBe(true)
	end)

	it("show the client where each one wandered into", function()
		dawn()
		local stray = strays().Meadow
		local model = assert(h.root:FindFirstChild(stray.id, true), "expected its model")
		expect(model:GetAttribute("Stray")).toBe("Meadow")
	end)
end)

describe("Strays as they come", function()
	it("block nobody, as any other newborn beast", function()
		dawn()
		local model = assert(h.root:FindFirstChild(strays().Meadow.id, true), "expected its model")
		local body = assert((model :: Model).PrimaryPart, "expected its body")
		expect(body.CanCollide).toBe(false)
		ServerHarness.run(h, 4)
		expect(body.CanCollide).toBe(true)
	end)
end)

describe("Strays and the closed biomes", function()
	it("are for who has their biome closed, and no other beast of it is", function()
		local _, session = ServerHarness.enter(h, USER, SPAWN)
		dawn()
		local native: Beast.Record? = nil
		for _, record in h.ctx.Beasts.all() do
			if record.species == "swamp_common" and record.stray == nil then
				native = record
			end
		end
		expect(capture(session, assert(native, "expected a beast of Swamp"))).toEqual({
			ok = false,
			code = "locked",
		})
		expect(capture(session, strays().Meadow).ok).toBe(true)
	end)

	it("are not for who has closed the biome they wandered into", function()
		local _, session = ServerHarness.enter(h, USER, SPAWN)
		dawn()
		expect(capture(session, strays().Swamp)).toEqual({ ok = false, code = "locked" })
	end)
end)

describe("Strays that somebody took", function()
	it("stay so once somebody lost them, and live on after the next dawn", function()
		local player, session = ServerHarness.enter(h, USER, SPAWN)
		local _, second = ServerHarness.enter(h, USER + 1, SPAWN)
		dawn()
		local stray = strays().Meadow
		-- In the next night, when no bar falls.
		local night = NightRules.at(h.clock:now())
		ServerHarness.step(h, night.startsAt + 1 - h.clock:now())
		expect(capture(session, stray).ok).toBe(true)
		nextDawn()
		expect((h.ctx.Beasts.get(stray.id) :: any).state).toBe("Carried")
		ServerHarness.die(h, player)
		local loose = assert(h.ctx.Beasts.get(stray.id), "expected the stray")
		expect(loose.state).toBe("Loose")
		expect(capture(second, loose).ok).toBe(true)
	end)

	it("count for the collection once home", function()
		local _, session = ServerHarness.enter(h, USER, SPAWN)
		dawn()
		capture(session, strays().Meadow)
		local plot = assert(h.ctx.World.plotOf(session), "expected a plot")
		local home = WorldLayout.plot(plot).delivery.center
		h.ctx.Movement.teleport(session, CFrame.new(home.x, 3, home.z))
		ServerHarness.run(h, 1)
		expect(assert(session.profile).collection.swamp_common).never.toBeNil()
	end)
end)
