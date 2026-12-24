--!strict
-- Tests for who says that the prompt of a product closed (E09): its own player, through the network of the
-- game, and what that word is worth: it ends their own wait and gives nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local EscapeSteps = require(ReplicatedStorage.Tests.server.Services.Trip.EscapeSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local CHANCE = "SecondChance"
local PACK = "CoinsSmall"
local OPENED = table.freeze({ ok = true, value = true })
local BUSY = table.freeze({ ok = false, code = "busy" })

local h: ServerHarness.Harness
local scene: Scene.Scene

-- The player of `session` says that their prompt of `key` closed.
local function say(session: Context.Session, key: string, isPurchased: boolean): boolean
	local args = { key = key, isPurchased = isPurchased }
	return ServerHarness.act(h, session, "PromptClosed", args).ok
end

-- The player of the scene is in the prompt of a Second Chance. Returns their beast.
local function inPrompt(): string
	local beastId = EscapeSteps.open(h, scene.player, scene.session)
	assert(EscapeSteps.ask(h, scene.session).ok, "expected a prompt")
	return beastId
end

beforeEach(function()
	-- As in Mayhem.spec: a long run without yielding is stopped.
	task.wait()
	jest.resetModules()
	h = ServerHarness.boot()
	h.marketplace:sell(CHANCE)
	h.marketplace:sell(PACK)
	scene = Scene.enter(h, { arrange = Scene.none })
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("The prompt of a Second Chance", function()
	it("ends the window when its player says that they did not buy", function()
		local beastId = inPrompt()

		expect(say(scene.session, CHANCE, false)).toBe(true)
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
	end)

	it("does not end because of what another player says", function()
		local beastId = inPrompt()

		expect(say(scene.neighbour, CHANCE, false)).toBe(true)
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		h.marketplace:receipt(scene.session.userId, CHANCE, "r1")
		EscapeSteps.settle(h)
		-- Spent on the beast, and not saved for later.
		expect(assert(scene.session.profile).secondChances).toBe(0)
		expect(EscapeSteps.view(h, scene.player)).toBeNil()
	end)

	it("lasts as long as ever when nobody says anything", function()
		local beastId, view = EscapeSteps.open(h, scene.player, scene.session)
		assert(EscapeSteps.ask(h, scene.session).ok, "expected a prompt")

		EscapeSteps.runTo(h, view, TripConfig.EscapeWindowMaxSeconds - 1)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		EscapeSteps.runTo(h, view, TripConfig.EscapeWindowMaxSeconds + 0.4)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
	end)
end)

describe("The prompt of a Second Chance that its player says they paid", function()
	it("waits for the receipt", function()
		local beastId = inPrompt()

		expect(say(scene.session, CHANCE, true)).toBe(true)
		ServerHarness.run(h, 10)
		h.marketplace:receipt(scene.session.userId, CHANCE, "r1")
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(assert(scene.session.profile).secondChances).toBe(0)
		expect(EscapeSteps.view(h, scene.player)).toBeNil()
	end)

	it("gives nothing nor lasts longer without a receipt", function()
		local beastId, view = EscapeSteps.open(h, scene.player, scene.session)
		assert(EscapeSteps.ask(h, scene.session).ok, "expected a prompt")

		expect(say(scene.session, CHANCE, true)).toBe(true)
		EscapeSteps.runTo(h, view, TripConfig.EscapeWindowMaxSeconds - 1)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		EscapeSteps.runTo(h, view, TripConfig.EscapeWindowMaxSeconds + 0.4)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
		expect(assert(scene.session.profile).secondChances).toBe(0)
	end)
end)

describe("The prompt of any other product", function()
	local function buy(): unknown
		h.clock:advance(1)
		return ServerHarness.act(h, scene.session, "BuyProduct", { key = PACK })
	end

	it("lets its player buy again once they say that it closed", function()
		expect(buy()).toEqual(OPENED)
		expect(buy()).toEqual(BUSY)

		expect(say(scene.session, PACK, false)).toBe(true)

		expect(buy()).toEqual(OPENED)
	end)

	it("stays as it is when another player says that it closed", function()
		expect(buy()).toEqual(OPENED)

		expect(say(scene.neighbour, PACK, false)).toBe(true)

		expect(buy()).toEqual(BUSY)
	end)

	it("pays nothing to who says that they bought", function()
		expect(buy()).toEqual(OPENED)

		for _ = 1, 3 do
			expect(say(scene.session, PACK, true)).toBe(true)
			h.clock:advance(1)
		end

		expect(h.ctx.Wallet.balanceOf(scene.session)).toBe(0)
		expect(assert(scene.session.profile).purchaseIds).toEqual({})
	end)
end)
