--!strict
-- Tests for GoalControls/Homeward: the goals that send the player for a beast ask only for one they get home doing
-- what the screen says, and do not come and go on the way (spec 012, AY).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local LISTED = #Goals.List
-- Only the Calm Kit, whole.
local KIT = { Pen = 0, Feeder = 0, CalmKit = 3, SoftGrip = 0, Cage = 0, Suspension = 0 }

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

local function push(values: { [string]: unknown }, cleared: { string }?)
	ShopSteps.pushRaw(harness, values, cleared)
end

-- Every big goal done but those of `left`, and an errand, the `errands` + 1, with `count` of what it asks.
local function tally(errands: number, count: number, left: { string }?): unknown
	local big = {}
	for _, goal in Goals.Big do
		if not (left and table.find(left, goal.Id)) then
			big[goal.Id] = true
		end
	end
	return { big = big, giant = false, errands = errands, count = count }
end

-- The goal in course as "<Id> <have>/<need> <met or not>".
local function shown(): string
	local view = assert(ctx.GoalControls.view(), "expected a goal")
	return `{view.goal.Id} {view.have}/{view.need} {view.isMet}`
end

describe("GoalControls and the first beast of a biome", function()
	it("asks for it once the player gets it home, also with the Calms they have", function()
		push({
			plot = 4,
			goals = LISTED,
			goalTally = tally(0, 0, { "canyonBeast" }),
			biomes = { "Meadow", "Swamp", "Canyon" },
			speed = 2500,
			calmCharges = 0,
		})
		expect(shown()).toBe("home5 0/5 false")

		push({ calmCharges = 5 })
		expect(shown()).toBe("canyonBeast 0/1 false")
	end)
end)

describe("GoalControls and a Legendary that sleeps", function()
	it("proposes it only to who may go there and can get it home", function()
		push({
			plot = 4,
			goals = LISTED,
			goalTally = tally(0, 0, { "legendary" }),
			biomes = { "Meadow" },
			speed = 0,
			calmCharges = 5,
			legendary = { species = "meadow_legendary", biome = "Meadow" },
		})
		expect(shown()).toBe("home5 0/5 false")

		push({ speed = 50000 })
		expect(shown()).toBe("legendary 0/1 false")

		push({ legendary = { species = "swamp_legendary", biome = "Swamp" } })
		expect(shown()).toBe("home5 0/5 false")
		push({ biomes = { "Meadow", "Swamp" } })
		expect(shown()).toBe("legendary 0/1 false")
		push({}, { "legendary" })
		expect(shown()).toBe("home5 0/5 false")
	end)
end)

-- Has a player with `speed`, every Calm of the best kit and that goal left.
local function play(speed: number)
	push({
		plot = 4,
		goals = LISTED,
		goalTally = tally(0, 0, { "legendary" }),
		biomes = { "Meadow" },
		speed = speed,
		upgrades = KIT,
		calmCharges = 5,
		legendary = { species = "meadow_legendary", biome = "Meadow" },
	})
end

describe("GoalControls and a Legendary that takes the Calms", function()
	it(
		"proposes it to who gets there doing what the screen says, not to who may lose it",
		function()
			local seen: { [number]: string } = {}
			for _, speed in { 110, 150, 300, 500, 999 } do
				play(speed)
				seen[speed] = shown()
			end
			local errand, legendary = "home5 0/5 false", "legendary 0/1 false"
			expect(seen).toEqual({
				[110] = errand,
				[150] = errand,
				[300] = legendary,
				[500] = legendary,
				[999] = legendary,
			})
		end
	)

	it("goes on while the player brings another one home and calms it", function()
		play(999)
		local bar = { id = "b1", species = "meadow_rare", value = 60, at = 1000, rate = 1 }
		push({ cargo = { "b1" }, trip = { bar } })
		for charges = 4, 0, -1 do
			push({ calmCharges = charges })
			expect(shown()).toBe("legendary 0/1 false")
		end
		-- The delivery zone takes the beast and fills the Calms.
		push({ cargo = {}, trip = {}, calmCharges = 5 })
		expect(shown()).toBe("legendary 0/1 false")
	end)

	it("waits for the Calms of who goes for it without them", function()
		play(999)
		push({ calmCharges = 0 })
		expect(shown()).toBe("home5 0/5 false")
		push({ calmCharges = 5 })
		expect(shown()).toBe("legendary 0/1 false")
	end)
end)

describe("GoalControls and what the player can get home", function()
	it("asks for a beast of Frost once the Speed that a rebirth took is back", function()
		push({
			plot = 4,
			goals = LISTED,
			goalTally = tally(0, 0, { "frostBeast" }),
			biomes = { "Meadow", "Swamp", "Canyon", "Frost" },
			speed = 0,
			calmCharges = 5,
		})
		expect(shown()).toBe("home5 0/5 false")

		push({ speed = 50000 })
		expect(shown()).toBe("frostBeast 0/1 false")
	end)

	it("says that it changed when the cart, the Calm or the plot do", function()
		push({ plot = 4, goals = LISTED, goalTally = tally(0, 0) })
		local cage = { value = 100, at = 1000, rate = 0 }
		local news: { { [string]: unknown } } = {
			{ cart = { index = 1, slots = 2, mode = "out", cage = cage, cageMax = 100 } },
			{ calmCharges = 1 },
			{ plot = 5 },
		}
		for _, values in news do
			local changes = 0
			local listening = ctx.GoalControls.Changed:Connect(function()
				changes += 1
			end)
			push(values)
			listening:Disconnect()
			expect({ values, changes > 0 }).toEqual({ values, true })
		end
	end)
end)

describe("GoalControls and where the Legendary sleeps", function()
	-- From the plot at one end, with the Speed that is enough for the near corner and not for the far one.
	local function sleepsAt(x: number, z: number)
		play(300)
		local legendary = { species = "meadow_legendary", biome = "Meadow", at = { x = x, z = z } }
		push({ plot = 1, legendary = legendary })
	end

	it("proposes the one the arrow would lead to, and no other", function()
		sleepsAt(-70, -402)
		expect(shown()).toBe("legendary 0/1 false")
		sleepsAt(70, -446)
		expect(shown()).toBe("home5 0/5 false")
	end)

	it("leads there while it is too far to be on this client", function()
		harness.ownPosition = Vector3.new(0, 3, -100)
		sleepsAt(-70, -402)
		ctx.GoalControls.lead()
		for _ = 1, 120 do
			harness.frame:Fire(1 / 60)
		end
		local arrow = harness.viewRoot:FindFirstChild("TutorialArrow", true)
		assert(arrow and arrow:IsA("Model"), "expected the arrow")
		expect(math.round(arrow:GetPivot().Position.X)).toBe(-70)
		expect(math.round(arrow:GetPivot().Position.Z)).toBe(-402)
	end)
end)
