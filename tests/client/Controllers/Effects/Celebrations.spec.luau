--!strict
-- Tests for Celebrations: a rare delivery is a bigger party, a full cart is one, the coins fly only
-- when the player collects in person and not too often, a rescue wraps the beast where it is, and
-- what is no success celebrates nothing.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local Steps = require(ReplicatedStorage.Tests.client.Controllers.Effects.EffectSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local EFFECTS = StarterPlayer.StarterPlayerScripts.Client.Controllers.Effects
local COMMON, RARE = "meadow_common", "meadow_rare"

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness, ctx = Steps.boot()
end)

afterEach(Steps.destroy)

-- How many papers a second fall now, and how many of their emitters are blue: the colour of a Rare.
local function papers(): (number, number)
	local rate, blues = 0, 0
	for _, item in Steps.shown("ParticleEmitter") do
		local emitter = item :: ParticleEmitter
		local color = emitter.Color.Keypoints[1].Value
		rate += emitter.Rate
		blues += if color.B > color.R and color.B > color.G then 1 else 0
	end
	return rate, blues
end

describe("Celebrations of a delivery", function()
	beforeEach(Steps.join)

	it("celebrates a rare delivery more", function()
		Steps.deliver(COMMON, 5)
		local plain, plainBlues = papers()
		Steps.wait(EffectLooks.Bursts.Confetti.Seconds + 0.1)

		Steps.deliver(RARE, 6)
		local rich, richBlues = papers()
		expect(plain > 0 and rich > plain).toBe(true)
		expect(richBlues > plainBlues).toBe(true)
	end)

	it("celebrates a full cart once, for the rarest of it", function()
		Steps.send({
			trip = {
				{ id = "a", species = RARE, value = 80, at = 0, rate = 1 },
				{ id = "b", species = COMMON, value = 80, at = 0, rate = 1 },
			},
		})
		local pen = PenSteps.beasts(6, COMMON)
		table.insert(pen, { species = RARE } :: any)
		Steps.send({ trip = {}, pen = pen })
		Steps.frame()

		expect(#Steps.playing("Confetti")).toBe(1)
		local _, blues = papers()
		expect(blues >= 2).toBe(true)
	end)
end)

describe("Celebrations of a close call", function()
	beforeEach(Steps.join)

	it("throws twice the papers for who got home by a hair, and once for the rest", function()
		Steps.deliver(COMMON, 5)
		expect(#Steps.playing("Confetti")).toBe(1)

		ClientHarness.notice(harness, { kind = "close", seconds = 1, coins = 120 })
		Steps.frame()
		expect(#Steps.playing("Confetti")).toBe(2)
	end)

	it("throws none for a beast that got away or was put back to sleep", function()
		ClientHarness.notice(harness, { kind = "lost", cause = "holes", count = 3, speed = 0 })
		ClientHarness.notice(harness, { kind = "saved" })
		Steps.frame()
		expect(#Steps.playing("Confetti")).toBe(0)
	end)
end)

describe("Celebrations of a mother", function()
	beforeEach(Steps.join)

	it("throws papers over who got away from her, and none when she wakes up", function()
		ClientHarness.notice(harness, { kind = "guard", event = "woke" })
		Steps.frame()
		expect(#Steps.playing("Confetti")).toBe(0)

		ClientHarness.notice(harness, { kind = "guard", event = "outran", coins = 90 })
		Steps.frame()
		expect(#Steps.playing("Confetti")).toBe(1)
	end)
end)

describe("Celebrations of two players", function()
	beforeEach(Steps.join)

	it("wraps the beast that was helped, and glows for who helped", function()
		local play = jest.spyOn(require(EFFECTS.Bursts), "play")
		ClientHarness.notice(harness, { kind = "helped", name = "Kid2", isLast = false })
		ClientHarness.notice(harness, { kind = "thanked", name = "Kid1", coins = 20 })
		expect({ play.mock.calls[1][1], play.mock.calls[2][1] }).toEqual({ "Rescue", "Glow" })
	end)
end)

describe("Celebrations of the very first beast", function()
	beforeEach(Steps.join)

	-- How many times the papers were thrown until the last ones fell.
	local function throws(): number
		local play = jest.spyOn(require(EFFECTS.Bursts), "play")
		Steps.deliver(COMMON, 5)
		Steps.wait(EffectLooks.FirstWaves * EffectLooks.FirstWaveSeconds + 0.2)
		local count = 0
		for _, call in play.mock.calls do
			count += if call[1] == "Confetti" then 1 else 0
		end
		return count
	end

	it("throws the papers over and over", function()
		Steps.send({ collection = { obtained = {}, claimed = {} } })
		expect(throws()).toBe(EffectLooks.FirstWaves)
	end)

	it("throws them once for who had brought another home", function()
		local had = { frost_common = { Normal = true } }
		Steps.send({ collection = { obtained = had, claimed = {} } })
		expect(throws()).toBe(1)
	end)
end)

describe("Celebrations of a premiere", function()
	beforeEach(Steps.join)

	-- Brings home a species in Crystal that the player had not in `had`.
	local function bring(had: { [string]: { [string]: boolean } })
		Steps.send({ collection = { obtained = had, claimed = {} } })
		Steps.send({ trip = { { id = "a", species = COMMON, value = 80, at = 0, rate = 1 } } })
		local pen = PenSteps.beasts(5, COMMON)
		table.insert(pen, { species = COMMON, mutation = "Crystal" } :: any)
		Steps.send({ trip = {}, pen = pen })
		Steps.frame()
	end

	it("bursts in the color of a mutation the first time, and only then", function()
		bring({ [COMMON] = { Normal = true } })
		expect(#Steps.playing("CrystalBurst")).toBe(1)
	end)

	it("does not burst for one the player had", function()
		bring({ [COMMON] = { Crystal = true } })
		expect(#Steps.playing("CrystalBurst")).toBe(0)
	end)
end)

describe("Celebrations of the coins", function()
	beforeEach(Steps.join)

	it("sends the coins from the plate to the player", function()
		Steps.collect(1)
		local spot = Steps.playing("CoinFly")[1]
		local plate = spot.Position
		local flying = Steps.shown("BasePart")
		expect(#flying >= 5 and #flying <= 12).toBe(true)

		Steps.wait(0.3)
		local closer = 0
		for _, item in Steps.shown("BasePart") do
			local coin = item :: BasePart
			if (coin.Position - plate).Magnitude > 5 then
				closer += 1
			end
		end
		expect(closer > 0).toBe(true)
	end)

	it("does not repeat the coins while the player stands on the plate", function()
		Steps.collect(1)
		Steps.wait(1)
		Steps.collect(2)
		expect(#Steps.playing("CoinFly")).toBe(0)

		Steps.wait(3)
		Steps.collect(5)
		expect(#Steps.playing("CoinFly")).toBe(1)
	end)

	it("shows no coins when Auto Collect brings them from afar", function()
		Steps.send({ coins = Steps.coins() + 300, uncollected = { value = 0, at = 1, rate = 0 } })
		Steps.frame()

		expect(Steps.shown()).toEqual({})
	end)
end)

describe("Celebrations in Low", function()
	it("does not look for beasts whose cloud would not show", function()
		-- Reason: the spec counts the questions Celebrations asks; the others ask with another reach.
		local view, looks = ctx.BeastView :: any, 0
		local near = view.sleepingNear
		view.sleepingNear = function(radius: number): { ClientContext.NearBeast }
			looks += if radius == BeastLook.MarkDistance then 1 else 0
			return near(radius)
		end
		ClientHarness.check(harness)
		expect(looks).toBe(1)

		ctx.Effects.setDetail("Low")
		ClientHarness.check(harness)
		expect(looks).toBe(1)
	end)
end)

describe("Celebrations of a rescue", function()
	beforeEach(Steps.join)

	it("wraps the beast of a cart where the cart is", function()
		local cart = Instance.new("Model")
		cart:SetAttribute("OwnerUserId", ctx.deps.userId)
		local body = Instance.new("Part")
		body.Name = "Body"
		body.Anchored = true
		body.Position = harness.here + Vector3.new(0, 0, 14)
		body.Parent = cart
		CollectionService:AddTag(cart, "Cart")
		cart.Parent = harness.serverRoot
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(50, 0, 0))
		model:SetAttribute("Carrier", ctx.deps.userId)
		model:SetAttribute("CartSlot", 1)
		ClientHarness.check(harness)

		Steps.rescue()

		expect(Steps.near(Steps.playing("Rescue")[1].Position, body.Position, 4)).toBe(true)
	end)
end)

describe("Celebrations of nothing", function()
	it("celebrates nothing when the player joins", function()
		Steps.join()
		Steps.frame()

		expect(Steps.shown()).toEqual({})
	end)

	it("does not celebrate a sale as a delivery", function()
		Steps.join()
		Steps.send({
			pen = PenSteps.beasts(4, COMMON),
			coins = Steps.coins() + 60,
			uncollected = { value = 300, at = 5, rate = 0 },
		})
		Steps.frame()

		expect(Steps.shown()).toEqual({})
	end)

	it("wraps the beast of the free one as that of any other", function()
		Steps.join()
		Steps.rescue("first")
		Steps.frame()

		expect(#Steps.playing("Rescue")).toBe(1)
	end)

	it("does not celebrate a purchase that rescued nothing", function()
		Steps.join()
		ClientHarness.notice(
			harness,
			{ kind = "purchase", key = "SecondChance", outcome = "saved" }
		)
		Steps.frame()

		expect(Steps.shown()).toEqual({})
	end)
end)
