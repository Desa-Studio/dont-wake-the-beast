--!strict
-- Tests for BuyBiome: opening a biome for coins (decision D78). The server works out the price,
-- charges it through Wallet and opens the biome; a refusal changes nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BiomePrices = require(ReplicatedStorage.Shared.Config.BiomePrices)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001
-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1

local h: ServerHarness.Harness
-- Every change of coins, as "<delta> <reason>".
local paid: { string }

local function boot()
	-- The services keep their state in the module, so every boot loads a fresh copy: a new server.
	jest.resetModules()
	h = ServerHarness.boot()
	paid = {}
	h.ctx.Wallet.CoinsChanged:Connect(function(_session: Session, delta: number, reason)
		table.insert(paid, `{delta} {reason}`)
	end)
end

beforeEach(boot)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- Sends BuyBiome for `name`, and lets what it published reach the client.
local function buy(session: Session, name: string): Context.ActionResult
	local result = ServerHarness.act(h, session, "BuyBiome", { name = name })
	ServerHarness.step(h, SEND_SECONDS)
	return result
end

-- The collision group of the root of the character of `player`.
local function groupOf(player: Player): string
	local character = assert(player.Character, "expected a character")
	local root = character:FindFirstChildWhichIsA("BasePart", true)
	return assert(root, "expected a part").CollisionGroup
end

describe("BuyBiome", function()
	it("opens Swamp, takes its price with reason biome and saves soon", function()
		local player, session = PenSteps.seeded(h, A, { coins = 41000 })
		local saveSoon = jest.spyOn(h.ctx.Persistence, "saveSoon")

		expect(buy(session, "Swamp")).toEqual({ ok = true, value = "Swamp" })

		expect(h.ctx.Wallet.balanceOf(session)).toBe(1000)
		expect(paid).toEqual({ "-40000 biome" })
		expect(h.ctx.Biomes.isOpen(session, "Swamp")).toBe(true)
		expect(ServerHarness.lastState(h, player, "biomes")).toEqual({ "Meadow", "Swamp" })
		expect(groupOf(player)).toBe("CharactersSwamp")
		expect(saveSoon).toHaveBeenCalledTimes(1)
	end)

	it("keeps Swamp open after leaving and joining another server (E12)", function()
		local player, session = PenSteps.seeded(h, A, { coins = 40000 })
		buy(session, "Swamp")
		h.players:leave(player)
		local saved = PenSteps.saved(h, A)
		ServerHarness.destroy(h)
		boot()

		h.store:seed(PenSteps.keyOf(A), saved)
		local back, returned = ServerHarness.enter(h, A, Vector3.new(0, 3, 0))
		ServerHarness.step(h, SEND_SECONDS)

		expect(h.ctx.Biomes.isOpen(returned, "Swamp")).toBe(true)
		expect(h.ctx.Wallet.balanceOf(returned)).toBe(0)
		expect(ServerHarness.lastState(h, back, "biomes")).toEqual({ "Meadow", "Swamp" })
		expect(groupOf(back)).toBe("CharactersSwamp")
	end)

	it("the same BuyBiome twice with one opId charges once", function()
		local _, session = PenSteps.seeded(h, A, { coins = 100000 })

		local first, again = PenSteps.dispatchTwice(h, session, "BuyBiome", { name = "Swamp" })

		expect({ first.ok, again.ok }).toEqual({ true, true })
		expect(paid).toEqual({ "-40000 biome" })
	end)
end)

describe("BuyBiome refused", function()
	it("refuses Canyon before Swamp", function()
		local _, session = PenSteps.seeded(h, A, { coins = 800000 })

		expect(buy(session, "Canyon")).toEqual({ ok = false, code = "needs_previous" })

		expect(h.ctx.Wallet.balanceOf(session)).toBe(800000)
		expect(h.ctx.Biomes.ownedOf(session)).toEqual({ "Meadow" })
	end)

	it("refuses a biome already open and one the player cannot pay, and changes nothing", function()
		local player, session = PenSteps.seeded(h, A, { coins = 749999, biomes = { "Swamp" } })
		local saveSoon = jest.spyOn(h.ctx.Persistence, "saveSoon")

		expect(buy(session, "Swamp")).toEqual({ ok = false, code = "already_open" })
		expect(buy(session, "Canyon")).toEqual({ ok = false, code = "no_coins" })

		expect(h.ctx.Wallet.balanceOf(session)).toBe(749999)
		expect(paid).toEqual({})
		expect(ServerHarness.lastState(h, player, "biomes")).toEqual({ "Meadow", "Swamp" })
		expect(saveSoon).never.toHaveBeenCalled()
	end)

	it("a profile with Canyon in a server without it opens and sells nothing", function()
		local _, session = PenSteps.seeded(h, A, { coins = 800000, biomes = { "Swamp", "Canyon" } })
		local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
		jest.spyOn(WorldLayout, "biomes").mockReturnValue({ "Meadow", "Swamp" })

		expect(buy(session, "Canyon")).toEqual({ ok = false, code = "not_available" })

		expect(h.ctx.Biomes.isOpen(session, "Canyon")).toBe(false)
		expect(h.ctx.Biomes.ownedOf(session)).toEqual({ "Meadow", "Swamp" })
		expect(h.ctx.Wallet.balanceOf(session)).toBe(800000)
		-- What was bought stays in the profile, for a server that has it.
		expect(assert(session.profile, "expected a profile").biomes).toEqual({ "Swamp", "Canyon" })
	end)
end)

describe("BuyBiome after Canyon", function()
	it("leaves Frost and Volcano closed to who had Canyon, and sells them in order", function()
		local prices = BiomePrices.Frost + BiomePrices.Volcano
		local _, session = PenSteps.seeded(h, A, { coins = prices, biomes = { "Swamp", "Canyon" } })
		expect(h.ctx.Biomes.ownedOf(session)).toEqual({ "Meadow", "Swamp", "Canyon" })

		expect(buy(session, "Volcano")).toEqual({ ok = false, code = "needs_previous" })
		expect(buy(session, "Frost")).toEqual({ ok = true, value = "Frost" })
		expect(buy(session, "Volcano")).toEqual({ ok = true, value = "Volcano" })

		expect(h.ctx.Wallet.balanceOf(session)).toBe(0)
		expect(h.ctx.Biomes.ownedOf(session)).toEqual({
			"Meadow",
			"Swamp",
			"Canyon",
			"Frost",
			"Volcano",
		})
	end)
end)
