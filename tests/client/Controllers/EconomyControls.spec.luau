--!strict
-- Tests for EconomyControls: what the economy HUD and panels read and ask for.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local COMMON = table.freeze({ species = "meadow_common" })
local GOLDEN_RARE: Economy.PenEntry = { species = "meadow_rare", mutation = "Golden" }
local LEVELS =
	table.freeze({ Pen = 1, Feeder = 2, CalmKit = 0, SoftGrip = 3, Cage = 0, Suspension = 0 })

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	-- The controllers keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Delivers a state message with `values` to the client, the way the server's state sync does.
local function pushState(target: ClientHarness.Harness, values: { [string]: unknown })
	local listener = assert(target.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = {} })
end

-- The arguments of the last request named `name`, or nil when there was none.
local function sentArgs(target: ClientHarness.Harness, name: string): Context.ActionArgs?
	local found: Context.ActionArgs? = nil
	for _, sent in target.sent do
		found = if sent.name == name then sent.args else found
	end
	return found
end

describe("EconomyControls state", function()
	it("reads coins, pen, capacity and upgrades from the state", function()
		pushState(harness, {
			coins = 3500,
			pen = { COMMON, GOLDEN_RARE },
			penCapacity = 15,
			upgrades = LEVELS,
			uncollected = { value = 4.5, at = 1000, rate = 2 },
			absence = { coins = 720, seconds = 1200, isMost = true },
		})

		local economy = ctx.EconomyControls
		expect(economy.coins()).toBe(3500)
		expect(economy.pen()).toEqual({ COMMON, GOLDEN_RARE })
		expect(economy.penCapacity()).toBe(15)
		expect(economy.upgrades()).toEqual(LEVELS)
		expect(economy.uncollected()).toEqual({ value = 4.5, at = 1000, rate = 2 })
		expect(economy.absence()).toEqual({ coins = 720, seconds = 1200, isMost = true })
	end)

	it("ignores a pen state that is not a list of entries", function()
		pushState(harness, { pen = { COMMON } })

		pushState(harness, { pen = { { species = 7 } } })
		pushState(harness, { pen = { { species = "no_such_species" } } })
		pushState(harness, { pen = { { species = "meadow_common", mutation = "Plaid" } } })
		pushState(harness, { pen = { { species = "meadow_common", size = "Huge" } } })
		pushState(harness, { pen = "meadow_common" })

		expect(ctx.EconomyControls.pen()).toEqual({ COMMON })
	end)
end)

describe("EconomyControls state of the wrong shape", function()
	it(
		"ignores upgrades, coins on the pen, a waiting beast and offline coins of the wrong shape",
		function()
			local Log = require(ReplicatedStorage.Shared.Infra.Log)
			local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
			local uncollected = { value = 4.5, at = 1000, rate = 2 }
			pushState(harness, {
				upgrades = LEVELS,
				uncollected = uncollected,
				fullPen = COMMON,
				absence = { coins = 720, seconds = 1200, isMost = true },
			})

			pushState(harness, { upgrades = { Pen = "x" } })
			pushState(harness, { uncollected = { value = -1, at = 1000, rate = 2 } })
			pushState(harness, { fullPen = { species = 3 } })
			pushState(harness, { absence = { coins = 5, seconds = 1200 } })
			pushState(harness, {
				absence = { coins = 5, seconds = 1200, isMost = true, isPartial = "x" },
			})

			local economy = ctx.EconomyControls
			expect(economy.upgrades()).toEqual(LEVELS)
			expect(economy.uncollected()).toEqual(uncollected)
			expect(economy.fullPen()).toEqual(COMMON)
			expect(economy.absence()).toEqual({ coins = 720, seconds = 1200, isMost = true })
			expect(#warn.mock.calls).toBe(5)
		end
	)
end)

describe("EconomyControls what has come", function()
	it("knows whether the pen and the upgrades came, and not from a broken one", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		jest.spyOn(Log, "warn").mockImplementation(function() end)
		local economy = ctx.EconomyControls
		expect({ economy.isLoaded("pen"), economy.isLoaded("upgrades") }).toEqual({ false, false })

		pushState(harness, { pen = { 7 }, upgrades = {} })
		expect({ economy.isLoaded("pen"), economy.isLoaded("upgrades") }).toEqual({ false, false })

		pushState(harness, { pen = {}, upgrades = LEVELS })
		expect({ economy.isLoaded("pen"), economy.isLoaded("upgrades") }).toEqual({ true, true })
	end)

	it("tells what waits for its answer, when it starts and when it ends", function()
		local economy = ctx.EconomyControls
		local seen = {}
		economy.WaitingChanged:Connect(function()
			table.insert(seen, economy.isWaiting("buy:Feeder"))
		end)
		local released = false
		harness.answers.BuyUpgrade = function()
			while not released do
				task.wait()
			end
			return Result.ok(true)
		end

		economy.buy("Feeder")
		expect(economy.isWaiting("buy:Pen")).toBe(false)
		released = true
		task.wait()
		task.wait()

		expect(seen).toEqual({ true, false })
	end)
end)

describe("EconomyControls intents", function()
	it("sell sends SellBeast with index, species and mutation", function()
		ctx.EconomyControls.sell(2, GOLDEN_RARE)

		expect(sentArgs(harness, "SellBeast")).toEqual({
			index = 2,
			species = "meadow_rare",
			mutation = "Golden",
		})
	end)

	it("buy sends BuyUpgrade with the name", function()
		ctx.EconomyControls.buy("Feeder")

		expect(sentArgs(harness, "BuyUpgrade")).toEqual({ name = "Feeder" })
	end)

	it("fires Refused with the code of a refused buy", function()
		harness.answers.BuyUpgrade = function()
			return Result.fail("no_coins")
		end
		local codes: { string } = {}
		ctx.EconomyControls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)

		ctx.EconomyControls.buy("Pen")

		expect(codes).toEqual({ "no_coins" })
	end)
end)

