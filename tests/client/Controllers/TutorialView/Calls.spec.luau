--!strict
-- Tests for Calls (spec 012, BK): the arrow that comes by itself is that of the goal the line asks for, and nobody else
-- has one meanwhile.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BiomePrices = require(ReplicatedStorage.Shared.Config.BiomePrices)
local Config = require(ReplicatedStorage.Shared.Config.Peddler)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local GiantSteps = require(ReplicatedStorage.Tests.client.GiantSteps)
local PeddlerScene = require(ReplicatedStorage.Tests.client.PeddlerScene)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local PLOT = 1
local MEADOW = -WorldLayout.biome("Meadow").start
local PLAZA = Vector3.new(0, 3, MEADOW + 40)
local BEAST = table.freeze({ x = 30, z = MEADOW - 60 })
local SPEED, UPGRADES = ShopSteps.before("speed300"), ShopSteps.before("upgrades3")
local SAM = Config.At + Config.Circle

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	harness.ownPosition = PLAZA
	ShopSteps.pushRaw(harness, { plot = PLOT, biomes = { "Meadow" }, coins = 0, speed = 200 })
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Lets `seconds` go by, in steps as long as a look of the arrow.
local function wait(seconds: number)
	for _ = 1, math.ceil(seconds * 2) do
		harness.frame:Fire(0.5)
	end
end

-- A quarter more: the treadmill is at half a stud.
local function ground(at: WorldLayout.Point): string
	return `{math.round(at.x + 0.25)}, {math.round(at.z + 0.25)}`
end

-- The ground that the arrow is over, in whole studs; "none" without one.
local function leadsTo(): string
	wait(1)
	local arrow = harness.viewRoot:FindFirstChild("TutorialArrow", true) :: Model?
	if arrow == nil then
		return "none"
	end
	-- It glides there.
	wait(5)
	local at = arrow:GetPivot().Position
	return ground({ x = at.X, z = at.Z })
end

local function stand(panel: "Upgrades" | "Rebirth"): string
	return ground(assert(StandRules.spot(PLOT, panel), "expected the stand").center)
end

local TREADMILL = ground(WorldLayout.plot(PLOT).treadmill)
local PEDDLER = ground({ x = SAM.X, z = SAM.Y })

-- What the server says of who did the goals `done` of those beside the list.
local function tally(done: { string }): unknown
	local big = {}
	for _, id in done do
		big[id] = true
	end
	return { big = big, giant = false, errands = 0, count = 0 }
end

-- Sam sells, to a player who never bought from him.
local function openPeddler()
	local moment = PeddlerScene.moment(harness)
	PeddlerScene.goTo(harness, moment.opensAt + 1)
	ShopSteps.pushRaw(harness, {
		peddler = { visit = moment.visit, offers = PeddlerScene.offers, isNew = true },
	})
end

local FIRST_TRIPS = tally({ "nap", "rare1", "epic1" })

describe("The arrow that comes by itself, with Sam in the plaza", function()
	beforeEach(openPeddler)

	it("leads to the treadmill for a goal of Speed", function()
		ShopSteps.pushRaw(harness, { goals = SPEED, goalTally = FIRST_TRIPS })
		expect(leadsTo()).toBe(TREADMILL)
		-- For as long as it takes a new player.
		wait(200)
		expect(leadsTo()).toBe(TREADMILL)
	end)

	it("leads to the beast for a trip", function()
		ShopSteps.pushRaw(harness, { goals = UPGRADES, goalBeast = BEAST })
		expect(leadsTo()).toBe(ground(BEAST))
	end)

	it("leads to the upgrades with the coins for one, and only without them to Sam", function()
		ShopSteps.pushRaw(harness, { goals = UPGRADES, goalTally = FIRST_TRIPS, coins = 900 })
		expect(leadsTo()).toBe(stand("Upgrades"))
		ShopSteps.pushRaw(harness, { coins = 10 })
		expect(leadsTo()).toBe(PEDDLER)
	end)

	it("leads nowhere while the coins of a goal wait on the line", function()
		ShopSteps.pushRaw(harness, { goals = SPEED, goalTally = FIRST_TRIPS, speed = 300 })
		expect(leadsTo()).toBe("none")
	end)

	it("leads to the rebirth of who can do it, as the line says", function()
		local step = assert(RebirthRules.next(0), "expected a rebirth")
		ShopSteps.pushRaw(harness, { goals = UPGRADES, goalTally = FIRST_TRIPS })
		ShopSteps.pushRaw(harness, { speed = step.Speed, coins = step.Coins })
		expect(leadsTo()).toBe(stand("Rebirth"))
	end)
end)

