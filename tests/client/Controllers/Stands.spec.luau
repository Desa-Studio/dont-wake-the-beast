--!strict
-- Tests for Stands: the signs and the circles of the player's own plot, and the windows they open.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Stands)
local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type PanelName = ClientContext.PanelName

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	harness.ownPosition = Steps.home
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function folder(): Instance?
	return harness.viewRoot:FindFirstChild("Stands")
end

local function standOf(panel: string): Instance
	local found = folder()
	local stand = found and found:FindFirstChild(`{panel}Stand`)
	return assert(stand, `expected the stand of {panel}`)
end

-- Puts the player in the circle of `panel` of plot 1 and lets the time to open pass.
local function stopAt(panel: PanelName)
	local spot = assert(StandRules.spot(1, panel), "expected a stand")
	harness.ownPosition = Vector3.new(spot.center.x, 3, spot.center.z)
	ClientHarness.advance(harness, 0)
	ClientHarness.advance(harness, Config.OpenSeconds)
end

local function walkOff()
	harness.ownPosition = Steps.home
	ClientHarness.advance(harness, 0.1)
end

describe("Stands on the plot", function()
	it("puts the four on the player's plot, moves with it and goes away without one", function()
		expect(folder()).toBeNil()
		Steps.push(harness, { plot = 1 })
		expect(#assert(folder(), "expected the stands"):GetChildren()).toBe(4)
		local first = (standOf("Pen"):FindFirstChild("Circle") :: BasePart).Position

		Steps.push(harness, { plot = 3 })
		local moved = (standOf("Pen"):FindFirstChild("Circle") :: BasePart).Position
		local spot = assert(StandRules.spot(3, "Pen"), "expected a stand")
		expect(moved.X).toBeCloseTo(spot.center.x, 3)
		expect(moved.X).never.toBeCloseTo(first.X, 1)

		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({ values = {}, cleared = { "plot" } })
		expect(folder()).toBeNil()
	end)

	it("bumps into nobody and stops no ray", function()
		Steps.push(harness, { plot = 1 })
		local count = 0
		for _, piece in (folder() :: Instance):GetDescendants() do
			if piece:IsA("BasePart") then
				count += 1
				expect(piece.CanCollide or piece.CanTouch or piece.CanQuery).toBe(false)
				expect(piece.Anchored).toBe(true)
			end
		end
		expect(count).toBeGreaterThan(4)
	end)
end)

describe("The windows of the stands", function()
	for _, panel in { "Upgrades", "Rebirth", "Pen", "Biomes" } :: { PanelName } do
		it(`opens {panel} for who stops in its circle and closes it when they leave`, function()
			Steps.push(harness, { plot = 1 })
			stopAt(panel)
			expect(ctx.PanelControls.current()).toBe(panel)

			walkOff()
			expect(ctx.PanelControls.current()).toBeNil()
		end)
	end

	it("does not come back for who closed it", function()
		Steps.push(harness, { plot = 1 })
		stopAt("Pen")
		ctx.PanelControls.close()
		ClientHarness.advance(harness, 5)
		expect(ctx.PanelControls.current()).toBeNil()

		walkOff()
		stopAt("Pen")
		expect(ctx.PanelControls.current()).toBe("Pen")
	end)
end)

describe("How the stands look", function()
	it("floats an icon that stops growing before it fills the screen", function()
		Steps.push(harness, { plot = 1 })
		local floating = standOf("Upgrades"):FindFirstChild("Floating", true)
		assert(floating and floating:IsA("BillboardGui"), "expected the icon over the sign")
		local sign = floating.Parent
		assert(sign and sign:IsA("BasePart"), "expected the sign under the icon")
		for _, studs in { 3, 8, 20, 60 } do
			local over = Vector3.new(0, floating.StudsOffsetWorldSpace.Y, studs)
			harness.here = sign.Position + over
			ClientHarness.advance(harness, 0)
			-- What a screen 1080 px high shows from there, in px.
			local seen = 2 * studs * math.tan(math.rad(70 / 2))
			expect(floating.Size.Y.Scale / seen * 1080).toBeLessThanOrEqual(100)
		end
	end)

	it("says what each is from behind too", function()
		Steps.push(harness, { plot = 1 })
		-- The title of each is the name of its panel.
		for _, panel in { "Upgrades", "Rebirth", "Pen", "Biomes" } do
			local back = standOf(panel):FindFirstChild("BackSign", true)
			assert(back and back:IsA("SurfaceGui"), `expected the back of {panel}`)
			expect(back.Face).toBe(Enum.NormalId.Back)
			expect(Probe.shows(back, panel)).toBe(true)
		end
	end)
end)

describe("Who the stands open nothing for", function()
	it("opens nothing for who carries, pulls the cart or trains", function()
		local training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 }
		local cart = Steps.trip(1).cart
		for name, values in
			{
				carries = Steps.trip(1),
				pulls = { plot = 1, cart = cart },
				trains = { plot = 1, training = training },
			} :: { [string]: { [string]: unknown } }
		do
			Steps.push(harness, values)
			stopAt("Upgrades")
			expect(`{name} {ctx.PanelControls.current()}`).toBe(`{name} nil`)
			walkOff()
			local listener = assert(harness.stateListener, "expected ClientState to be listening")
			listener({ values = {}, cleared = { "trip", "cart", "training" } })
		end
	end)

	it("calls nobody over who is training", function()
		Steps.push(harness, { plot = 1 })
		ClientHarness.advance(harness, 0)
		local floating = standOf("Pen"):FindFirstChild("Floating", true)
		assert(floating and floating:IsA("BillboardGui"), "expected the icon over the sign")
		local before = floating.Enabled
		local training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 }
		Steps.push(harness, { training = training })
		ClientHarness.advance(harness, 0)

		expect({ before, floating.Enabled }).toEqual({ true, false })
	end)

	it("opens nothing while a beast waits for room in a full pen", function()
		Steps.push(harness, { plot = 1, fullPen = { species = "meadow_common" } })
		ctx.PanelControls.close()
		stopAt("Pen")
		expect(ctx.PanelControls.current()).toBeNil()
	end)

	it("opens nothing on the plot of another player", function()
		Steps.push(harness, { plot = 2 })
		stopAt("Pen")
		expect(ctx.PanelControls.current()).toBeNil()
	end)
