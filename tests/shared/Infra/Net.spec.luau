--!strict
-- Tests for Net: the remotes it creates and where each side finds them. What travels through
-- them between a real client and the server is checked by playing, not here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local Schema = require(ReplicatedStorage.Shared.Infra.Net.Schema)
local StateKeys = require(ReplicatedStorage.Shared.Infra.StateKeys)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- The remotes live under the module itself, next to Actions and Schema.
local HOME: Instance = ReplicatedStorage.Shared.Infra.Net

-- What was under the module before the test, Actions and Schema among it: not what the test added.
local before: { Instance }
-- Reason: required after `jest.resetModules`, because the module keeps the remotes it created.
local Net: any

-- Returns what the test added under the module.
local function created(): { Instance }
	local added = {}
	for _, child in HOME:GetChildren() do
		if not table.find(before, child) then
			table.insert(added, child)
		end
	end
	return added
end

beforeEach(function()
	before = HOME:GetChildren()
	jest.resetModules()
	Net = require(ReplicatedStorage.Shared.Infra.Net)
end)

afterEach(function()
	for _, child in created() do
		child:Destroy()
	end
end)

describe("Net", function()
	it("creates the Action function and the State and Notice events for the server", function()
		Net.server()

		local classes: { [string]: string } = {}
		for _, child in created() do
			classes[child.Name] = child.ClassName
		end
		expect(classes).toEqual({
			Action = "RemoteFunction",
			State = "RemoteEvent",
			Notice = "RemoteEvent",
		})
	end)

	it("hands the client the remotes the server created", function()
		Net.server()

		local transport = Net.client()

		expect(type(transport.invokeAction)).toBe("function")
		expect(type(transport.onState)).toBe("function")
		expect(type(transport.onNotice)).toBe("function")
	end)

	it("gives the same server transport when it is asked twice", function()
		local first = Net.server()

		local second = Net.server()

		expect(second).toBe(first)
		-- A second set would leave the clients on remotes that nobody answers.
		expect(#created()).toBe(3)
	end)

	it("survives a client that sends no table", function()
		local h = ServerHarness.boot({ modules = { "PlayerSession", "NetRouter" } })
		local player = h.players:join(8000000001)
		local answer = assert(h.answer, "expected the router on the transport")

		-- Reason: whatever a client may put in place of the arguments.
		for _, args in { "text", 7, true, 0 / 0, Vector3.zero } :: { any } do
			expect(answer(player, "Ping", args, nil)).toEqual({ ok = false, code = "bad_request" })
		end
		expect(answer(player, "Ping", nil, nil)).toEqual({ ok = false, code = "bad_request" })
		expect(answer(player, nil, nil, nil)).toEqual({ ok = false, code = "bad_request" })
		ServerHarness.destroy(h)
	end)
end)

describe("Net actions of the trip", function()
	it("declares CalmStart, CalmCancel and SprintSet with their schema and rate", function()
		local calmStart = Actions.CalmStart
		expect((Schema.check(calmStart.args, {}))).toBe(true)
		expect((Schema.check(calmStart.args, { targetUserId = 148009906 }))).toBe(true)
		expect((Schema.check(calmStart.args, { targetUserId = 0 }))).toBe(false)
		expect((Schema.check(calmStart.args, { targetUserId = 1.5 }))).toBe(false)
		expect((Schema.check(Actions.CalmCancel.args, {}))).toBe(true)
		expect((Schema.check(Actions.SprintSet.args, { on = true }))).toBe(true)
		expect((Schema.check(Actions.SprintSet.args, {}))).toBe(false)
		expect(calmStart.mutating).toBe(true)
		expect(Actions.SprintSet.mutating).toBe(false)
		expect(calmStart.rate).toEqual({ 6, 2 })
	end)
end)

describe("Net actions of the pen", function()
	it("declares SellBeast, ResolveFullPen and BuyUpgrade with their schema and rate", function()
		local sell = Actions.SellBeast.args
		expect((Schema.check(sell, { index = 1, species = "meadow_common" }))).toBe(true)
		local golden = { index = 30, species = "meadow_rare", mutation = "Golden" }
		expect((Schema.check(sell, golden))).toBe(true)
		expect((Schema.check(sell, { index = 0, species = "meadow_common" }))).toBe(false)
		expect((Schema.check(sell, { index = 31, species = "meadow_common" }))).toBe(false)
		expect((Schema.check(sell, { index = 1.5, species = "meadow_common" }))).toBe(false)
		local rainbow = { index = 1, species = "meadow_common", mutation = "Rainbow" }
		expect((Schema.check(sell, rainbow))).toBe(false)
		local resolve = Actions.ResolveFullPen.args
		expect((Schema.check(resolve, { index = 0, species = "meadow_common" }))).toBe(true)
		expect((Schema.check(resolve, { index = 31, species = "meadow_common" }))).toBe(false)
		expect((Schema.check(Actions.BuyUpgrade.args, { name = "Feeder" }))).toBe(true)
		expect((Schema.check(Actions.BuyUpgrade.args, { name = "Speed" }))).toBe(false)
		for _, name in { "SellBeast", "ResolveFullPen", "BuyUpgrade" } do
			expect(Actions[name].mutating).toBe(true)
			expect(Actions[name].rate).toEqual({ 4, 2 })
		end
	end)

	it("declares no CollectCoins: the server sees the plate itself (D62)", function()
		expect(Actions.CollectCoins).toBeNil()
	end)
end)

describe("Net actions of the progress", function()
	it(
		"declares TreadmillMount, TreadmillDismount, BuyEnergyDrink and Rebirth with their rate",
		function()
			local expected: { [string]: { mutating: boolean, rate: { number } } } = {
				TreadmillMount = { mutating = false, rate = { 4, 2 } },
				TreadmillDismount = { mutating = false, rate = { 4, 2 } },
				BuyEnergyDrink = { mutating = true, rate = { 4, 2 } },
				Rebirth = { mutating = true, rate = { 2, 5 } },
			}
			for name, want in expected do
				local action = Actions[name]
				expect(action).never.toBeNil()
				expect((Schema.check(action.args, {}))).toBe(true)
				expect((Schema.check(action.args, { level = 1 }))).toBe(false)
				expect(action.mutating).toBe(want.mutating)
				expect(action.rate).toEqual(want.rate)
			end
		end
	)

	it("replicates the Speed, the training, the drink, the rebirths and the carts", function()
		for _, key in { "speed", "training", "drinkUntil", "rebirths", "carts" } do
			expect(table.find(StateKeys, key)).never.toBeNil()
		end
	end)
end)

describe("Net actions of the cart and the biomes", function()
	it("declares CartTakeOut, CartPark, CartRepair and BuyBiome with their rate", function()
		local expected: { [string]: boolean } =
			{ CartTakeOut = false, CartPark = false, CartRepair = true, BuyBiome = true }
		for name, mutating in expected do
			local action = Actions[name]
			expect(action).never.toBeNil()
			expect(action.mutating).toBe(mutating)
			expect(action.rate).toEqual({ 4, 2 })
		end
		for _, name in { "CartTakeOut", "CartPark", "CartRepair" } do
			expect((Schema.check(Actions[name].args, {}))).toBe(true)
			expect((Schema.check(Actions[name].args, { index = 1 }))).toBe(false)
		end
		local buy = Actions.BuyBiome.args
		expect((Schema.check(buy, { name = "Swamp" }))).toBe(true)
		expect((Schema.check(buy, { name = "Meadow" }))).toBe(false)
		expect((Schema.check(buy, {}))).toBe(false)
	end)

	it("replicates the cart, the biomes and the Legendary", function()
		for _, key in { "cart", "biomes", "legendary" } do
			expect(table.find(StateKeys, key)).never.toBeNil()
		end
	end)
end)

-- Whether the server takes `args` for the action `name`, as NetRouter asks.
local function takes(name: string, args: { [string]: unknown }): boolean
	local action = Actions[name]
	return (Schema.check(action.args, args, action.needsOne))
end

describe("Net actions of the collection and the sizes", function()
	it("takes the size of a beast that is not normal, or none, and no other", function()
		for _, name in { "SellBeast", "ResolveFullPen" } do
			expect(takes(name, { index = 1, species = "meadow_common" })).toBe(true)
			for _, size in { "Small", "Large" } do
				local args = { index = 1, species = "meadow_common", size = size }
				expect(takes(name, args)).toBe(true)
			end
			-- Reason: the cases mix the types a client could send.
			for _, size in { "Normal", "Huge", "large", "", 2, true, {} } :: { any } do
				local args = { index = 1, species = "meadow_common", size = size }
				expect(takes(name, args)).toBe(false)
			end
		end
	end)

	it("takes the reward of a biome of the game and nothing else", function()
		for _, biome in { "Meadow", "Swamp", "Canyon", "Frost", "Volcano" } do
			expect(takes("ClaimCollectionReward", { biome = biome })).toBe(true)
		end
		-- Reason: the cases mix the types a client could send.
		for _, biome in { "Atlantis", "meadow", 1, true, {} } :: { any } do
			expect(takes("ClaimCollectionReward", { biome = biome })).toBe(false)
		end
		expect(takes("ClaimCollectionReward", {})).toBe(false)
		expect(takes("ClaimCollectionReward", { biome = "Meadow", coins = 5 })).toBe(false)
		expect(Actions.ClaimCollectionReward.mutating).toBe(true)
		expect(Actions.ClaimCollectionReward.rate).toEqual({ 3, 3 })
	end)
end)

describe("Net actions of the settings", function()
	it("takes one setting, or several, but not none", function()
		expect(takes("SetSettings", { sound = false })).toBe(true)
		expect(takes("SetSettings", { music = true })).toBe(true)
		expect(takes("SetSettings", { effects = "Low" })).toBe(true)
		expect(
			takes("SetSettings", { sound = true, music = false, effects = "Auto", pajamas = true })
		).toBe(true)
		expect(takes("SetSettings", {})).toBe(false)
	end)

	it("refuses a setting that makes no sense, whatever comes with it", function()
		-- Reason: the cases mix the types a client could send.
		for _, value in { 1, 0, "true", {} } :: { any } do
			expect(takes("SetSettings", { sound = value })).toBe(false)
			expect(takes("SetSettings", { music = value, effects = "Low" })).toBe(false)
		end
		for _, effects in { "Ultra", "low", "", 1, true } :: { any } do
			expect(takes("SetSettings", { effects = effects })).toBe(false)
			expect(takes("SetSettings", { sound = true, effects = effects })).toBe(false)
		end
		expect(takes("SetSettings", { sound = true, volume = 1 })).toBe(false)
		expect(Actions.SetSettings.mutating).toBe(true)
		expect(Actions.SetSettings.rate).toEqual({ 5, 5 })
	end)

	it("replicates the collection and the settings", function()
		for _, key in { "collection", "settings" } do
			expect(table.find(StateKeys, key)).never.toBeNil()
		end
	end)
end)
