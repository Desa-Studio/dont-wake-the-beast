--!strict
-- Tests for Trip, a help asked for while running after who carries the beast: it begins once who helps stands,
-- and reaches as far as the other one runs meanwhile (spec 010, Q-D09).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local HelpConfig = require(ReplicatedStorage.Shared.Config.Help)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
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

local ANA, BEN = HelpSteps.ANA, HelpSteps.BEN
-- One frame of the harness, shorter than the check of Trip.
local FRAME_SECONDS = 1 / 60

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function meter(session: Session): number
	return SleepRules.meterAt(h.ctx.Trip.metersOf(session)[1], h.clock:now())
end

-- How fast the bar of `session` falls now.
local function rateOf(session: Session): number
	return h.ctx.Trip.metersOf(session)[1].rate
end

-- The two run along x, the helper 6 studs behind, `studs` a second; the helper asks for it and takes
-- `seconds` to slide to a stop, slower and slower, while the other one goes on until the helper stands.
-- `walks` is the speed the server knows of the one who carries, who ends `gap` studs away, if given.
local function chase(
	studs: number,
	seconds: number,
	walks: number,
	gap: number?
): (Session, Context.ActionResult)
	local from = HelpSteps.spotOf(ANA)
	local targetPlayer, target = HelpSteps.enter(h, ANA)
	HelpSteps.carry(h, target)
	local helperPlayer, helper = ServerHarness.enter(h, BEN, from - Vector3.new(6, 0, 0))
	HelpSteps.fallTo(h, target, 40)
	local ahead, behind = 0, -6
	local function run(share: number)
		h.ctx.Movement.setWalkFactor(target, walks / MovementConfig.BaseWalkSpeed)
		ahead += studs * FRAME_SECONDS
		behind += studs * share * FRAME_SECONDS
		ServerHarness.moveTo(h, targetPlayer, from + Vector3.new(ahead, 0, 0))
		ServerHarness.moveTo(h, helperPlayer, from + Vector3.new(behind, 0, 0))
		ServerHarness.step(h, FRAME_SECONDS)
	end
	for _ = 1, 10 do
		run(1)
	end
	local answer = ServerHarness.act(h, helper, "CalmStart", { targetUserId = ANA })
	local frames = math.ceil(seconds / FRAME_SECONDS)
	for frame = 1, frames + math.ceil(TripConfig.CalmRestSeconds / FRAME_SECONDS) + 1 do
		run(math.max(0, 1 - frame / frames))
	end
	if gap then
		ServerHarness.moveTo(h, targetPlayer, from + Vector3.new(behind + gap, 0, 0))
	end
	return target, answer
end

describe("Trip Calm for another player, asked for while running after them", function()
	it("begins though the other one got farther than 8 studs meanwhile", function()
		local target, answer = chase(14, 0.3, 14)
		expect(answer.ok).toBe(true)
		ServerHarness.run(h, 0.5)
		expect(rateOf(target)).toBe(0)
		ServerHarness.run(h, 1.8)
		expect(meter(target) > 40).toBe(true)
	end)

	it("begins with who runs at 35 studs a second, and goes on though they stop later", function()
		local target, answer = chase(35, 0.6, 35, 45)
		expect(answer.ok).toBe(true)
		ServerHarness.run(h, 2.3)
		expect(meter(target) > 40).toBe(true)
	end)

	it("does not begin once they are farther than where a help goes on", function()
		local target, answer = chase(48, 1.3, 14)
		expect(answer.ok).toBe(true)
		ServerHarness.run(h, 0.5)
		expect(rateOf(target)).toBeGreaterThan(0)
		ServerHarness.run(h, 1.8)
		expect(meter(target) < 40).toBe(true)
	end)
end)

describe("Trip Calm for another player, asked for again while running", function()
	it("goes on waiting though they are past 8 studs by then", function()
		local from = HelpSteps.spotOf(ANA)
		local targetPlayer, target = HelpSteps.enter(h, ANA)
		HelpSteps.carry(h, target)
		local helperPlayer, helper = ServerHarness.enter(h, BEN, from - Vector3.new(6, 0, 0))
		HelpSteps.fallTo(h, target, 40)
		local answers = {}
		for frame = 1, math.round(2.4 / FRAME_SECONDS) do
			-- Who helps is slower: the other one ends 13 studs ahead.
			local gone = frame * FRAME_SECONDS
			ServerHarness.moveTo(h, targetPlayer, from + Vector3.new(gone * 14, 0, 0))
			ServerHarness.moveTo(h, helperPlayer, from + Vector3.new(gone * 11 - 6, 0, 0))
			ServerHarness.step(h, FRAME_SECONDS)
			if frame % 36 == 3 then
				local args = { targetUserId = ANA }
				table.insert(answers, ServerHarness.act(h, helper, "CalmStart", args).ok)
			end
		end
		expect(answers).toEqual({ true, true, true, true })
		ServerHarness.run(h, 0.5)
		expect(rateOf(target)).toBe(0)
	end)
end)

describe("Trip Calm for another player, asked for from behind", function()
	-- BEN runs after ANA, who goes at `pace` and is `gap` studs ahead for the server: the screen of BEN showed
	-- them within 8, as it draws the others a little late.
	local function ask(pace: number, gap: number): boolean
		local from = HelpSteps.spotOf(ANA)
		local _, target = HelpSteps.enter(h, ANA)
		HelpSteps.carry(h, target)
		local _, helper = ServerHarness.enter(h, BEN, from - Vector3.new(gap, 0, 0))
		HelpSteps.fallTo(h, target, 40)
		h.ctx.Movement.setWalkFactor(target, pace / MovementConfig.BaseWalkSpeed)
		return ServerHarness.act(h, helper, "CalmStart", { targetUserId = ANA }).ok
	end

	it("is taken at the pace of a new player", function()
		expect(ask(14, 11)).toBe(true)
	end)

	it("is taken at 35 studs a second", function()
		expect(ask(35, 17)).toBe(true)
	end)

	it("is not from farther than what the delay explains", function()
		expect(ask(14, 8 + 14 * HelpConfig.LagSeconds + 1)).toBe(false)
	end)
end)
