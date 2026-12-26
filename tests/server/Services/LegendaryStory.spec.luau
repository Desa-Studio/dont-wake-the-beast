--!strict
-- Tests for Legendary, its story: the whole server hears who caught it, that it got away and where, and
-- who got it home (spec 007, J1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local LegendaryConfig = require(ReplicatedStorage.Shared.Config.Legendary)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local FIRST_USER, SECOND_USER = 8000000001, 8000000002
local SPAWN = Vector3.new(0, 3, 0)
-- One step long enough for PlayerStateSync to send what changed.
local SEND_SECONDS = 0.25

local h: ServerHarness.Harness
local hunter: Player
local hunterSession: Session
local other: Player
local beastId: string

beforeEach(function()
	jest.resetModules()
	local LegendaryRules = require(ReplicatedStorage.Shared.Rules.LegendaryRules)
	jest.spyOn(LegendaryRules, "pick").mockReturnValue("Meadow")
	h = ServerHarness.boot()
	hunter, hunterSession = ServerHarness.enter(h, FIRST_USER, SPAWN)
	other = ServerHarness.enter(h, SECOND_USER, SPAWN)
	beastId = assert(h.ctx.Legendary.spawnNow(), "expected a Legendary")
end)

afterEach(function()
	jest.restoreAllMocks()
	ServerHarness.destroy(h)
end)

-- What the client of the player who only watches was told last, without its number.
local function heard(): { [string]: unknown }?
	ServerHarness.step(h, SEND_SECONDS)
	-- Reason: Legendary publishes a Types/Biome.LegendaryStory under this key.
	local story = ServerHarness.lastState(h, other, "legendaryStory") :: any
	if story == nil then
		return nil
	end
	local copy = table.clone(story)
	copy.number = nil
	return copy
end

-- The player of `session` goes to the Legendary and catches it.
local function catch(session: Session)
	local beast = assert(h.ctx.Beasts.get(beastId), "expected the Legendary")
	h.ctx.Movement.teleport(session, CFrame.new(beast.position + Vector3.new(0, 2, 2)))
	ServerHarness.act(h, session, "CaptureStart", { beastId = beastId })
	h.clock:advance(TripConfig.CaptureHoldSeconds)
	assert(ServerHarness.act(h, session, "CaptureFinish", { beastId = beastId }).ok, "no capture")
end

local CAUGHT = { stage = "caught", species = "meadow_legendary", who = "Kid1" }

describe("Legendary, its story", function()
	it("tells everybody who caught it", function()
		expect(heard()).toBeNil()
		catch(hunterSession)
		expect(heard()).toEqual(CAUGHT)
	end)

	it("tells where it got away, once, and who caught it then", function()
		catch(hunterSession)
		ServerHarness.die(h, hunter)
		expect(heard()).toEqual({
			stage = "escaped",
			species = "meadow_legendary",
			who = "Kid1",
			biome = "Meadow",
		})
		-- The same player loses another beast while it still runs: that is no news of the Legendary.
		local escaped = ServerHarness.stateCount(h, other, "legendaryStory")
		h.ctx.Trip.BeastEscaped:Fire(hunterSession, beastId)
		h.ctx.Trip.TripEnded:Fire(hunterSession, "lost", 0)
		ServerHarness.step(h, SEND_SECONDS)
		expect(ServerHarness.stateCount(h, other, "legendaryStory")).toBe(escaped)

		local second = assert(h.ctx.PlayerSession.get(other), "expected a session")
		catch(second)
		expect((heard() :: any).who).toBe("Kid2")
	end)

	it("tells who got it home, and nothing more of it after", function()
		catch(hunterSession)
		local plot = assert(h.ctx.World.plotOf(hunterSession), "expected a plot")
		local home = WorldLayout.plot(plot).delivery.center
		h.ctx.Movement.teleport(hunterSession, CFrame.new(home.x, 3, home.z))
		ServerHarness.run(h, 1)
		expect(heard()).toEqual({
			stage = "home",
			species = "meadow_legendary",
			who = "Kid1",
			plot = plot,
		})
	end)

	it("says nothing of a beast that is no Legendary", function()
		beastId = h.ctx.Beasts.spawn("meadow_common", SPAWN)
		catch(hunterSession)
		expect(heard()).toBeNil()
	end)
end)

describe("Legendary that got away", function()
	it("stays loose three times as long as the others", function()
		catch(hunterSession)
		ServerHarness.die(h, hunter)
		ServerHarness.run(h, LegendaryConfig.LooseSeconds - 1)
		expect((h.ctx.Beasts.get(beastId) :: any).state).toBe("Loose")
		ServerHarness.run(h, 1.5)
		expect((h.ctx.Beasts.get(beastId) :: any).state).toBe("Gone")
	end)
end)
