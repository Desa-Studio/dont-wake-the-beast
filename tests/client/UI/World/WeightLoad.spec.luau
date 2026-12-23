--!strict
-- Tests for WeightIndicator with what the player already carries: its marks count it, and there is none
-- for a player with no room (decision D124).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local WeightSteps = require(ReplicatedStorage.Tests.client.UI.World.WeightSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
-- Canyon, but outside its strip, far from the beasts of the game's own server.
local CANYON = Vector3.new(300, 3, -900)
local LEVELS = { Pen = 4, Feeder = 5, CalmKit = 3, SoftGrip = 5, Cage = 5, Suspension = 5 }

local harness: ClientHarness.Harness
local stage: ScreenGui
local screen: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	stage = Stage.mount()
	harness.guiRoot = stage
	screen = require(UI.World.WeightIndicator).build(stage, ClientHarness.boot(harness))
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- A sleeping beast of `species` beside the camera.
local function sleeper(species: string)
	ClientHarness.beast(harness, "Sleeping", Vector3.zero):SetAttribute("Species", species)
end

local function marks(): { [string]: string }
	return WeightSteps.marks(stage)
end

-- A player of plot 4 in Canyon with the third cart out, with `values` on top.
local function setOut(values: { [string]: unknown })
	harness.here, harness.ownPosition = CANYON, CANYON
	local cage = { value = 325, at = 1000, rate = 0 }
	local all: { [string]: unknown } = {
		plot = 4,
		speed = 12600,
		upgrades = LEVELS,
		calmCharges = 5,
		cart = { index = 3, slots = 4, mode = "out", cage = cage, cageMax = 325 },
	}
	for name, value in values do
		all[name] = value
	end
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = all, cleared = {} })
end

-- The bars of `count` beasts of `species` and `size` the local player carries, at `sleep`.
local function carrying(count: number, species: string, sleep: number, size: string?): unknown
	local bars = {}
	for index = 1, count do
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(30, 0, 0))
		model:SetAttribute("Species", species)
		model:SetAttribute("Size", size)
		model:SetAttribute("Carrier", harness.userId)
		local id = model:GetAttribute("BeastId")
		bars[index] = { id = id, species = species, value = sleep, at = 1000, rate = 0 }
	end
	return bars
end

describe("WeightIndicator and the load", function()
	it("stops saying Easy of the one that would break the cart", function()
		setOut({})
		sleeper("canyon_rare")
		ClientHarness.check(harness)
		expect(marks()).toEqual({ canyon_rare = "Easy/Reach" })

		setOut({ trip = carrying(3, "canyon_rare", 60) })
		ClientHarness.check(harness)
		expect(marks()).toEqual({ canyon_rare = "Too heavy/Heavy" })
	end)
end)

describe("WeightIndicator for a player with no room", function()
	it("shows nothing to a player whose cart is full", function()
		setOut({ trip = carrying(3, "canyon_common", 90) })
		sleeper("canyon_common")
		ClientHarness.check(harness)
		expect(marks()).toEqual({ canyon_common = "Easy/Reach" })

		setOut({ trip = carrying(4, "canyon_common", 90) })
		ClientHarness.check(harness)
		expect(marks()).toEqual({})
	end)

	it("shows nothing to a player with one in the arms and the cart parked", function()
		local cage = { value = 325, at = 1000, rate = 0 }
		local parked = { index = 3, slots = 4, mode = "parked", cage = cage, cageMax = 325 }
		setOut({ cart = parked })
		sleeper("canyon_common")
		ClientHarness.check(harness)
		expect(marks()).toEqual({ canyon_common = "Easy/Reach" })

		setOut({ cart = parked, trip = carrying(1, "canyon_common", 90) })
		ClientHarness.check(harness)
		expect(marks()).toEqual({})
	end)
end)

describe("WeightIndicator and each beast of the load", function()
	it("counts the size of what the player carries", function()
		setOut({})
		sleeper("canyon_common")
		setOut({ trip = carrying(3, "canyon_rare", 90, "Small") })
		ClientHarness.check(harness)
		expect(marks()).toEqual({ canyon_common = "Easy/Reach" })

		for _, model in harness.serverRoot:GetChildren() do
			if model:GetAttribute("State") == "Carried" then
				model:SetAttribute("Size", "Large")
			end
		end
		ClientHarness.check(harness)
		expect(marks()).toEqual({ canyon_common = "Risky/Tight" })
	end)

	it("counts the bars as they are now and the Calms that are left", function()
		setOut({})
		sleeper("canyon_common")
		setOut({ trip = carrying(3, "canyon_common", 25) })
		ClientHarness.check(harness)
		expect(marks()).toEqual({ canyon_common = "Risky/Tight" })

		setOut({ calmCharges = 9 })
		ClientHarness.check(harness)
		expect(marks()).toEqual({ canyon_common = "Easy/Reach" })
	end)
end)
