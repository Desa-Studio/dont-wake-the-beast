--!strict
-- Tests for Trip, what the others see a player do: the attribute `Act` of the Player says that they
-- capture or calm, and never stays behind once they do not (spec 005, C03).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local SPECIES = "meadow_common"
local MEADOW = Vector3.new(0, 3, -200)
local A, B = 8000000001, 8000000002
local FRAME_SECONDS = 1 / 60

local h: ServerHarness.Harness

local function act(session: Session, name: string, args: Context.ActionArgs): Context.ActionResult
	return ServerHarness.act(h, session, name, args)
end

local function shown(player: Player): unknown
	return player:GetAttribute("Act")
end

-- A player next to a beast they have started to capture.
local function capturing(userId: number): (Player, Session, string)
	local spot = MEADOW + Vector3.new((userId - A) * 40, 0, 0)
	local player, session = ServerHarness.enter(h, userId, spot)
	local beastId = h.ctx.Beasts.spawn(SPECIES, spot + Vector3.new(0, 0, 2))
	expect(act(session, "CaptureStart", { beastId = beastId }).ok).toBe(true)
	return player, session, beastId
end

-- A player who carries a beast whose bar a Calm raises.
local function carrying(userId: number): (Player, Session)
	local player, session, beastId = capturing(userId)
	h.clock:advance(2)
	expect(act(session, "CaptureFinish", { beastId = beastId }).ok).toBe(true)
	ServerHarness.run(h, 10)
	return player, session
end

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Trip Act of a capture", function()
	it("shows it from its start until the beast is in arms", function()
		local player, session, beastId = capturing(A)
		expect(shown(player)).toBe("capture")
		act(session, "CaptureFinish", { beastId = beastId })
		-- Too soon: the hold goes on.
		expect(shown(player)).toBe("capture")
		h.clock:advance(2)
		act(session, "CaptureFinish", { beastId = beastId })
		expect(shown(player)).toBeNil()
	end)

	it("shows none for a capture that is refused", function()
		local player, session = ServerHarness.enter(h, A, MEADOW)
		local far = h.ctx.Beasts.spawn(SPECIES, MEADOW + Vector3.new(60, 0, 0))
		expect(act(session, "CaptureStart", { beastId = far }).ok).toBe(false)
		expect(shown(player)).toBeNil()
	end)

	it("ends it when it is cancelled and when the player walks out of reach", function()
		local player, session = capturing(A)
		act(session, "CaptureCancel", {})
		expect(shown(player)).toBeNil()

		local other = capturing(B)
		ServerHarness.moveTo(h, other, MEADOW + Vector3.new(0, 0, 90))
		ServerHarness.step(h, FRAME_SECONDS)
		expect(shown(other)).toBeNil()
	end)
end)

describe("Trip Act of a capture that others end", function()
	it("ends it when somebody else takes the beast", function()
		local slow, _, beastId = capturing(A)
		local _, quick = ServerHarness.enter(h, B, MEADOW + Vector3.new(3, 0, 0))
		expect(act(quick, "CaptureStart", { beastId = beastId }).ok).toBe(true)
		h.clock:advance(2)
		expect(act(quick, "CaptureFinish", { beastId = beastId }).ok).toBe(true)
		ServerHarness.step(h, FRAME_SECONDS)
		expect(shown(slow)).toBeNil()
	end)

	it("ends it when the player dies or leaves", function()
		local player = capturing(A)
		ServerHarness.die(h, player)
		task.wait()
		expect(shown(player)).toBeNil()

		local leaver = capturing(B)
		h.players:leave(leaver)
		expect(shown(leaver)).toBeNil()
	end)
end)

describe("Trip Act of a Calm", function()
	it("shows it until it completes", function()
		local player, session = carrying(A)
		expect(act(session, "CalmStart", {}).ok).toBe(true)
		expect(shown(player)).toBe("calm")
		ServerHarness.run(h, 3)
		expect(shown(player)).toBeNil()
	end)

	it("ends it when it is cancelled, when the player moves and when they die", function()
		local player, session = carrying(A)
		act(session, "CalmStart", {})
		act(session, "CalmCancel", {})
		expect(shown(player)).toBeNil()

		act(session, "CalmStart", {})
		ServerHarness.moveTo(h, player, MEADOW + Vector3.new(5, 0, 0))
		ServerHarness.step(h, FRAME_SECONDS)
		expect(shown(player)).toBeNil()

		ServerHarness.run(h, 1)
		expect(act(session, "CalmStart", {}).ok).toBe(true)
		ServerHarness.die(h, player)
		task.wait()
		expect(shown(player)).toBeNil()
	end)
end)
