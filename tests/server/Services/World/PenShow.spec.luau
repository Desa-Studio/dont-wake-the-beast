--!strict
-- Tests for World/PenShow: what every client sees of the pen of each plot with an owner, its
-- beasts, its coins and its sign.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OWNER, NEXT = 8000000001, 8000000002
local COMMON = { species = "meadow_common" }
local GOLDEN_RARE = { species = "meadow_rare", mutation = "Golden" :: "Golden" }
-- Somewhere on the plaza, away from every plate.
local AWAY = Vector3.new(0, 3, -30)
local COIN_ATTRIBUTES = { "OwnerUserId", "CoinsValue", "CoinsAt", "CoinsRate" }

local h: ServerHarness.Harness
local Pen: Context.PenService

-- The model of plot `index` in the map the harness built.
local function plotModel(index: number): Model
	local map = assert(h.root:FindFirstChild("World"), "expected the map under the root")
	local plot = map:FindFirstChild(`Plot{index}`)
	assert(plot and plot:IsA("Model"), "expected the plot's model")
	return plot
end

-- The parts that stand for the beasts of plot `index`, in the order of the pen.
local function beastsOn(index: number): { BasePart }
	local folder = assert(plotModel(index):FindFirstChild("PenBeasts"), "expected PenBeasts")
	local found: { BasePart } = {}
	for at = 1, #folder:GetChildren() do
		local part = folder:FindFirstChild(`PenBeast{at}`)
		assert(part and part:IsA("BasePart"), `expected PenBeast{at}`)
		table.insert(found, part)
	end
	return found
end

-- Whether `part` stands on `spot`, to the precision of a part's position.
local function isOn(part: BasePart, spot: WorldLayout.Point): boolean
	return math.abs(part.Position.X - spot.x) < 0.001 and math.abs(part.Position.Z - spot.z) < 0.001
end