describe("EconomyControls sizes", function()
	it("sends the size of the beast it sells", function()
		local large = { species = "meadow_common", size = "Large" }
		pushState(harness, { pen = { COMMON, large }, fullPen = large })
		local economy = ctx.EconomyControls
		expect(economy.pen()).toEqual({ COMMON, large })

		economy.sell(2, economy.pen()[2])
		economy.resolveFullPen(0, assert(economy.fullPen(), "expected a beast that waits"))

		local args = { species = "meadow_common", size = "Large" }
		expect(sentArgs(harness, "SellBeast")).toEqual({
			index = 2,
			species = args.species,
			size = args.size,
		})
		expect(sentArgs(harness, "ResolveFullPen")).toEqual({
			index = 0,
			species = args.species,
			size = args.size,
		})
	end)
end)

describe("EconomyControls double taps", function()
	it("sends a purchase once while it waits for its answer", function()
		local released = false
		harness.answers.BuyUpgrade = function()
			while not released do
				task.wait()
			end
			return Result.ok(true)
		end

		ctx.EconomyControls.buy("Pen")
		ctx.EconomyControls.buy("Pen")
		local first = #harness.sent

		released = true
		task.wait()
		task.wait()
		ctx.EconomyControls.buy("Pen")

		expect(first).toBe(1)
		expect(#harness.sent).toBe(2)
	end)
end)

describe("EconomyControls and the Dream Bed", function()
	local ASLEEP = { species = "meadow_common", size = "Small", wakesAt = 5000 }

	it("knows who sleeps and until when", function()
		pushState(harness, { pen = { COMMON, ASLEEP } })

		expect(ctx.EconomyControls.pen()).toEqual({ COMMON, ASLEEP })
	end)

	it("asks to put a beast in the bed and to take it out, once each", function()
		harness.answers.DreamBed = function(): unknown
			task.wait()
			return { ok = true, value = true }
		end
		pushState(harness, { pen = { COMMON } })

		ctx.EconomyControls.dream(1, COMMON, true)
		ctx.EconomyControls.dream(1, COMMON, true)
		expect(ctx.EconomyControls.isWaiting("dream")).toBe(true)
		task.wait()
		task.wait()
		expect(ctx.EconomyControls.isWaiting("dream")).toBe(false)
		ctx.EconomyControls.dream(1, COMMON, false)

		expect(#harness.sent).toBe(2)
		expect(harness.sent[1].name).toBe("DreamBed")
		expect(harness.sent[1].args).toEqual({ index = 1, species = "meadow_common", on = true })
		expect(harness.sent[2].args).toEqual({ index = 1, species = "meadow_common", on = false })
	end)

	it("tells which beast woke up, and not one it does not know", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		jest.spyOn(Log, "warn").mockImplementation(function() end)
		local woke = { species = "meadow_common", size = "Large", number = 2 }
		pushState(harness, { woke = woke })
		expect(ctx.EconomyControls.woke()).toEqual(woke)

		pushState(harness, { woke = { species = "no_such_species", number = 3 } })
		pushState(harness, { woke = { species = "meadow_common", number = "x" } })
		expect(ctx.EconomyControls.woke()).toEqual(woke)
	end)
end)

describe("EconomyControls and how the Dream Bed is", function()
	local ASLEEP = { species = "meadow_common", size = "Small", wakesAt = 5000 }

	it("knows how the bed is: free, taken or closed by the team", function()
		local economy, changes = ctx.EconomyControls, 0
		pushState(harness, { pen = { COMMON } })
		expect(economy.bedState()).toBe("ready")
		economy.PenChanged:Connect(function()
			changes += 1
		end)

		pushState(harness, { switchedOff = { Bed = true } })
		expect(economy.bedState()).toBe("closed")
		expect(changes).toBe(1)
		-- One that sleeps there goes on sleeping.
		pushState(harness, { pen = { COMMON, ASLEEP } })
		expect(economy.bedState()).toBe("taken")

		pushState(harness, { switchedOff = { Sam = true }, pen = { COMMON } })
		expect(economy.bedState()).toBe("ready")
	end)
end)

describe("EconomyControls and a Dream Bed that says no", function()
	it("tells the code of the refusal, which the player reads", function()
		local codes = {}
		ctx.EconomyControls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)
		harness.answers.DreamBed = function(): unknown
			return { ok = false, code = "bed_taken" }
		end

		ctx.EconomyControls.dream(1, COMMON, true)
		task.wait()

		expect(codes).toEqual({ "bed_taken" })
	end)

	it("asks anew for a beast that went to bed, came out and goes again", function()
		harness.answers.DreamBed = function(): unknown
			error("the answer was lost")
		end
		pushState(harness, { pen = { COMMON } })
		ctx.EconomyControls.dream(1, COMMON, true)
		task.wait()
		ctx.EconomyControls.dream(1, COMMON, true)
		task.wait()
		pushState(harness, { pen = { { species = "meadow_common", wakesAt = 5000 } } })
		pushState(harness, { pen = { COMMON } })
		ctx.EconomyControls.dream(1, COMMON, true)

		-- Nothing changed between the first two: the same request again. The third one is another.
		expect(harness.sent[1].opId).toBe(harness.sent[2].opId)
		expect(harness.sent[3].opId).never.toBe(harness.sent[1].opId)
	end)
end)
