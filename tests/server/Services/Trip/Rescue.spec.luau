--!strict
-- Tests for Trip, a beast saved at the last moment by another player: the rest of the server hears of it, now
-- and then (spec 010, Q).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local HelpConfig = require(ReplicatedStorage.Shared.Config.Help)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local HelpSteps = require(ReplicatedStorage.Tests.server.Services.Trip.HelpSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local ANA, BEN, CAM, DAN = HelpSteps.ANA, HelpSteps.BEN, HelpSteps.CAM, HelpSteps.DAN
-- A bar that wakes up in under three seconds, and one that has time.
local LAST, CALM = 5, 25
local NEWS =
	table.freeze({ kind = "rescue", helper = "Kid2", carrier = "Kid1", species = "meadow_common" })

local h: ServerHarness.Harness
local players: { [number]: Player }
local sessions: { [number]: Session }

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	players, sessions = {}, {}
	for _, userId in { ANA, BEN, CAM, DAN } do
		players[userId], sessions[userId] = HelpSteps.enter(h, userId)
	end
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- `helper` calms the beast of `carrier`, whose bar gets to `value` first.
local function save(helper: number, carrier: number, value: number)
	if #h.ctx.Trip.cargoOf(sessions[carrier]) == 0 then
		HelpSteps.carry(h, sessions[carrier])
	end
	HelpSteps.fallTo(h, sessions[carrier], value)
	h.ctx.Trip.refillCalm(sessions[helper])
	local args = { targetUserId = carrier }
	assert(ServerHarness.act(h, sessions[helper], "CalmStart", args).ok, "expected a Calm")
	ServerHarness.run(h, TripConfig.CalmSeconds + 0.3)
	h.ctx.Trip.cancel(sessions[carrier])
end

local function heard(userId: number): { any }
	return HelpSteps.notices(h, players[userId], "rescue")
end

describe("Trip, a beast saved at the last moment", function()
	it("is news for the rest, and not for the two who lived it", function()
		save(BEN, ANA, LAST)
		expect({ heard(CAM), heard(DAN) }).toEqual({ { NEWS }, { NEWS } })
		expect({ #heard(ANA), #heard(BEN) }).toEqual({ 0, 0 })
	end)

	it("is no news with time to spare, nor by the player who carried it", function()
		save(BEN, ANA, CALM)
		HelpSteps.carry(h, sessions[CAM])
		HelpSteps.fallTo(h, sessions[CAM], LAST)
		assert(ServerHarness.act(h, sessions[CAM], "CalmStart", {}).ok, "expected a Calm")
		ServerHarness.run(h, TripConfig.CalmSeconds + 0.3)
		expect(#heard(DAN)).toBe(0)
	end)

	it.each({ "night", "giant" })("is no news while the %s holds the bar", function(cause: string)
		HelpSteps.carry(h, sessions[ANA])
		HelpSteps.fallTo(h, sessions[ANA], LAST)
		h.ctx.Trip.hold(sessions[ANA], cause, true)
		local args = { targetUserId = ANA }
		assert(ServerHarness.act(h, sessions[BEN], "CalmStart", args).ok, "expected a Calm")
		ServerHarness.run(h, TripConfig.CalmSeconds + 0.3)
		expect(#heard(DAN)).toBe(0)
	end)
end)

describe("Trip, a beast calmed at home", function()
	it("is no news: it waits there for room in the pen, and does not wake up", function()
		local ana, pen = sessions[ANA], h.ctx.Pen
		while pen.countOf(ana) < pen.capacityOf(ana) do
			pen.admit(ana, { species = "meadow_common" })
		end
		HelpSteps.carry(h, ana)
		HelpSteps.fallTo(h, ana, LAST)
		local plot = assert(h.ctx.World.plotOf(ana), "expected a plot")
		local center = WorldLayout.plot(plot).delivery.center
		h.ctx.Movement.teleport(ana, CFrame.new(center.x, 3, center.z))
		h.ctx.Movement.teleport(sessions[BEN], CFrame.new(center.x + 4, 3, center.z))
		ServerHarness.run(h, 0.3)
		local args = { targetUserId = ANA }
		assert(ServerHarness.act(h, sessions[BEN], "CalmStart", args).ok, "expected a Calm")
		ServerHarness.run(h, TripConfig.CalmSeconds + 0.3)
		expect({ #HelpSteps.notices(h, players[ANA], "helped"), #heard(DAN) }).toEqual({ 1, 0 })
	end)
end)

describe("Trip, how often a rescue is news", function()
	it("is once a minute for all the server", function()
		save(BEN, ANA, LAST)
		h.clock:advance(1)
		save(CAM, BEN, LAST)
		expect(#heard(DAN)).toBe(1)
		ServerHarness.run(h, HelpConfig.NewsSeconds)
		save(CAM, BEN, LAST)
		expect(#heard(DAN)).toBe(2)
	end)

	it("is once in a while for the same two, whoever saves", function()
		save(BEN, ANA, LAST)
		ServerHarness.run(h, HelpConfig.NewsSeconds)
		save(ANA, BEN, LAST)
		expect(#heard(DAN)).toBe(1)
	end)
end)
