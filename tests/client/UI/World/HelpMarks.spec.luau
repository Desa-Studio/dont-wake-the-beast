--!strict
-- Tests for HelpMarks: over whom the player sees Help!, from afar, and when nobody has it (spec 009, B).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local HelpConfig = require(ReplicatedStorage.Shared.Config.Help)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local ANA, BEN, CAM = 8000000002, 8000000003, 8000000004
-- In the field of Meadow, and in that of Swamp, which the player of these tests has not opened.
local MEADOW, SWAMP = Vector3.new(0, 3, -200), Vector3.new(0, 3, -500)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	stage = Stage.mount()
	harness.guiRoot = stage
	harness.here, harness.ownPosition = MEADOW, MEADOW
	ctx = ClientHarness.boot(harness)
	screen = require(UI.World.HelpMarks).build(stage, ctx)
	ShopSteps.pushRaw(harness, { calmCharges = 2, biomes = { "Meadow" } })
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- The player `userId`, at `place`, carries a beast in `mood`.
local function carrier(userId: number, place: Vector3, mood: string): (Model, BasePart)
	local model = ClientHarness.beast(harness, "Carried", place - harness.here)
	model:SetAttribute("Carrier", userId)
	model:SetAttribute("Mood", mood)
	return model, ClientHarness.character(harness, userId, place)
end

-- What has a mark now, after a look.
local function marked(): { Instance }
	ClientHarness.check(harness)
	local found = {}
	local holder =
		assert(stage:FindFirstChild("HelpMarkHolder"), "expected the holder of the marks")
	for _, mark in holder:GetChildren() do
		if mark:IsA("BillboardGui") and mark.Enabled and mark.Adornee then
			table.insert(found, mark.Adornee)
		end
	end
	return found
end

describe("HelpMarks", function()
	it("is over a player whose beast is restless, from afar", function()
		local _, root =
			carrier(ANA, MEADOW + Vector3.new(HelpConfig.SeeStuds - 5, 0, 0), "Restless")
		expect(marked()).toEqual({ root })
	end)

	it("is over one whose beast woke up in the cart, once for all of them", function()
		local first, root = carrier(ANA, MEADOW + Vector3.new(30, 0, 0), "Awake")
		first:SetAttribute("CartSlot", 1)
		local second = ClientHarness.beast(harness, "Carried", Vector3.new(30, 0, 0))
		second:SetAttribute("Carrier", ANA)
		second:SetAttribute("Mood", "Restless")
		expect(marked()).toEqual({ root })
	end)

	it("is over nobody whose beast sleeps well, nor too far, nor over the player", function()
		carrier(ANA, MEADOW + Vector3.new(20, 0, 0), "Asleep")
		carrier(BEN, MEADOW + Vector3.new(HelpConfig.SeeStuds + 5, 0, 0), "Restless")
		carrier(ctx.deps.userId or 0, MEADOW, "Restless")
		-- In the arms it only waits for a Second Chance: no Calm helps it.
		carrier(CAM, MEADOW + Vector3.new(-20, 0, 0), "Awake")
		expect(marked()).toEqual({})
	end)
end)