describe("The arrow of the goal and what else calls", function()
	it("goes before a giant that wakes up, which has its bar", function()
		harness.ownPosition = GiantSteps.light() + Vector3.new(40, 0, 60)
		ShopSteps.pushRaw(harness, { goals = SPEED, goalTally = FIRST_TRIPS })
		GiantSteps.push(harness)
		expect(leadsTo()).toBe(TREADMILL)
	end)

	it("gives way to what the player asks for", function()
		ShopSteps.pushRaw(harness, { goals = SPEED, goalTally = FIRST_TRIPS })
		wait(1)
		ctx.TutorialView.leadTo("Upgrades")
		expect(leadsTo()).toBe(stand("Upgrades"))
	end)

	it("leaves who looks for any beast in the biome to the pin of the screen", function()
		harness.ownPosition = Vector3.new(0, 3, MEADOW - 200)
		ShopSteps.pushRaw(harness, { goals = ShopSteps.before("beasts8"), pen = {} })
		ShopSteps.pushRaw(harness, { goalTally = FIRST_TRIPS })
		expect(assert(ctx.GoalControls.view(), "expected a goal").goal.Place).toBe("Beast")
		expect(leadsTo()).toBe("none")
	end)
end)

describe("The arrow of the goal and what the line says first", function()
	local GOLDEN = table.freeze({ x = -40, z = MEADOW - 90 })

	it(
		"goes to the golden one that still waits when any beast will do, and not for a trip",
		function()
			ShopSteps.pushRaw(harness, { goals = 0, golden = GOLDEN, goalBeast = BEAST })
			expect(leadsTo()).toBe(ground(GOLDEN))
			ShopSteps.pushRaw(harness, { goals = UPGRADES })
			expect(leadsTo()).toBe(ground(BEAST))
		end
	)

	it("does not go to a biome that costs more than the player has", function()
		local step = assert(RebirthRules.next(0), "expected a rebirth")
		local price = BiomePrices.Swamp
		openPeddler()
		ShopSteps.pushRaw(harness, { goals = UPGRADES, goalTally = FIRST_TRIPS })
		ShopSteps.pushRaw(harness, { speed = step.Speed, coins = math.floor(price * 0.9) })
		expect(assert(ctx.GoalControls.biomeFirst(), "expected a biome").goal.Id).toBe("swamp")
		expect(ctx.GoalControls.sends()).toBeNil()
		ShopSteps.pushRaw(harness, { coins = price })
		expect(assert(ctx.GoalControls.sends(), "expected a place").place).toBe("Biomes")
	end)

	it("has nobody else in its place while the coins of who was away wait", function()
		openPeddler()
		jest.spyOn(ctx.GoalControls, "prize").mockReturnValue(395000)
		ShopSteps.pushRaw(harness, { goals = SPEED, goalTally = FIRST_TRIPS })
		wait(70)
		expect(leadsTo()).toBe("none")
	end)

	it("goes to the one of the kind that is asked for, in sight of who looks for it", function()
		harness.ownPosition = Vector3.new(0, 3, MEADOW - 200)
		local epic = ClientHarness.beast(
			harness,
			"Sleeping",
			Vector3.new(20, 2, MEADOW - 350) - harness.here
		)
		epic:SetAttribute("Species", "meadow_epic")
		task.wait()
		ShopSteps.pushRaw(harness, { goals = UPGRADES, speed = 5000 })
		expect(leadsTo()).toBe(ground({ x = 20, z = MEADOW - 350 }))
	end)
end)

describe("The arrow of the goal for who did a rebirth", function()
	beforeEach(function()
		local goals = ShopSteps.before("speed800")
		ShopSteps.pushRaw(harness, { goals = goals, rebirths = 1, goalTally = FIRST_TRIPS })
	end)

	it("shows for a minute, and leaves nobody else in its place", function()
		openPeddler()
		expect(leadsTo()).toBe(TREADMILL)
		wait(60)
		expect(leadsTo()).toBe("none")
	end)

	it("takes nobody out of a biome", function()
		harness.ownPosition = Vector3.new(0, 3, MEADOW - 60)
		expect(leadsTo()).toBe("none")
	end)
end)