end)

describe("What the signs say", function()
	it("says what comes next and what it costs", function()
		Steps.push(harness, {
			plot = 1,
			coins = 150,
			speed = 0,
			rebirths = 1,
			carts = 0,
			biomes = { "Meadow", "Swamp" },
			pen = Steps.pen(6),
			penCapacity = 15,
			upgrades = { Pen = 1, Feeder = 1, CalmKit = 0, SoftGrip = 1, Cage = 0, Suspension = 0 },
		})

		expect(Probe.texts(standOf("Upgrades"))).toEqual(
			expect.arrayContaining({ "Upgrades", "Calm Kit", "Lv 0 → 1", "150" })
		)
		expect(Probe.texts(standOf("Rebirth"))).toEqual(
			expect.arrayContaining({ "Rebirth", "Treadmill", "Lv 1 → 2", "9,000", "150K" })
		)
		expect(Probe.texts(standOf("Pen"))).toEqual(
			expect.arrayContaining({ "Pen", "6/15 beasts", "15 → 20 spaces", "1,200" })
		)
		expect(Probe.texts(standOf("Biomes"))).toEqual(
			expect.arrayContaining({ "Biomes", "Canyon", "Next biome", "750K" })
		)
	end)

	it("counts a cart the server tells of after the rebirth", function()
		local levels = { Pen = 4, Feeder = 5, CalmKit = 3, SoftGrip = 5, Cage = 0, Suspension = 0 }
		Steps.push(harness, { plot = 1, rebirths = 2, carts = 0, upgrades = levels })
		expect(Probe.texts(standOf("Upgrades"))).toEqual(expect.arrayContaining({ "MAX" }))

		Steps.push(harness, { carts = 1 })
		task.wait()
		expect(Probe.texts(standOf("Upgrades"))).toEqual(
			expect.arrayContaining({ "Suspension", "Lv 0 → 1" })
		)
	end)
end)

describe("The signs with nothing or something to buy", function()
	it("asks for nothing once everything is bought", function()
		Steps.push(harness, {
			plot = 1,
			rebirths = 10,
			carts = 5,
			biomes = { "Meadow", "Swamp", "Canyon", "Frost", "Volcano" },
			upgrades = { Pen = 4, Feeder = 5, CalmKit = 3, SoftGrip = 5, Cage = 5, Suspension = 5 },
		})

		for _, panel in { "Upgrades", "Rebirth", "Pen" } do
			expect(Probe.texts(standOf(panel))).toEqual(expect.arrayContaining({ "MAX" }))
		end
		expect(Probe.texts(standOf("Biomes"))).toEqual(expect.arrayContaining({ "All open!" }))
	end)

	it("calls to what the player can pay, and to the upgrades of the tutorial", function()
		local Motion = require(StarterPlayer.StarterPlayerScripts.Client.UI.Motion)
		Steps.push(harness, { plot = 1, coins = 0 })
		local poor = Motion.activeCount()
		Steps.push(harness, { coins = 100 })
		-- The Feeder, and nothing else.
		expect(Motion.activeCount()).toBe(poor + 1)

		Steps.push(harness, { tutorial = { step = 6, goal = "upgrade" } })
		expect(Motion.activeCount()).toBe(poor + 2)
	end)
end)

describe("The signs of the stands between the camera and the player", function()
	-- How see-through the board of `panel` is for who stands in front of it, with the camera `back` studs behind it.
	local function seenThrough(panel: string, back: number): number
		local sign = standOf(panel)
		local board = assert(sign:FindFirstChild("Board"), "expected the board") :: BasePart
		-- It looks towards its -Z.
		local foot = board.CFrame * CFrame.new(0, -board.Position.Y, 0)
		harness.ownPosition = (foot * CFrame.new(0, 3, -6)).Position
		harness.here = (foot * CFrame.new(0, 8, back)).Position
		for _ = 1, 10 do
			ClientHarness.advance(harness, 0.1)
		end
		return board.LocalTransparencyModifier
	end

	it(
		"let them be seen from right behind any of them, and it alone, and are whole after it",
		function()
			Steps.push(harness, { plot = 1 })
			for _, panel in { "Upgrades", "Rebirth", "Pen", "Biomes" } do
				expect(seenThrough(panel, 7)).toBeGreaterThan(0.5)
				-- Its circle, on the ground, stays there for who stands in it.
				local circle = standOf(panel):FindFirstChild("Circle") :: BasePart
				expect(circle.LocalTransparencyModifier).toBe(0)
				expect((circle:FindFirstChildWhichIsA("SurfaceGui") :: SurfaceGui).Enabled).toBe(
					true
				)
				local others = 0
				for _, piece in (folder() :: Instance):GetDescendants() do
					if piece:IsA("BasePart") and piece.LocalTransparencyModifier > 0 then
						others += if piece:IsDescendantOf(standOf(panel)) then 0 else 1
					end
				end
				expect(others).toBe(0)
				expect(seenThrough(panel, -18)).toBe(0)
			end
		end
	)
end)