describe("HelpMarks as things change", function()
	it(
		"tells that somebody calls while there is a mark, and not once the screen is gone",
		function()
			local HelpCalls = require(UI.World.HelpCalls)
			local model = carrier(ANA, MEADOW + Vector3.new(20, 0, 0), "Restless")
			marked()
			expect(HelpCalls.isCalled()).toBe(true)
			model:SetAttribute("Mood", "Asleep")
			marked()
			expect(HelpCalls.isCalled()).toBe(false)

			model:SetAttribute("Mood", "Restless")
			marked()
			screen.destroy()
			expect(HelpCalls.isCalled()).toBe(false)
		end
	)

	it("goes when the beast sleeps again, and comes back over another", function()
		local model = carrier(ANA, MEADOW + Vector3.new(20, 0, 0), "Restless")
		expect(#marked()).toBe(1)
		model:SetAttribute("Mood", "Asleep")
		expect(marked()).toEqual({})
		local _, root = carrier(BEN, MEADOW + Vector3.new(-20, 0, 0), "Restless")
		expect(marked()).toEqual({ root })
	end)
end)

describe("HelpMarks with more than one in need", function()
	it("is over the nearest alone, and stays there while it is about as near", function()
		local _, far = carrier(ANA, MEADOW + Vector3.new(60, 0, 0), "Restless")
		expect(marked()).toEqual({ far })
		local _, near = carrier(BEN, MEADOW + Vector3.new(-40, 0, 0), "Restless")
		expect(marked()).toEqual({ near })
		far.CFrame = CFrame.new(MEADOW + Vector3.new(39.5, 0, 0))
		expect(marked()).toEqual({ near })
		far.CFrame = CFrame.new(MEADOW + Vector3.new(20, 0, 0))
		expect(marked()).toEqual({ far })
	end)

	it("goes from one to the next, and leaves nothing behind", function()
		for index = 1, 5 do
			local model = carrier(ANA + index, MEADOW + Vector3.new(20, 0, 0), "Restless")
			expect(#marked()).toBe(1)
			model:SetAttribute("Mood", "Asleep")
			expect(marked()).toEqual({})
		end
		local holder = assert(stage:FindFirstChild("HelpMarkHolder"), "expected the holder")
		expect(#holder:GetChildren()).toBe(1)
	end)

	it("is over nobody in a biome the player has not opened", function()
		harness.ownPosition = SWAMP + Vector3.new(0, 0, 60)
		carrier(ANA, SWAMP, "Restless")
		expect(marked()).toEqual({})
		ShopSteps.pushRaw(harness, { biomes = { "Meadow", "Swamp" } })
		expect(#marked()).toBe(1)
	end)
end)

describe("HelpMarks at the edge of a panel", function()
	it("goes once under it, and comes back once it is clear for a while", function()
		local panel = Instance.new("Frame")
		panel.Position, panel.Size = UDim2.fromOffset(200, 0), UDim2.fromOffset(200, 400)
		panel.Parent = stage
		local x = 0
		harness.toScreen = function(_point: Vector3): Vector2?
			return Vector2.new(x, 100)
		end
		carrier(ANA, MEADOW + Vector3.new(20, 0, 0), "Restless")
		expect(#marked()).toBe(1)
		local seen = {}
		-- Under its edge and 40 px away from it, by turns, as who runs beside it.
		for look = 1, 8 do
			x = if look % 2 == 1 then 130 else 70
			table.insert(seen, #marked())
		end
		expect(seen).toEqual({ 0, 0, 0, 0, 0, 0, 0, 0 })
		x = 0
		for _ = 1, 4 do
			marked()
		end
		expect(#marked()).toBe(1)
	end)
end)

describe("HelpMarks and who has to wait to help somebody", function()
	it("is not over that one, and is over the next", function()
		local _, near = carrier(ANA, MEADOW + Vector3.new(20, 0, 0), "Restless")
		local _, far = carrier(BEN, MEADOW + Vector3.new(-60, 0, 0), "Restless")
		expect(marked()).toEqual({ near })
		local pauses = { { userId = ANA, at = harness.clock:now() + 28 } }
		ShopSteps.pushRaw(harness, { helpPauses = pauses })
		expect(marked()).toEqual({ far })
	end)
end)

describe("HelpMarks and who cannot help", function()
	beforeEach(function()
		carrier(ANA, MEADOW + Vector3.new(20, 0, 0), "Restless")
		expect(#marked()).toBe(1)
	end)

	it("shows nothing without a Calm, until the next help that takes none", function()
		ShopSteps.pushRaw(harness, { calmCharges = 0, freeHelp = harness.clock:now() + 10 })
		expect(marked()).toEqual({})
		harness.clock:advance(11)
		expect(#marked()).toBe(1)
	end)

	it("shows nothing to who carries a beast of their own", function()
		local bar = { id = "b1", species = "meadow_common", value = 100, at = 1000, rate = 2 }
		ShopSteps.pushRaw(harness, { trip = { bar } })
		expect(marked()).toEqual({})
	end)

	it("shows nothing on the first trip of a new player", function()
		ShopSteps.pushRaw(harness, { tutorial = { step = 1, goal = "capture" } })
		expect(marked()).toEqual({})
	end)
end)
