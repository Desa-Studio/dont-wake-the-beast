--!strict
-- Tests for TutorialView.leadTo (spec 006): the arrow for who asks for the way once the tutorial is over, to
-- wherever a goal is done.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Longer than the arrow takes to get anywhere, in frames of a sixtieth of a second.
local SETTLED = 120
local FRAME = 1 / 60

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

local function push(goal: string, x: number?, z: number?)
	local at = if x and z then { x = x, z = z } else nil
	ShopSteps.pushRaw(harness, { tutorial = { step = 1, goal = goal, at = at } })
end

local function frames(count: number)
	for _ = 1, count do
		harness.frame:Fire(FRAME)
	end
end

-- The arrow in the world, or nil while there is none.
local function arrow(): Model?
	local found = harness.viewRoot:FindFirstChild("TutorialArrow", true)
	return if found and found:IsA("Model") then found else nil
end

-- Where the arrow points, on the ground, and how high its tip is.
local function tip(): Vector3
	return assert(arrow(), "expected the arrow"):GetPivot().Position
end

-- The near edge of Meadow: the biomes lie towards the smaller z.
local MEADOW = -WorldLayout.biome("Meadow").start

-- A beast at `z`, `x` studs from the middle of the biomes.
local function beastAt(x: number, z: number, state: string): Model
	return ClientHarness.beast(harness, state, Vector3.new(x, 2, z) - harness.here)
end

-- Puts the player at `z` with only Meadow open.
local function standAt(z: number)
	harness.ownPosition = Vector3.new(0, 3, z)
	ShopSteps.pushRaw(harness, { biomes = { "Meadow" } })
end

describe("TutorialView.leadTo", function()
	it("leads to the treadmill and to the circle of a stand of the own plot", function()
		standAt(MEADOW + 40)
		ShopSteps.pushRaw(harness, { plot = 3 })
		ctx.TutorialView.leadTo("Treadmill")
		frames(SETTLED)
		local treadmill = WorldLayout.plot(3).treadmill
		expect(tip().X).toBeCloseTo(treadmill.x, 1)
		expect(tip().Z).toBeCloseTo(treadmill.z, 1)

		for _, panel in { "Upgrades", "Rebirth", "Biomes" } :: { any } do
			ctx.TutorialView.leadTo(panel)
			frames(SETTLED)
			local spot = assert(StandRules.spot(3, panel), "expected a stand")
			expect(tip().X).toBeCloseTo(spot.center.x, 1)
			expect(tip().Z).toBeCloseTo(spot.center.z, 1)
		end
	end)

	it("goes away once the player opens the window or gets on the treadmill", function()
		standAt(MEADOW + 40)
		ShopSteps.pushRaw(harness, { plot = 3 })
		ctx.TutorialView.leadTo("Rebirth")
		frames(2)
		expect(arrow()).never.toBeNil()
		ctx.PanelControls.open("Rebirth")
		frames(2)
		ctx.PanelControls.close()
		frames(2)
		expect(arrow()).toBeNil()

		ctx.TutorialView.leadTo("Treadmill")
		frames(2)
		expect(arrow()).never.toBeNil()
		local training = { speed = 0, at = harness.clock:now(), rate = 5, boostedUntil = 0 }
		ShopSteps.pushRaw(harness, { training = training })
		frames(2)
		expect(arrow()).toBeNil()
	end)
end)

describe("TutorialView.leadTo until something is done", function()
	it("leads while it is not, and goes away soon after it is", function()
		standAt(MEADOW + 40)
		ShopSteps.pushRaw(harness, { plot = 3 })
		local isDone = false
		ctx.TutorialView.leadTo("Upgrades", nil, function()
			return isDone
		end)
		frames(SETTLED)
		expect(arrow()).never.toBeNil()

		isDone = true
		frames(60)
		expect(arrow()).toBeNil()
	end)

	it("forgets what ended the last one when it leads somewhere else", function()
		standAt(MEADOW + 40)
		ShopSteps.pushRaw(harness, { plot = 3 })
		ctx.TutorialView.leadTo("Upgrades", nil, function()
			return true
		end)
		frames(60)
		ctx.TutorialView.leadTo("Rebirth")
		frames(SETTLED)
		expect(arrow()).never.toBeNil()
	end)
end)

-- The middle of where the Epic of Meadow sleeps.
local function epicBand(): number
	for _, band in Biomes.Meadow.Species do
		if band.species == "meadow_epic" then
			local strip = WorldLayout.biome("Meadow")
			return -(strip.start + (band.from + band.to) / 2 * strip.length)
		end
	end
	error("Meadow has no Epic")
end

