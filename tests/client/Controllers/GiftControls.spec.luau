--!strict
-- Tests for GiftControls (spec 007, I1): what a gift code asks for and answers, and when the game offers
-- to invite a friend. The codes here are made up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Config = require(ReplicatedStorage.Shared.Config.Invites)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local GiantSteps = require(ReplicatedStorage.Tests.client.GiantSteps)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local CLIENT = StarterPlayer.StarterPlayerScripts.Client

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

local function push(values: { [string]: unknown }, cleared: { string }?)
	ShopSteps.pushRaw(harness, values, cleared)
end

local function boot()
	ctx = ClientHarness.boot(harness)
	push({ goals = 1, pen = {}, rebirths = 0, speed = 0, coins = 0, friends = 0 })
end

-- Lets `seconds` pass, a frame each half a second.
local function pass(seconds: number)
	for _ = 1, seconds * 2 do
		ClientHarness.advance(harness, 0.5)
	end
end

-- Something good happens: a rebirth.
local function goodThing(rebirths: number)
	push({ rebirths = rebirths })
end

-- The requests of a code that reached the server.
local function asked(): { unknown }
	local codes = {}
	for _, sent in harness.sent do
		if sent.name == "RedeemCode" then
			table.insert(codes, sent.args.code)
		end
	end
	return codes
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

describe("GiftControls.redeem", function()
	it("sends the code as it is written and tells what it gave", function()
		boot()
		local gifts = {}
		ctx.GiftControls.Redeemed:Connect(function(gift)
			table.insert(gifts, gift)
		end)
		harness.answers.RedeemCode = function()
			return { ok = true, value = { coins = 200, chances = 1 } }
		end

		ctx.GiftControls.redeem(" fake one ")

		expect(asked()).toEqual({ "FAKEONE" })
		expect(gifts).toEqual({ { coins = 200, chances = 1 } })
		expect(ctx.GiftControls.isRedeeming()).toBe(false)
	end)

	it("tells why the server refused, and refuses by itself what cannot be a code", function()
		boot()
		local reasons = {}
		ctx.GiftControls.Refused:Connect(function(reason)
			table.insert(reasons, reason)
		end)
		harness.answers.RedeemCode = function()
			return { ok = false, code = "expired" }
		end
		ctx.GiftControls.redeem("FAKEONE")
		ctx.GiftControls.redeem("¡hola!")
		ctx.GiftControls.redeem("   ")
		expect(reasons).toEqual({ "expired", "unknown_code" })
		expect(asked()).toEqual({ "FAKEONE" })
	end)
end)

describe("GiftControls.redeem and the answer", function()
	it("sends one at a time", function()
		boot()
		harness.answers.RedeemCode = function(): unknown
			return coroutine.yield()
		end
		ctx.GiftControls.redeem("FAKEONE")
		expect(ctx.GiftControls.isRedeeming()).toBe(true)
		ctx.GiftControls.redeem("FAKETWO")
		expect(asked()).toEqual({ "FAKEONE" })
	end)

	it("ignores an answer that is not a gift", function()
		boot()
		local gifts = 0
		ctx.GiftControls.Redeemed:Connect(function()
			gifts += 1
		end)
		harness.answers.RedeemCode = function()
			return { ok = true, value = { coins = "all" } }
		end
		ctx.GiftControls.redeem("FAKEONE")
		expect(gifts).toBe(0)
	end)
end)

describe("GiftControls and the offer to invite", function()
	it("comes a while after something good, and leaves by itself", function()
		boot()
		pass(Config.WaitSeconds + 2)
		expect(ctx.GiftControls.isOffering()).toBe(false)
		goodThing(1)
		pass(Config.WaitSeconds - 1)
		expect(ctx.GiftControls.isOffering()).toBe(false)
		pass(2)
		expect(ctx.GiftControls.isOffering()).toBe(true)
		pass(Config.ShowSeconds)
		expect(ctx.GiftControls.isOffering()).toBe(false)
	end)

	it("comes once in a game", function()
		boot()
		goodThing(1)
		pass(Config.WaitSeconds + Config.ShowSeconds + 2)
		goodThing(2)
		local offered = false
		for _ = 1, Config.GiveUpSeconds + 5 do
			pass(1)
			offered = offered or ctx.GiftControls.isOffering()
		end
		expect(offered).toBe(false)
	end)
end)

describe("GiftControls and when not to offer", function()
	it("waits until the arms are empty, and goes away when they are not", function()
		boot()
		goodThing(1)
		ShopSteps.carry(harness, 1)
		pass(Config.WaitSeconds + 3)
		expect(ctx.GiftControls.isOffering()).toBe(false)
		push({ trip = {} })
		pass(1)
		expect(ctx.GiftControls.isOffering()).toBe(true)
		ShopSteps.carry(harness, 1)
		pass(1)
		expect(ctx.GiftControls.isOffering()).toBe(false)
	end)

	it("never comes over a panel", function()
		boot()
		ctx.PanelControls.open("Shop")
		goodThing(1)
		pass(Config.WaitSeconds + 3)
		expect(ctx.GiftControls.isOffering()).toBe(false)
		ctx.PanelControls.close()
		pass(1)
		expect(ctx.GiftControls.isOffering()).toBe(true)
	end)
end)

