--!strict
-- Tests for Requests, through the controllers that ask: when an answer is late or never comes the player
-- can press again, and what the server already did is not done twice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Longer than a request waits.
local TOO_LONG = 8.1
local COMMON: Economy.PenEntry = { species = "meadow_common" }
local RARE: Economy.PenEntry = { species = "meadow_rare", mutation = "Golden" }

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function levels(feeder: number): { [string]: number }
	return { Pen = 0, Feeder = feeder, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
end

-- A server that never answers `action`.
local function loseAnswers(action: string)
	harness.answers[action] = function(): unknown
		return coroutine.yield()
	end
end

-- Whether the last two requests are the same one for the server.
local function isRepeated(): boolean
	local sent = harness.sent
	return sent[#sent].opId == sent[#sent - 1].opId
end

-- What the player can ask for, by its action: how it is asked and whether it waits.
local ASKS: { { action: string, ask: () -> (), isWaiting: () -> boolean } } = {
	{
		action = "BuyUpgrade",
		ask = function()
			ctx.EconomyControls.buy("Feeder")
		end,
		isWaiting = function()
			return ctx.EconomyControls.isWaiting("buy:Feeder")
		end,
	},
	{
		action = "SellBeast",
		ask = function()
			ctx.EconomyControls.sell(2, RARE)
		end,
		isWaiting = function()
			return ctx.EconomyControls.isWaiting("sell")
		end,
	},
	{
		action = "ResolveFullPen",
		ask = function()
			ctx.EconomyControls.resolveFullPen(0, COMMON)
		end,
		isWaiting = function()
			return ctx.EconomyControls.isWaiting("resolve")
		end,
	},
	{
		action = "Rebirth",
		ask = function()
			ctx.ProgressControls.rebirth()
		end,
		isWaiting = function()
			return ctx.ProgressControls.isWaiting("Rebirth")
		end,
	},
	{
		action = "BuyEnergyDrink",
		ask = function()
			ctx.ProgressControls.buyDrink()
		end,
		isWaiting = function()
			return ctx.ProgressControls.isWaiting("BuyEnergyDrink")
		end,
	},
}

for _, asked in ASKS do
	describe(`{asked.action} without an answer`, function()
		it("stops waiting after 8 s and tells it", function()
			loseAnswers(asked.action)
			local told = 0
			for _, changed in
				{ ctx.EconomyControls.WaitingChanged, ctx.ProgressControls.WaitingChanged }
			do
				changed:Connect(function()
					told += 1
				end)
			end

			asked.ask()
			ClientHarness.advance(harness, 7.9)
			expect(asked.isWaiting()).toBe(true)
			ClientHarness.advance(harness, 0.2)

			expect(asked.isWaiting()).toBe(false)
			expect(told).toBe(2)
		end)

		it("asks again for the same thing, which the server does once", function()
			loseAnswers(asked.action)

			asked.ask()
			ClientHarness.advance(harness, TOO_LONG)
			asked.ask()

			expect(#harness.sent).toBe(2)
			expect(isRepeated()).toBe(true)
			expect(asked.isWaiting()).toBe(true)
		end)

		it("asks for something new once the server answered", function()
			asked.ask()
			asked.ask()

			expect(#harness.sent).toBe(2)
			expect(isRepeated()).toBe(false)
		end)
	end)
end

describe("An answer that comes late", function()
	it("does nothing, and the next request goes on waiting", function()
		local answer = Probe.holdAnswer(harness, "BuyUpgrade", "no_coins")
		local codes = {}
		ctx.EconomyControls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)
		ctx.EconomyControls.buy("Feeder")
		ClientHarness.advance(harness, TOO_LONG)
		loseAnswers("BuyUpgrade")
		ctx.EconomyControls.buy("Feeder")

		answer()

		expect(codes).toEqual({})
		expect(ctx.EconomyControls.isWaiting("buy:Feeder")).toBe(true)
	end)

	it("says nothing either when the game stood still past its time", function()
		local answer = Probe.holdAnswer(harness, "BuyUpgrade", "no_coins")
		local codes = {}
		ctx.EconomyControls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)
		ctx.EconomyControls.buy("Feeder")
		-- No frame came between the end of the time and the answer.
		harness.clock:advance(TOO_LONG)

		answer()

		expect(codes).toEqual({})
		expect(ctx.EconomyControls.isWaiting("buy:Feeder")).toBe(false)
	end)

	it("ends that request: the next one is new", function()
		local answer = Probe.holdAnswer(harness, "BuyUpgrade", "no_coins")
		ctx.EconomyControls.buy("Feeder")
		ClientHarness.advance(harness, TOO_LONG)

		answer()
		ctx.EconomyControls.buy("Feeder")

		expect(isRepeated()).toBe(false)
	end)
end)

describe("A request that did arrive", function()
	-- A server that raises Feeder once per opId, as OpLog does, and loses its first answer.
	local function serve(): () -> number
		local level = 0
		local done: { [string]: Context.ActionResult } = {}
		harness.answers.BuyUpgrade = function(): unknown
			local opId = harness.sent[#harness.sent].opId
			if done[opId] then
				return done[opId]
			end
			level += 1
			done[opId] = Result.ok(level)
			return if #harness.sent == 1 then coroutine.yield() else done[opId]
		end
		return function(): number
			return level
		end
	end

	it("buys one level with two presses about the same one", function()
		local level = serve()
		Steps.push(harness, { upgrades = levels(0) })

		ctx.EconomyControls.buy("Feeder")
		ClientHarness.advance(harness, TOO_LONG)
		ctx.EconomyControls.buy("Feeder")

		expect(level()).toBe(1)
		expect(ctx.EconomyControls.isWaiting("buy:Feeder")).toBe(false)
	end)

	it("buys the next level when the player already saw the first", function()
		local level = serve()
		Steps.push(harness, { upgrades = levels(0) })

		ctx.EconomyControls.buy("Feeder")
		Steps.push(harness, { upgrades = levels(1) })
		ClientHarness.advance(harness, TOO_LONG)
		ctx.EconomyControls.buy("Feeder")

		expect(level()).toBe(2)
	end)
end)

-- A server that answers `codes` in order, "ok" for a request it does and "lost" for no answer.
local function answers(codes: { string })
	harness.answers.BuyUpgrade = function(): unknown
		local code = codes[#harness.sent]
		if code == "lost" then
			return coroutine.yield()
		end
		return if code == "ok" then Result.ok(1) else Result.fail(code)
	end
end

describe("A repeat the server refuses", function()
	-- Buys Feeder twice, the first time without an answer; returns the refusals the player hears.
	local function buyAgain(): { string }
		local codes = {}
		ctx.EconomyControls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)
		ctx.EconomyControls.buy("Feeder")
		ClientHarness.advance(harness, TOO_LONG)
		ctx.EconomyControls.buy("Feeder")
		return codes
	end

	it("goes out once more as a new one: the refusal may be the old one", function()
		answers({ "lost", "no_coins", "ok" })

		expect(buyAgain()).toEqual({})
		expect(#harness.sent).toBe(3)
		expect(harness.sent[2].opId).toBe(harness.sent[1].opId)
		expect(isRepeated()).toBe(false)
		expect(ctx.EconomyControls.isWaiting("buy:Feeder")).toBe(false)
	end)

	it("tells a second refusal instead of asking for ever", function()
		answers({ "lost", "no_coins", "no_coins", "ok" })

		expect(buyAgain()).toEqual({ "no_coins" })
		expect(#harness.sent).toBe(3)
	end)
end)

describe("A repeat that does not go out again", function()
	it("is one that may be half done", function()
		for _, code in { "server_error", "in_progress", "rate_limited", "not_ready" } do
			table.clear(harness.sent)
			answers({ "lost", code, "ok" })
			ctx.EconomyControls.buy("Pen")
			ClientHarness.advance(harness, TOO_LONG)
			ctx.EconomyControls.buy("Pen")
			expect(`{code} {#harness.sent}`).toBe(`{code} 2`)
			-- The next purchase starts from a known end.
			harness.answers.BuyUpgrade = nil
			ctx.EconomyControls.buy("Pen")
		end
	end)

	it("is one the player stopped waiting for", function()
		answers({ "lost" })
		ctx.EconomyControls.buy("Feeder")
		ClientHarness.advance(harness, TOO_LONG)
		local answer = Probe.holdAnswer(harness, "BuyUpgrade", "no_coins")
		ctx.EconomyControls.buy("Feeder")
		ClientHarness.advance(harness, TOO_LONG)

		answer()

		expect(#harness.sent).toBe(2)
	end)
end)

describe("What tells a repeat", function()
	it("sells the twin of a beast that already left the pen as a new sale", function()
		loseAnswers("SellBeast")
		Steps.push(harness, { pen = { COMMON, RARE, RARE } })

		ctx.EconomyControls.sell(2, RARE)
		ClientHarness.advance(harness, TOO_LONG)
		ctx.EconomyControls.sell(2, RARE)
		expect(isRepeated()).toBe(true)

		Steps.push(harness, { pen = { COMMON, RARE } })
		ClientHarness.advance(harness, TOO_LONG)
		ctx.EconomyControls.sell(2, RARE)
		expect(isRepeated()).toBe(false)
	end)

	it("sells another beast as a new sale", function()
		loseAnswers("SellBeast")

		ctx.EconomyControls.sell(2, RARE)
		ClientHarness.advance(harness, TOO_LONG)
		ctx.EconomyControls.sell(1, COMMON)

		expect(isRepeated()).toBe(false)
	end)

	it("is the same request after an answer that does not say whether it was done", function()
		Probe.muteLog()
		for _, code in { "in_progress", "rate_limited", "lost" } do
			harness.answers.BuyUpgrade = function(): unknown
				return if code == "lost" then error("no way through") else Result.fail(code)
			end
			ctx.EconomyControls.buy("Feeder")
			ctx.EconomyControls.buy("Feeder")
			expect(isRepeated()).toBe(true)
		end
	end)
end)

describe("A sale whose answer was lost, when the pen changes meanwhile", function()
	it("is the same sale after another beast came in", function()
		loseAnswers("SellBeast")
		Steps.push(harness, { pen = { COMMON, RARE } })
		ctx.EconomyControls.sell(2, RARE)

		-- The first press may still be on its way: a new one would sell the two twins.
		Steps.push(harness, { pen = { COMMON, RARE, RARE } })
		ClientHarness.advance(harness, TOO_LONG)
		ctx.EconomyControls.sell(2, RARE)

		expect(isRepeated()).toBe(true)
	end)

	it("is the same sale after the beast that waited for room is gone", function()
		loseAnswers("SellBeast")
		Steps.push(harness, { pen = { COMMON, RARE, RARE }, fullPen = COMMON })
		ctx.EconomyControls.sell(2, RARE)

		-- It left the arms, not the pen: the first press may still be on its way.
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({ values = {}, cleared = { "fullPen" } })
		ClientHarness.advance(harness, TOO_LONG)
		ctx.EconomyControls.sell(2, RARE)

		expect(isRepeated()).toBe(true)
	end)

	it("is another one for the twin that waits after the one that waited", function()
		loseAnswers("ResolveFullPen")
		Steps.push(harness, { pen = { COMMON }, fullPen = RARE })
		ctx.EconomyControls.resolveFullPen(0, RARE)
		ClientHarness.advance(harness, TOO_LONG)
		ctx.EconomyControls.resolveFullPen(0, RARE)
		expect(isRepeated()).toBe(true)

		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({ values = {}, cleared = { "fullPen" } })
		Steps.push(harness, { fullPen = RARE })
		ClientHarness.advance(harness, TOO_LONG)
		ctx.EconomyControls.resolveFullPen(0, RARE)

		expect(isRepeated()).toBe(false)
	end)
end)
