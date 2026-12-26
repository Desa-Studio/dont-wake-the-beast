--!strict
-- Tests for Tutorial, the Golden Snorehorn that waits for who has just done the steps (spec 013): their first
-- mutation and the first beast that may wake up in their arms.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local TutorialSteps = require(ReplicatedStorage.Tests.server.CrossCutting.TutorialSteps)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local GuardSteps = require(ReplicatedStorage.Tests.server.Services.GuardSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 7501
local DONE = TutorialRules.STEPS
local GOLDEN, BRING = `{DONE} golden`, `{DONE} bring`

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- What is saved of who has just done the steps, and `more`.
local function graduate(more: PenSteps.Saved?): PenSteps.Saved
	local saved: PenSteps.Saved = {
		beasts = PenSteps.beasts(1, Config.RareSpecies),
		collection = { [Config.RareSpecies] = { Normal = true } },
		speed = 150,
	}
	for field, value in more or {} do
		saved[field] = value
	end
	return saved
end

-- A player who does the last step now, with `more` saved.
local function enter(userId: number, more: PenSteps.Saved?): (Player, Context.Session)
	local saved = graduate(more)
	saved.coins = 100
	local player, session = TutorialSteps.enter(h, userId, DONE - 1, saved)
	TutorialSteps.upgrade(h, session)
	return player, session
end

-- The golden ones laid for anybody that sleep: the goals lay others.
local function laid(): { Beast.Record }
	local found = {}
	for _, beast in h.ctx.Beasts.all() do
		if beast.state == "Sleeping" and beast.laidFor and beast.mutation then
			table.insert(found, beast)
		end
	end
	return found
end

describe("The Golden Snorehorn after the last step", function()
	it("comes as the first upgrade is bought, and ends the tutorial once it is home", function()
		local player, session = TutorialSteps.enter(h, USER_ID, DONE - 1, graduate({ coins = 100 }))
		TutorialSteps.upgrade(h, session)
		expect(h.ctx.Tutorial.stepOf(session)).toBe(DONE)
		expect(TutorialSteps.shown(h, player)).toBe(GOLDEN)
		local target = TutorialSteps.target(h, player)
		expect({ target.species, target.mutation, target.laidFor }).toEqual({
			Config.RareSpecies,
			"Golden",
			USER_ID,
		})

		TutorialSteps.capturePointed(h, player, session)
		expect(TutorialSteps.shown(h, player)).toBe(BRING)
		TutorialSteps.deliver(h, session)
		expect(TutorialSteps.shown(h, player)).toBe("none")
		expect(#laid()).toBe(0)
		local pen = h.ctx.Pen.entriesOf(session)
		expect(pen[#pen].mutation).toBe("Golden")
	end)
end)

describe("The Golden Snorehorn that waits", function()
	it("does not go away in front of who brings another one first", function()
		local player, session = enter(USER_ID)
		local target = TutorialSteps.target(h, player)
		PenSteps.carry(h, player, session)
		TutorialSteps.settle(h)
		expect(TutorialSteps.shown(h, player)).toBe(BRING)
		expect(laid()[1].id).toBe(target.id)

		TutorialSteps.deliver(h, session)
		expect(TutorialSteps.target(h, player).id).toBe(target.id)
	end)

	it("is one for each of two who come at once", function()
		local one, two = enter(USER_ID), enter(USER_ID + 1)
		expect(#laid()).toBe(2)
		expect(TutorialSteps.target(h, one).laidFor).toBe(USER_ID)
		expect(TutorialSteps.target(h, two).laidFor).toBe(USER_ID + 1)
	end)
end)

describe("The Golden Snorehorn that is lost", function()
	it("may wake up, and comes once more, not for ever", function()
		local player, session = enter(USER_ID, { upgrades = nil })
		for try = 1, Config.GoldenTries do
			expect({ try, TutorialSteps.shown(h, player) }).toEqual({ try, GOLDEN })
			TutorialSteps.capturePointed(h, player, session)
			expect({ try, TutorialSteps.shown(h, player) }).toEqual({ try, BRING })
			CartSteps.untilAwake(h, session, 1)
			TutorialSteps.settle(h)
			expect(h.ctx.Trip.countOf(session)).toBe(0)
		end
		expect(TutorialSteps.shown(h, player)).toBe("none")
		expect(#laid()).toBe(0)
	end)

	it("counts as lost while another one rides in the cart", function()
		local player, session = enter(USER_ID, { rebirths = 0 })
		local lost = TutorialSteps.capturePointed(h, player, session)
		ServerHarness.die(h, player)
		TutorialSteps.settle(h)
		h.players:spawn(player)
		TutorialSteps.capturePointed(h, player, session)
		ServerHarness.die(h, player)
		h.players:spawn(player)
		PenSteps.carry(h, player, session)
		TutorialSteps.settle(h)

		expect(lost.mutation).toBe("Golden")
		expect(TutorialSteps.shown(h, player)).toBe("none")
	end)
end)

describe("The Golden Snorehorn and the time", function()
	it("does not go away under the hand of who is capturing it", function()
		local player, session = enter(USER_ID)
		local beast = TutorialSteps.target(h, player)
		ServerHarness.run(h, Config.GoldenSeconds - 2)
		h.ctx.Movement.teleport(session, CFrame.new(beast.position + Vector3.new(2, 2, 0)))
		local args = { beastId = beast.id }
		assert(ServerHarness.act(h, session, "CaptureStart", args).ok, "expected a capture")
		ServerHarness.run(h, 2.2)
		expect(ServerHarness.act(h, session, "CaptureFinish", args).ok).toBe(true)
		TutorialSteps.settle(h)
		expect(TutorialSteps.shown(h, player)).toBe(BRING)
	end)

	it("does not wait for ever for who does something else", function()
		local player, session = enter(USER_ID)
		ServerHarness.run(h, Config.GoldenSeconds - 5)
		expect(TutorialSteps.shown(h, player)).toBe(GOLDEN)
		-- Who has it in the arms by then brings it home all the same.
		TutorialSteps.capturePointed(h, player, session)
		h.ctx.Trip.setEscapeProtection(session, h.ctx.Trip.cargoOf(session)[1])
		ServerHarness.run(h, 10)
		expect(TutorialSteps.shown(h, player)).toBe(BRING)
		-- Who loses it as late as that has the second try whole.
		ServerHarness.die(h, player)
		TutorialSteps.settle(h)
		expect(TutorialSteps.shown(h, player)).toBe(GOLDEN)
		h.players:spawn(player)
		CartSteps.toPlot(h, session)
		ServerHarness.run(h, Config.GoldenSeconds + 5)
		expect(TutorialSteps.shown(h, player)).toBe("none")
		expect(#laid()).toBe(0)
	end)
end)

describe("The Golden Snorehorn of who goes for it late", function()
	it("does not go away in front of who is near, nor of who is on the way", function()
		local player, session = enter(USER_ID)
		local at = TutorialSteps.target(h, player).position
		ServerHarness.run(h, Config.GoldenSeconds - 1)
		-- From the plaza, too far to be near it.
		local far = Vector3.new(at.X, 3, at.Z + Config.GoldenNear + 40)
		h.ctx.Movement.teleport(session, CFrame.new(far))
		ServerHarness.run(h, 0.6)
		TutorialSteps.walk(h, session, { x = at.X, z = at.Z }, Config.GoldenNear - 10)
		expect(TutorialSteps.shown(h, player)).toBe(GOLDEN)
		ServerHarness.run(h, 20)
		expect(TutorialSteps.shown(h, player)).toBe(GOLDEN)

		h.ctx.Movement.teleport(session, CFrame.new(far))
		ServerHarness.run(h, 5)
		expect(TutorialSteps.shown(h, player)).toBe("none")
	end)

	it("spends no Second Chance and offers none", function()
		h.marketplace:sell("SecondChance")
		local player, session = enter(USER_ID, { secondChances = 1 })
		local beast = TutorialSteps.capturePointed(h, player, session)
		CartSteps.untilAwake(h, session, 1)
		TutorialSteps.settle(h)

		expect(h.ctx.Trip.countOf(session)).toBe(0)
		expect(assert(h.ctx.Beasts.get(beast.id)).state).toBe("Loose")
		expect(ServerHarness.stateCount(h, player, "escape")).toBe(0)
		expect(assert(session.profile, "expected a profile").secondChances).toBe(1)
	end)
end)

describe("The Golden Snorehorn and the mothers", function()
	it("brings no mother after its player", function()
		ServerHarness.destroy(h)
		jest.resetModules()
		h = GuardSteps.boot()
		local player, session = enter(USER_ID, { speed = 1000 })
		TutorialSteps.capturePointed(h, player, session)
		expect(#GuardSteps.guards(h)).toBe(0)
	end)
end)

describe("Who gets no Golden Snorehorn", function()
	local none: { [string]: PenSteps.Saved } = {
		["never brought a Snorehorn"] = {
			beasts = PenSteps.beasts(1, "meadow_common"),
			collection = { meadow_common = { Normal = true } },
		},
		["brought a golden one already"] = {
			collection = { [Config.RareSpecies] = { Normal = true, Golden = true } },
		},
		["collected a goal"] = { goalsDone = 1 },
		["rebirthed already"] = { rebirths = 1 },
		["went on alone"] = { beasts = PenSteps.beasts(Config.GoldenBeasts, "meadow_common") },
	}
	for name, more in none do
		it(`is who {name}`, function()
			local player = enter(USER_ID, more)
			expect(TutorialSteps.shown(h, player)).toBe("none")
			expect(#laid()).toBe(0)
		end)
	end
end)