describe("GiftControls and who is busy", function()
	it("never comes in the tutorial, which has no goal yet", function()
		boot()
		push({}, { "goals" })
		goodThing(1)
		pass(Config.WaitSeconds + 3)
		expect(ctx.GiftControls.isOffering()).toBe(false)
		push({ goals = 1 })
		pass(1)
		expect(ctx.GiftControls.isOffering()).toBe(true)
	end)

	it("never comes on the treadmill nor over the offer of a Second Chance", function()
		boot()
		local at = harness.clock:now()
		local busy: { [string]: { [string]: unknown } } = {
			training = { speed = 1, at = at, rate = 1, boostedUntil = 0 },
			escape = { openedAt = at, endsAt = at + 1000, requested = false },
		}
		goodThing(1)
		for key, state in busy do
			push({ [key] = state })
			pass(Config.WaitSeconds + 3)
			expect({ key, ctx.GiftControls.isOffering() }).toEqual({ key, false })
			push({}, { key })
		end
		pass(1)
		expect(ctx.GiftControls.isOffering()).toBe(true)
	end)

	it("never comes to who may not invite", function()
		harness.invites.canInvite = function()
			return false
		end
		boot()
		goodThing(1)
		pass(Config.WaitSeconds + 3)
		expect(ctx.GiftControls.canInvite()).toBe(false)
		expect(ctx.GiftControls.isOffering()).toBe(false)
	end)
end)

describe("GiftControls and the giant that is awake", function()
	it("keeps the offer for after it, since the giant speaks over it", function()
		boot()
		push({ giant = GiantSteps.view() })
		goodThing(1)
		pass(Config.WaitSeconds + 3)
		expect(ctx.GiftControls.isOffering()).toBe(false)
		push({}, { "giant" })
		pass(1)
		expect(ctx.GiftControls.isOffering()).toBe(true)
	end)
end)

describe("GiftControls and who calls for help", function()
	local HELPER = {
		goals = #Goals.List,
		goalTally = { big = {}, giant = false, errands = 0, count = 0 },
	}

	-- Somebody near calls, or not any more.
	local function call(isCalled: boolean)
		require(CLIENT.UI.World.HelpCalls).set(isCalled)
		pass(1)
	end

	it("waits for as long as they do, and comes a while after", function()
		boot()
		push(HELPER)
		goodThing(1)
		call(true)
		pass(Config.GiveUpSeconds + 5)
		expect(ctx.GiftControls.isOffering()).toBe(false)
		call(false)
		pass(Config.WaitSeconds + 1)
		expect(ctx.GiftControls.isOffering()).toBe(true)
	end)

	it("gives way when it was showing, and comes back whole", function()
		boot()
		push(HELPER)
		goodThing(1)
		pass(Config.WaitSeconds + 2)
		expect(ctx.GiftControls.isOffering()).toBe(true)
		call(true)
		expect(ctx.GiftControls.isOffering()).toBe(false)
		call(false)
		pass(Config.WaitSeconds + 1)
		expect(ctx.GiftControls.isOffering()).toBe(true)
		pass(Config.ShowSeconds - 4)
		expect(ctx.GiftControls.isOffering()).toBe(true)
	end)
end)

describe("GiftControls.invite", function()
	it("opens the window of Roblox and takes the offer away", function()
		boot()
		goodThing(1)
		pass(Config.WaitSeconds + 1)
		ctx.GiftControls.invite()
		expect(harness.invites.opened).toBe(1)
		expect(ctx.GiftControls.isOffering()).toBe(false)
	end)

	it("asks Roblox again when it failed to say whether the player may", function()
		local fails = true
		harness.invites.canInvite = function()
			if fails then
				error("Roblox is down")
			end
			return true
		end
		boot()
		expect(ctx.GiftControls.canInvite()).toBe(false)
		ctx.GiftControls.invite()
		expect(harness.invites.opened).toBe(0)
		fails = false
		pass(Config.RetrySeconds + 1)
		expect(ctx.GiftControls.canInvite()).toBe(true)
	end)

	it("hears of the friends who counted, and of nothing that is not one", function()
		boot()
		local heard = {}
		ctx.GiftControls.FriendCounted:Connect(function(notice)
			table.insert(heard, notice.role)
		end)
		local listener = assert(harness.noticeListener, "expected NetClient to be listening")
		listener({ kind = "invite", role = "host", chances = 1 })
		listener({ kind = "invite", role = "king", chances = 1 })
		listener({ kind = "invite", role = "guest", chances = -1 })
		push({ friends = 3 })
		push({ friends = "many" })
		expect(heard).toEqual({ "host" })
		expect(ctx.GiftControls.friends()).toBe(3)
	end)
end)