-- The text of the label `name` on the sign of plot `index`.
local function signText(index: number, name: string): string
	local sign = assert(plotModel(index):FindFirstChild("Sign"), "expected a sign")
	local label = sign:FindFirstChild(name, true)
	assert(label and label:IsA("TextLabel"), `expected the label {name} on the sign`)
	return label.Text
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot({ world = true })
	Pen = h.ctx.Pen
	-- With the fake clock still, one frame builds the whole map.
	ServerHarness.step(h, 0)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("World/PenShow pen", function()
	it("shows each beast of the owner's pen on the plot with its species and mutation", function()
		local _, session = ServerHarness.enter(h, OWNER, AWAY)
		Pen.admit(session, COMMON)
		Pen.admit(session, GOLDEN_RARE)

		local beasts = beastsOn(1)
		local spots = WorldLayout.penSpots(1)
		expect(#beasts).toBe(2)
		expect(beasts[1]:GetAttribute("Species")).toBe("meadow_common")
		expect(beasts[1]:GetAttribute("Mutation")).toBeNil()
		expect(beasts[2]:GetAttribute("Species")).toBe("meadow_rare")
		expect(beasts[2]:GetAttribute("Mutation")).toBe("Golden")
		for at, part in beasts do
			expect(isOn(part, spots[at])).toBe(true)
			expect({ part.Transparency, part.Anchored }).toEqual({ 1, true })
			expect({ part.CanCollide, part.CanQuery, part.CanTouch }).toEqual({
				false,
				false,
				false,
			})
		end

		expect(Pen.sell(session, 1, COMMON).ok).toBe(true)

		local left = beastsOn(1)
		expect(#left).toBe(1)
		expect(left[1]:GetAttribute("Species")).toBe("meadow_rare")
		expect(left[1]:GetAttribute("Mutation")).toBe("Golden")
		expect(isOn(left[1], spots[1])).toBe(true)
	end)

	it("writes the coins on the plot as value, instant and rate", function()
		local _, session = ServerHarness.enter(h, OWNER, AWAY)
		Pen.admit(session, GOLDEN_RARE)
		ServerHarness.step(h, 5)
		Pen.credit(session, 10000)

		local plot = plotModel(1)
		local coins = Pen.uncollectedOf(session)
		expect(plot:GetAttribute("OwnerUserId")).toBe(OWNER)
		expect(plot:GetAttribute("CoinsValue")).toBe(coins.value)
		expect(plot:GetAttribute("CoinsAt")).toBe(coins.at)
		expect(plot:GetAttribute("CoinsRate")).toBe(16)
		expect(coins.value >= 10000).toBe(true)
		expect(plotModel(2):GetAttribute("CoinsValue")).toBeNil()
	end)
end)

describe("World/PenShow sizes", function()
	it("shows the size of each beast on a stand that rests on the ground", function()
		local _, session = ServerHarness.enter(h, OWNER, AWAY)
		Pen.admit(session, { species = "meadow_common", size = "Small" })
		Pen.admit(session, COMMON)
		Pen.admit(session, { species = "meadow_common", size = "Large" })

		local sizes, heights = {}, {}
		for at, part in beastsOn(1) do
			sizes[at] = part:GetAttribute("Size") or "normal"
			heights[at] = math.round(part.Size.Y * 1000) / 1000
			expect(math.abs(part.Position.Y - part.Size.Y / 2) < 1e-4).toBe(true)
		end
		expect(sizes).toEqual({ "Small", "normal", "Large" })
		expect(heights).toEqual({ 1.6, 2, 2.5 })
	end)

	it("makes a new stand when the beast of a spot is now of another size", function()
		local _, session = ServerHarness.enter(h, OWNER, AWAY)
		Pen.admit(session, { species = "meadow_common", size = "Large" })
		Pen.admit(session, COMMON)
		local before = beastsOn(1)[1]

		expect(Pen.sell(session, 1, { species = "meadow_common", size = "Large" }).ok).toBe(true)

		local now = beastsOn(1)
		expect(#now).toBe(1)
		expect(now[1]).never.toBe(before)
		expect(now[1]:GetAttribute("Size")).toBeNil()
	end)
end)

describe("World/PenShow sign and owner", function()
	it("writes the owner's name and coins per second on the sign", function()
		local player, session = ServerHarness.enter(h, OWNER, AWAY)
		Pen.admit(session, COMMON)
		Pen.admit(session, { species = "meadow_uncommon" })

		expect(signText(1, "Name")).toBe(player.Name)
		expect(signText(1, "Rate")).toBe("4.0/s")
		expect(signText(2, "Name")).toBe("Free plot")
		expect(signText(2, "Rate")).toBe("")
	end)

	it("writes the owner's rebirths on the sign", function()
		h.store:seed(PenSteps.keyOf(OWNER), PenSteps.profile({ rebirths = 3 }))
		ServerHarness.enter(h, OWNER, AWAY)

		expect(signText(1, "Rebirths")).toBe("Rebirths: 3")
		expect(signText(2, "Rebirths")).toBe("")
	end)

	it("empties the plot to view when its owner leaves, before another player gets it", function()
		local player, session = ServerHarness.enter(h, OWNER, AWAY)
		Pen.admit(session, GOLDEN_RARE)
		Pen.credit(session, 500)

		h.players:leave(player)

		local plot = plotModel(1)
		for _, name in COIN_ATTRIBUTES do
			expect(plot:GetAttribute(name)).toBeNil()
		end
		expect(#beastsOn(1)).toBe(0)
		expect(signText(1, "Rate")).toBe("")

		ServerHarness.enter(h, NEXT, AWAY)

		expect(plot:GetAttribute("OwnerUserId")).toBe(NEXT)
		expect(plot:GetAttribute("CoinsValue")).toBe(0)
		expect(#beastsOn(1)).toBe(0)
		expect(signText(1, "Rate")).toBe("0.0/s")
	end)
end)
