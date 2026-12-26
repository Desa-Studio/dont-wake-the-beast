--!strict
-- Tests for Tutorial, the Golden Snorehorn of who comes back another day without having brought it (spec 013): it
-- still waits, but the tutorial is over for them: nothing of the screen is hidden.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local TutorialSteps = require(ReplicatedStorage.Tests.server.CrossCutting.TutorialSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 7701

local h: ServerHarness.Harness
local player: Player
local session: Context.Session

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	player, session = TutorialSteps.enter(h, USER_ID, TutorialRules.STEPS, {
		beasts = PenSteps.beasts(1, Config.RareSpecies),
		collection = { [Config.RareSpecies] = { Normal = true } },
		speed = 150,
	})
	TutorialSteps.settle(h)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function mine(): Beast.Record?
	for _, beast in h.ctx.Beasts.all() do
		local isMine = beast.laidFor == USER_ID and beast.mutation ~= nil
		if beast.state == "Sleeping" and isMine then
			return beast
		end
	end
	return nil
end

local function told(): unknown
	return ServerHarness.lastState(h, player, "golden")
end

describe("Who comes back without the golden one", function()
	it("is told where it sleeps, and of no tutorial", function()
		local beast = assert(mine(), "expected the golden one")
		expect(beast.mutation).toBe("Golden")
		expect(told()).toEqual({ x = beast.position.X, z = beast.position.Z })
		expect(ServerHarness.stateCount(h, player, "tutorial")).toBe(0)
	end)

	it("hears no more of it once it is home, and collects its coins in the collection", function()
		local beast = assert(mine(), "expected the golden one")
		h.ctx.Movement.teleport(session, CFrame.new(beast.position + Vector3.new(2, 2, 0)))
		TutorialSteps.capture(h, session, beast)
		TutorialSteps.settle(h)
		expect(told()).toBeNil()
		TutorialSteps.deliver(h, session)

		expect(told()).toBeNil()
		expect(mine()).toBeNil()
		expect(h.ctx.Wallet.balanceOf(session)).toBe(0)
		local due = assert(session.profile, "expected a profile").collectionDue
		expect(due).toEqual({ [Config.RareSpecies] = { Golden = true } })
	end)

	it("hears no more of it after a while", function()
		ServerHarness.run(h, Config.GoldenSeconds + 1)
		expect(told()).toBeNil()
		expect(mine()).toBeNil()
	end)
end)

describe("Who comes back without the golden one and their goals", function()
	it("keeps it when they collect a goal meanwhile, though they are capturing it", function()
		local beast = assert(mine(), "expected the golden one")
		h.ctx.Movement.teleport(session, CFrame.new(beast.position + Vector3.new(2, 2, 0)))
		local args = { beastId = beast.id }
		assert(ServerHarness.act(h, session, "CaptureStart", args).ok, "expected a capture")
		-- What collecting the first goal leaves.
		assert(session.profile, "expected a profile").goalsDone = 1
		ServerHarness.run(h, 2.2)
		expect(ServerHarness.act(h, session, "CaptureFinish", args).ok).toBe(true)
		TutorialSteps.settle(h)
		TutorialSteps.deliver(h, session)

		local pen = h.ctx.Pen.entriesOf(session)
		expect(pen[#pen].mutation).toBe("Golden")
	end)

	it("has none if they had collected one when they came", function()
		local other = USER_ID + 1
		TutorialSteps.enter(h, other, TutorialRules.STEPS, {
			beasts = PenSteps.beasts(1, Config.RareSpecies),
			collection = { [Config.RareSpecies] = { Normal = true } },
			goalsDone = 1,
		})
		TutorialSteps.settle(h)
		for _, beast in h.ctx.Beasts.all() do
			expect(beast.laidFor == other and beast.mutation ~= nil).toBe(false)
		end
	end)
end)