describe("TutorialView.leadTo an Epic", function()
	it(
		"leads to where it sleeps while there is none in sight, from inside the biome too",
		function()
			standAt(MEADOW - 300)
			beastAt(5, MEADOW - 290, "Sleeping")
			task.wait()

			ctx.TutorialView.leadTo("Beast", { isEpic = true })
			frames(SETTLED)
			expect(tip().Z).toBeCloseTo(epicBand(), 1)
		end
	)

	it("does not send anybody for a Legendary, which is far too heavy", function()
		standAt(MEADOW + 40)
		local legendary = beastAt(5, MEADOW - 10, "Sleeping")
		legendary:SetAttribute("Species", "meadow_legendary")
		task.wait()

		ctx.TutorialView.leadTo("Beast", { isEpic = true })
		frames(SETTLED)
		expect(tip().Z).toBeCloseTo(epicBand(), 1)
	end)
end)

describe("TutorialView.leadTo an Epic that weighs too much", function()
	it("passes by it, for the nearest one the player gets home or where they sleep", function()
		standAt(MEADOW + 40)
		local large = beastAt(-20, epicBand() + 20, "Sleeping")
		large:SetAttribute("Species", "meadow_epic")
		large:SetAttribute("Size", "Large")
		beastAt(12, epicBand(), "Sleeping"):SetAttribute("Species", "meadow_epic")
		task.wait()
		for speed, x in { [0] = 0, [500] = 12, [20000] = -20 } do
			ShopSteps.pushRaw(harness, { plot = 4, speed = speed, calmCharges = 2 })
			ctx.TutorialView.leadTo("Beast", { isEpic = true })
			frames(SETTLED)
			expect({ speed, math.round(tip().X) }).toEqual({ speed, x })
		end
	end)
end)

describe("TutorialView.leadTo a beast", function()
	it("passes by the beasts that will not do", function()
		standAt(MEADOW + 40)
		ShopSteps.pushRaw(harness, { plot = 4, speed = 1000, calmCharges = 2 })
		beastAt(5, MEADOW - 10, "Sleeping")
		local epic = beastAt(-10, MEADOW - 60, "Sleeping")
		epic:SetAttribute("Species", "meadow_epic")
		task.wait()

		ctx.TutorialView.leadTo("Beast", { isEpic = true })
		frames(SETTLED)
		expect(tip().X).toBeCloseTo(-10, 1)
	end)

	it(
		"leads to the start of the biome that is wanted while none of its beasts is in sight",
		function()
			standAt(MEADOW + 40)
			beastAt(5, MEADOW - 10, "Sleeping")
			task.wait()
			ctx.TutorialView.leadTo("Beast", { biome = "Swamp" })
			frames(SETTLED)
			expect(tip().Z).toBeCloseTo(-WorldLayout.biome("Swamp").start, 1)
		end
	)

	it("does nothing without a plot, nor in the tutorial", function()
		standAt(MEADOW + 40)
		ctx.TutorialView.leadTo("Upgrades")
		frames(2)
		expect(arrow()).toBeNil()

		push("collect", 3040, 3020)
		ctx.TutorialView.leadTo("Beast")
		frames(SETTLED)
		expect(tip().X).toBeCloseTo(3040, 1)
	end)
end)

describe("TutorialView.leadTo a species", function()
	it("leads to a species, but not to a large one of it that is not Easy yet", function()
		local strip, band = WorldLayout.biome("Meadow"), Biomes.Meadow.Species[3]
		local far = -(strip.start + band.to * strip.length)
		standAt(far)
		-- Easy with 200 of Speed when it is normal, wherever it lies.
		ShopSteps.pushRaw(harness, { plot = 4, speed = 200 })
		local large = beastAt(60, far, "Sleeping")
		large:SetAttribute("Species", "meadow_rare")
		large:SetAttribute("Size", "Large")
		local normal = beastAt(-10, -(strip.start + band.from * strip.length), "Sleeping")
		normal:SetAttribute("Species", "meadow_rare")
		task.wait()

		ctx.TutorialView.leadTo("Beast", { species = "meadow_rare" })
		frames(SETTLED)
		expect(tip().X).toBeCloseTo(-10, 1)
	end)

	it("leads to where that species sleeps while there is none in sight", function()
		standAt(MEADOW + 40)
		ctx.TutorialView.leadTo("Beast", { species = "meadow_rare" })
		frames(SETTLED)
		local strip, band = WorldLayout.biome("Meadow"), Biomes.Meadow.Species[3]
		expect(tip().Z).toBeCloseTo(-(strip.start + (band.from + band.to) / 2 * strip.length), 1)
	end)
end)

