--!strict
-- Tests for PenView: the beasts and the coins this client draws on each plot near the camera, and
-- always on its own, from a reserve it reuses; and the flash of the own plate after a collect.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PenHarness = require(ReplicatedStorage.Tests.client.PenHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OWN, OTHER = PenHarness.Own, PenHarness.Other
local plotWith, coins = PenHarness.plotWith, PenHarness.coins
local viewOf, drawingsOf = PenHarness.viewOf, PenHarness.drawingsOf
local cameraNear = PenHarness.cameraNear

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- The coins drawn on the pile of plot `index`.
local function pileOf(h: ClientHarness.Harness, index: number): { BasePart }
	local view = viewOf(h, index)
	local pile = if view then view:FindFirstChild("Pile") else nil
	local found: { BasePart } = {}
	for _, item in if pile then pile:GetChildren() else {} do
		if item:IsA("BasePart") and item.Name == "Coin" then
			table.insert(found, item)
		end
	end
	return found
end

-- The text of the label over the pile of plot `index`.
local function labelOf(h: ClientHarness.Harness, index: number): string?
	local view = viewOf(h, index)
	local label = if view then view:FindFirstChild("Amount", true) else nil
	return if label and label:IsA("TextLabel") then label.Text else nil
end

-- Gives the beasts of the pen of `model`, plot `index`, the sizes `sizes` while the camera is out of
-- its reach, comes back and expects each one drawn at its size.
local function expectSizes(h: ClientHarness.Harness, model: Model, index: number, sizes: { string })
	cameraNear(h, index, WorldConfig.PenViewDistance + 2 * WorldConfig.PenViewMargin)
	ClientHarness.check(h)
	expect(#drawingsOf(h, index)).toBe(0)
	local stands = PenHarness.stands(model)
	local wanted: { number } = {}
	for at, size in sizes do
		assert(stands:FindFirstChild(`PenBeast{at}`), "no stand"):SetAttribute("Size", size)
		wanted[at] = CreatureView.Sizes[size]
	end
	cameraNear(h, index, 20)
	ClientHarness.check(h)

	local drawn: { number } = {}
	for at, drawing in drawingsOf(h, index) do
		drawn[at] = math.round(drawing:GetScale() * 1000) / 1000
	end
	table.sort(drawn)
	table.sort(wanted)
	expect(drawn).toEqual(wanted)
end

describe("PenView beasts", function()
	it("draws the beasts of a pen with their mutation", function()
		plotWith(harness, 1, coins(OWN, 0), {
			{ species = "meadow_common" },
			{ species = "meadow_rare", mutation = "Golden" },
		})
		ClientHarness.check(harness)

		local drawings = drawingsOf(harness, 1)
		expect(#drawings).toBe(2)
		local bands = 0
		for _, drawing in drawings do
			bands += if drawing:FindFirstChild("MutationBand", true) then 1 else 0
		end
		expect(bands).toBe(1)
		local layout = WorldLayout.plot(1)
		for _, drawing in drawings do
			local at = drawing:GetPivot().Position
			expect(WorldLayout.inRectangle({ x = at.X, z = at.Z }, layout.pen, layout.penSize)).toBe(
				true
			)
		end
	end)

	it("draws each beast at its size, also with the drawings it had spared", function()
		local model = plotWith(harness, 2, coins(OTHER, 0), {
			{ species = "meadow_common", size = "Small" },
			{ species = "meadow_common", size = "Large" },
		})
		expectSizes(harness, model, 2, { "Small", "Large" })
		expectSizes(harness, model, 2, { "Large", "Small" })
		-- With one of each spared, a reserve that forgets the size gives one of these two wrong.
		expectSizes(harness, model, 2, { "Small", "Small" })
	end)
end)

describe("PenView coins", function()
	it("draws 20 coins at most and the label 10,000 for 10,000 coins (E16)", function()
		plotWith(harness, 1, coins(OWN, 10000), {})
		plotWith(harness, 2, coins(OTHER, 200), {})
		cameraNear(harness, 2, 20)
		ClientHarness.check(harness)

		local big, small = pileOf(harness, 1), pileOf(harness, 2)
		expect(#big).toBe(20)
		expect(#small).toBe(20)
		expect(labelOf(harness, 1)).toBe("10,000")
		expect(big[1].Size.Y / small[1].Size.Y).toBeCloseTo(1.849, 2)
	end)

	it("grows the pile as the coins accrue on the shared clock", function()
		plotWith(harness, 1, coins(OWN, 0, 10), {})
		ClientHarness.check(harness)
		expect(#pileOf(harness, 1)).toBe(0)

		ClientHarness.advance(harness, 5)
		ClientHarness.check(harness)

		expect(#pileOf(harness, 1)).toBe(5)
		expect(labelOf(harness, 1)).toBe("50")
	end)

	it("spins the top coin of the pile on its edge", function()
		plotWith(harness, 1, coins(OWN, 100), {})
		cameraNear(harness, 1, 20)
		ClientHarness.check(harness)
		local top = pileOf(harness, 1)[1]
		for _, coin in pileOf(harness, 1) do
			top = if coin.Position.Y > top.Position.Y then coin else top
		end
		-- A coin is a cylinder: its axis is its RightVector, level while it stands on its edge.
		local before = top.CFrame.RightVector
		expect(math.abs(before.Y) < 0.01).toBe(true)

		harness.frame:Fire(0.1)

		expect(math.abs(top.CFrame.RightVector.Y) < 0.01).toBe(true)
		expect(top.CFrame.RightVector:Dot(before) < 0.999).toBe(true)
	end)
end)

describe("PenView coins from afar", function()
	it("leaves the top coin of a far pile still, and grows the pile anyway", function()
		plotWith(harness, 2, coins(OTHER, 100, 10), {})
		cameraNear(harness, 2, 100)
		ClientHarness.check(harness)
		-- Long enough for the coins to pop in.
		harness.frame:Fire(0.2)
		local before: { [BasePart]: CFrame } = {}
		for _, coin in pileOf(harness, 2) do
			before[coin] = coin.CFrame
		end

		harness.frame:Fire(0.01)
		for coin, at in before do
			expect(coin.CFrame).toBe(at)
		end

		harness.clock:advance(5)
		ClientHarness.check(harness)
		expect(#pileOf(harness, 2)).toBe(15)
	end)
end)

describe("PenView heap", function()
	it("never reaches over the plate, the fence or the next plot", function()
		plotWith(harness, 1, coins(OWN, 2000000), {})
		ClientHarness.check(harness)
		-- Long enough for the coins to pop in.
		harness.frame:Fire(1)

		local layout = WorldLayout.plot(1)
		local fence = layout.pen.x + layout.penSize.x / 2
		local plateEdge = layout.plate.center.z + layout.plate.size.z / 2
		local plotEdge = layout.origin.x + WorldConfig.PlotWidth / 2
		local pile = pileOf(harness, 1)
		expect(#pile).toBe(20)
		for _, coin in pile do
			local radius = coin.Size.Y / 2
			expect(coin.Position.Z - radius).toBeGreaterThanOrEqual(plateEdge - 1e-3)
			expect(coin.Position.X - radius).toBeGreaterThanOrEqual(fence - 1e-3)
			expect(coin.Position.X + radius).toBeLessThanOrEqual(plotEdge + 1e-3)
		end
	end)
end)

describe("PenView reserve", function()
	it("reuses its coins instead of making new ones", function()
		local own = plotWith(harness, 1, coins(OWN, 10000), {})
		ClientHarness.check(harness)
		local before: { [BasePart]: boolean } = {}
		for _, coin in pileOf(harness, 1) do
			before[coin] = true
		end

		own:SetAttribute("CoinsValue", 0.4)
		ClientHarness.check(harness)
		expect(#pileOf(harness, 1)).toBe(0)
		plotWith(harness, 2, coins(OTHER, 10000), {})
		cameraNear(harness, 2, 20)
		ClientHarness.check(harness)

		local after = pileOf(harness, 2)
		expect(#after).toBe(20)
		for _, coin in after do
			expect(before[coin]).toBe(true)
		end
	end)
	it("drops what it drew for a plot that emptied", function()
		local model = plotWith(harness, 1, coins(OWN, 500), { { species = "meadow_common" } })
		ClientHarness.check(harness)
		expect(#drawingsOf(harness, 1)).toBe(1)

		for _, name in { "OwnerUserId", "CoinsValue", "CoinsAt", "CoinsRate" } do
			model:SetAttribute(name, nil)
		end
		assert(model:FindFirstChild("PenBeasts")):ClearAllChildren()
		ClientHarness.check(harness)

		expect(#drawingsOf(harness, 1)).toBe(0)
		expect(#pileOf(harness, 1)).toBe(0)
	end)
end)

describe("PenView reach", function()
	it(
		"draws a far plot only when the camera comes within 120 studs, and always the own one",
		function()
			plotWith(harness, 1, coins(OWN, 100), { { species = "meadow_common" } })
			plotWith(harness, 2, coins(OTHER, 100), { { species = "meadow_common" } })
			ClientHarness.check(harness)
			expect(#drawingsOf(harness, 1)).toBe(1)
			expect(#drawingsOf(harness, 2)).toBe(0)

			cameraNear(harness, 2, 110)
			ClientHarness.check(harness)
			expect(#drawingsOf(harness, 2)).toBe(1)
			expect(#pileOf(harness, 2)).toBe(10)

			cameraNear(harness, 2, 140)
			ClientHarness.check(harness)
			expect(#drawingsOf(harness, 2)).toBe(0)
			expect(#pileOf(harness, 2)).toBe(0)
			expect(#drawingsOf(harness, 1)).toBe(1)
		end
	)

	it("keeps drawing a plot until the camera is PenViewMargin past the reach", function()
		plotWith(harness, 2, coins(OTHER, 100), { { species = "meadow_common" } })
		cameraNear(harness, 2, 110)
		ClientHarness.check(harness)
		local view = viewOf(harness, 2)
		expect(view).never.toBeNil()

		cameraNear(harness, 2, WorldConfig.PenViewDistance + WorldConfig.PenViewMargin / 2)
		ClientHarness.check(harness)
		expect(viewOf(harness, 2)).toBe(view)

		cameraNear(harness, 2, WorldConfig.PenViewDistance + WorldConfig.PenViewMargin * 1.5)
		ClientHarness.check(harness)
		expect(viewOf(harness, 2)).toBeNil()
	end)
end)

describe("PenView flash", function()
	it("flashes the own plate when its CoinsValue goes down", function()
		local own = plotWith(harness, 1, coins(OWN, 10000), {})
		local other = plotWith(harness, 2, coins(OTHER, 10000), {})
		cameraNear(harness, 2, 20)
		ClientHarness.check(harness)
		local flash = harness.viewRoot:FindFirstChild("PlateFlash", true)

		other:SetAttribute("CoinsValue", 0.4)
		ClientHarness.check(harness)
		expect(flash == nil or (flash :: BasePart).Transparency == 1).toBe(true)

		own:SetAttribute("CoinsValue", 0.4)
		ClientHarness.check(harness)

		local shown = harness.viewRoot:FindFirstChild("PlateFlash", true)
		assert(shown and shown:IsA("BasePart"), "expected the flash of the plate")
		local plate = WorldLayout.plot(1).plate.center
		expect(shown.Transparency < 1).toBe(true)
		expect(Vector2.new(shown.Position.X - plate.x, shown.Position.Z - plate.z).Magnitude < 0.01).toBe(
			true
		)
	end)

	it("neither glows nor throws sparks in Low", function()
		local own = plotWith(harness, 1, coins(OWN, 10000), {})
		cameraNear(harness, 1, 20)
		ClientHarness.check(harness)
		local glow = harness.viewRoot:FindFirstChild("PlateFlash", true)
		assert(glow and glow:IsA("BasePart"), "expected the flash of the plate")
		local sparks = glow:FindFirstChildOfClass("ParticleEmitter")
		assert(sparks, "expected the sparks of the plate")
		local PenView = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.PenView)
		PenView.setDetail("Low")

		own:SetAttribute("CoinsValue", 0.4)
		ClientHarness.check(harness)

		-- The plate still says that the coins were taken, with the same color and no halo.
		expect(glow.Transparency < 1).toBe(true)
		expect(glow.Material).toBe(Enum.Material.SmoothPlastic)
		expect(sparks.Parent).toBeNil()
		PenView.setDetail("High")
		expect(glow.Material).toBe(Enum.Material.Neon)
		expect(sparks.Parent).toBe(glow)
	end)
end)