describe("TutorialView.leadTo what an errand asks for", function()
	-- A sleeping beast at `x` with these attributes, in front of the player.
	local function near(x: number, attributes: { [string]: string })
		local model = beastAt(x, MEADOW - 10, "Sleeping")
		for name, value in attributes do
			model:SetAttribute(name, value)
		end
	end

	it("leads to the rare enough and to the ones with a mutation", function()
		standAt(MEADOW + 40)
		ShopSteps.pushRaw(harness, { plot = 4, speed = 5000 })
		near(0, { Species = "meadow_common" })
		near(-20, { Species = "meadow_epic" })
		near(-30, { Species = "meadow_common", Mutation = "Golden" })
		near(5, { Species = "meadow_legendary", Mutation = "Golden", Size = "Large" })
		task.wait()

		for _, case in
			{
				{ wanted = { rarity = "Rare" }, x = -20 },
				{ wanted = { isMutant = true }, x = -30 },
			} :: { any }
		do
			ctx.TutorialView.leadTo("Beast", case.wanted)
			frames(SETTLED)
			expect({ case.wanted, math.round(tip().X) }).toEqual({ case.wanted, case.x })
		end
	end)

	it("passes by the ones that are too heavy still", function()
		standAt(MEADOW + 40)
		ShopSteps.pushRaw(harness, { plot = 4, speed = 0 })
		beastAt(-20, epicBand(), "Sleeping"):SetAttribute("Species", "meadow_epic")
		task.wait()
		ctx.TutorialView.leadTo("Beast", { rarity = "Epic" :: any })
		frames(SETTLED)
		-- The middle of where they sleep, and not that one.
		expect(tip().X).toBeCloseTo(0, 1)
	end)
end)

describe("TutorialView.leadTo a beast of a biome", function()
	it("leads to no beast of it that is too heavy, nor to a Legendary", function()
		local swamp = WorldLayout.biome("Swamp")
		local far = -(swamp.start + 0.9 * swamp.length)
		harness.ownPosition = Vector3.new(0, 3, far)
		ShopSteps.pushRaw(harness, { plot = 4, speed = 0, biomes = { "Meadow", "Swamp" } })
		ShopSteps.pushRaw(harness, { calmCharges = 5 })
		beastAt(-20, far, "Sleeping"):SetAttribute("Species", "swamp_epic")
		task.wait()
		ctx.TutorialView.leadTo("Beast", { biome = "Swamp" })
		frames(SETTLED)
		expect(tip().Z).toBeCloseTo(-swamp.start, 1)

		ShopSteps.pushRaw(harness, { speed = 1e6 })
		beastAt(5, far, "Sleeping"):SetAttribute("Species", "swamp_legendary")
		task.wait()
		ctx.TutorialView.leadTo("Beast", { biome = "Swamp" })
		frames(SETTLED)
		expect(tip().X).toBeCloseTo(-20, 1)
	end)
end)

describe("TutorialView.leadTo a Legendary", function()
	it("leads to one the player gets home doing what the screen says, and to no other", function()
		standAt(MEADOW + 40)
		beastAt(8, -406, "Sleeping"):SetAttribute("Species", "meadow_legendary")
		task.wait()
		for speed, x in { [110] = 0, [300] = 8, [999] = 8 } do
			ShopSteps.pushRaw(harness, { plot = 4, speed = speed, calmCharges = 5 })
			ctx.TutorialView.leadTo("Beast", { species = "meadow_legendary" })
			frames(SETTLED)
			expect({ speed, math.round(tip().X) }).toEqual({ speed, x })
		end
	end)
end)

describe("TutorialView.leadTo any beast", function()
	it("passes by the ones that are too heavy, as the arrow at the edge of the screen", function()
		standAt(epicBand() + 30)
		ShopSteps.pushRaw(harness, { plot = 4, speed = 0 })
		beastAt(-20, epicBand(), "Sleeping"):SetAttribute("Species", "meadow_epic")
		beastAt(15, epicBand() + 100, "Sleeping")
		task.wait()
		for _, wanted in { false, { isEpic = false } } :: { any } do
			ctx.TutorialView.leadTo("Beast", wanted or nil)
			frames(SETTLED)
			expect(tip().X).toBeCloseTo(15, 1)
		end
	end)

	it("passes by one of a species that this client does not know", function()
		standAt(MEADOW + 40)
		ShopSteps.pushRaw(harness, { plot = 4 })
		beastAt(-20, MEADOW - 20, "Sleeping"):SetAttribute("Species", "meadow_new")
		beastAt(15, MEADOW - 60, "Sleeping")
		task.wait()
		ctx.TutorialView.leadToBeast()
		frames(SETTLED)
		expect(tip().X).toBeCloseTo(15, 1)
	end)
end)

describe("TutorialView.leadTo a giant", function()
	it("leads to the light of it that is nearest", function()
		harness.ownPosition = Vector3.new(0, 3, 0)
		ShopSteps.pushRaw(harness, { plot = 4 })
		ctx.TutorialView.leadTo("Giant", { giant = "Crocodile" })
		frames(SETTLED)
		local spot = GiantRules.nearestSpot("Crocodile", Vector3.new(0, 3, 0))
		expect(tip().X).toBeCloseTo(spot.X, 1)
		expect(tip().Z).toBeCloseTo(spot.Y, 1)
	end)
end)
