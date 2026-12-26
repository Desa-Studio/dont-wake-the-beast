--!strict
-- Tests for CatchTag: what the player has just taken and what it makes, over it for a moment, and only New! for a
-- species they never brought home (spec 012, BG).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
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
local EPIC, RARE = "meadow_epic", "meadow_rare"
local KNOWN = { [EPIC] = { Normal = true }, [RARE] = { Normal = true } }

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local hud: Frame
local Theme: any
local screen: ClientContext.ScreenHandle
-- Where on the screen the game has what the player carries, or nil while the camera looks elsewhere: a stud up is
-- 40 px up.
local seenAt: Vector2?

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	stage = Stage.mount()
	hud = Instance.new("Frame")
	hud.BackgroundTransparency = 1
	hud.Size = UDim2.fromOffset(1280, 720)
	hud.Parent = stage
	seenAt = Vector2.new(640, 400)
	harness.guiRoot = stage
	harness.toScreen = function(point: Vector3): Vector2?
		local at = seenAt
		return if at then at - Vector2.new(0, 40 * (point.Y - harness.here.Y)) else nil
	end
	ctx = ClientHarness.boot(harness)
	Theme = require(UI.Theme)
	ClientHarness.character(harness, harness.userId, harness.here)
	screen = require(UI.World.CatchTag).build(hud, ctx)
	ShopSteps.pushRaw(harness, { pen = {}, collection = { obtained = KNOWN, claimed = {} } })
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- The model of a beast that the player has just taken, with what it is.
local function model(id: string, species: string, traits: { [string]: string }?): Model
	local beast = ClientHarness.beast(harness, "Carried", Vector3.new(0, 0, 2))
	beast:SetAttribute("BeastId", id)
	beast:SetAttribute("Species", species)
	for name, value in traits or {} do
		beast:SetAttribute(name, value)
	end
	beast:SetAttribute("Carrier", harness.userId)
	return beast
end

-- Sends the cargo of the player: the beasts of these ids, with their species.
local function carry(cargo: { { string } })
	local trip = {}
	for _, one in cargo do
		table.insert(trip, { id = one[1], species = one[2], value = 100, at = 1000, rate = 1 })
	end
	ShopSteps.pushRaw(harness, { trip = trip })
end

local function wait(seconds: number)
	for _ = 1, math.round(seconds * 20) do
		harness.clock:advance(0.05)
		harness.frame:Fire(0.05)
	end
end

local function tag(): BillboardGui
	local found = stage:FindFirstChild("CatchTag", true)
	while found and not found:IsA("BillboardGui") do
		found = found:FindFirstChildWhichIsA("BillboardGui", true)
	end
	assert(found, "expected the tag")
	return found :: BillboardGui
end

local function front(name: string): TextLabel
	return assert(tag():FindFirstChild(name, true), "expected a text") :: TextLabel
end

-- How far from the top of the screen it begins, in px. What it hangs from is on the line from the camera to the
-- beast, and `SizeOffset` is how much higher it goes, in its own heights.
local function top(): number
	local gui = tag()
	local tall = Theme.Guide.Catch.Size.Y
	return (seenAt :: Vector2).Y - tall * (0.5 + gui.SizeOffset.Y)
end

-- What it says now, or nothing while it does not show.
local function says(): { string }
	if not tag().Enabled then
		return {}
	end
	local said = {}
	for _, name in { "Name", "Number" } do
		local text = front(name).Text
		if text ~= "" then
			table.insert(said, text)
		end
	end
	return said
end

local function take(id: string, species: string, traits: { [string]: string }?)
	model(id, species, traits)
	carry({ { id, species } })
	ClientHarness.check(harness)
	wait(0.1)
end

describe("CatchTag", function()
	it("says what it is and what it makes, in the color of its rarity, for a moment", function()
		take("a", EPIC)
		expect(says()).toEqual({ BeastRegistry.get(EPIC).name, "+20/s" })
		local fill = assert(front("Name"):FindFirstChildWhichIsA("UIGradient"), "no color")
		expect(fill.Color == Theme.Rarities.Epic.Label).toBe(true)
		wait(1.2)
		expect(#says()).toBe(2)
		wait(0.6)
		expect(says()).toEqual({})
	end)

	it("has its mutation and its size before the name, and counts them", function()
		take("a", EPIC, { Mutation = "Golden" })
		expect(says()[1]).toBe("Golden Thundernap")
		local golden = EconomyRules.beastRate({ species = EPIC, mutation = "Golden" })
		expect(says()[2]).toBe(`+{Format.perSecond(golden)}`)
		take("b", RARE, { Size = "Large" })
		expect(says()[1]).toBe("Big Snorehorn")
		local big = EconomyRules.beastRate({ species = RARE, size = "Large" })
		expect(big > EconomyRules.beastRate({ species = RARE })).toBe(true)
		expect(says()[2]).toBe(`+{Format.perSecond(big)}`)
	end)

	it("counts the Feeder and the passes, as the delivery will", function()
		local upgrades =
			{ Pen = 0, Feeder = 5, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
		ShopSteps.pushRaw(harness, { upgrades = upgrades })
		take("a", EPIC)
		local rate = EconomyRules.rate({ { species = EPIC } }, 5, 1)
		expect(says()[2]).toBe(`+{Format.perSecond(rate)}`)
		ShopSteps.push(harness, { passes = { "DoubleCoins", "Vip" } })
		take("b", EPIC)
		local bonus = ShopRules.coinsMultiplier(true, true)
		expect(bonus > 2).toBe(true)
		expect(says()[2]).toBe(`+{Format.perSecond(rate * bonus)}`)
	end)

	it("only says New! of a species never brought home, whatever it is", function()
		ShopSteps.pushRaw(harness, { collection = { obtained = {}, claimed = {} } })
		take("a", EPIC, { Mutation = "Golden", Size = "Large" })
		expect(says()).toEqual({ "New!" })
	end)
end)

describe("CatchTag with several beasts", function()
	it("tells only the one just taken", function()
		take("a", EPIC)
		wait(2)
		model("b", RARE)
		carry({ { "a", EPIC }, { "b", RARE } })
		ClientHarness.check(harness)
		wait(0.1)
		expect(says()[1]).toBe("Snorehorn")
		wait(2)
		-- Another message of the same cargo is not another catch.
		carry({ { "a", EPIC }, { "b", RARE } })
		wait(0.1)
		expect(says()).toEqual({})
	end)

	it("goes with the beast that got away", function()
		take("a", EPIC)
		carry({})
		wait(0.1)
		expect(says()).toEqual({})
	end)
end)

describe("CatchTag and what matters more", function()
	it("waits while the camera looks elsewhere, and then has all its time", function()
		seenAt = nil
		take("a", EPIC)
		wait(2)
		expect(says()).toEqual({})
		seenAt = Vector2.new(640, 400)
		wait(0.3)
		expect(#says()).toBe(2)
		wait(1)
		expect(#says()).toBe(2)
	end)

	it("waits too for a beast out of the screen, at a side of it", function()
		seenAt = Vector2.new(3000, 400)
		take("a", EPIC)
		wait(1)
		expect(says()).toEqual({})
	end)

	it("has all its time too when the camera comes back at the last moment", function()
		seenAt = nil
		take("a", EPIC)
		wait(3.7)
		seenAt = Vector2.new(640, 400)
		wait(1.4)
		expect(#says()).toBe(2)
		wait(0.6)
		expect(says()).toEqual({})
	end)

	it("gives up when that takes too long", function()
		seenAt = nil
		take("a", EPIC)
		wait(6)
		seenAt = Vector2.new(640, 400)
		wait(0.5)
		expect(says()).toEqual({})
	end)
end)

describe("CatchTag and the HUD", function()
	it("does not show over a piece of the HUD, as the Sleep bar", function()
		local bar = Instance.new("Frame")
		bar.Size = UDim2.fromOffset(300, 600)
		bar.Position = UDim2.fromOffset(500, 60)
		bar.Parent = hud
		task.wait()
		take("a", EPIC)
		wait(0.5)
		expect(says()).toEqual({})
		bar:Destroy()
		wait(0.5)
		expect(#says()).toBe(2)
	end)

	it(
		"goes lower than a piece it would touch, as Calm on a phone, and does not blink beside it",
		function()
			local button = Instance.new("Frame")
			button.Size = UDim2.fromOffset(120, 100)
			button.Position = UDim2.fromOffset(700, 340)
			button.Parent = hud
			task.wait()
			take("a", EPIC)
			expect(#says()).toBe(2)
			local shown = 0
			for _ = 1, 28 do
				wait(0.05)
				shown += if #says() == 2 then 1 else 0
				expect(top()).toBeGreaterThanOrEqual(440)
			end
			expect(shown).toBeGreaterThanOrEqual(27)
		end
	)
end)

describe("CatchTag where there is little room", function()
	it("goes to the left where there is no room below either", function()
		for _, place in { { 700, 340, 120, 100 }, { 400, 445, 500, 270 } } do
			local piece = Instance.new("Frame")
			piece.Position = UDim2.fromOffset(place[1], place[2])
			piece.Size = UDim2.fromOffset(place[3], place[4])
			piece.Parent = hud
		end
		task.wait()
		take("a", EPIC)
		expect(#says()).toBe(2)
		local gui = tag()
		local wide = Theme.Guide.Catch.Size.X
		expect((seenAt :: Vector2).X + wide * (gui.SizeOffset.X + 0.5)).toBeLessThanOrEqual(700)
		expect(top()).toBeGreaterThanOrEqual(300)
	end)

	it("takes less room for New!, which fits where a name would not", function()
		ShopSteps.pushRaw(harness, { collection = { obtained = {}, claimed = {} } })
		for _, place in { { 0, 0, 1280, 355 }, { 0, 445, 1280, 275 } } do
			local piece = Instance.new("Frame")
			piece.Position = UDim2.fromOffset(place[1], place[2])
			piece.Size = UDim2.fromOffset(place[3], place[4])
			piece.Parent = hud
		end
		task.wait()
		take("a", EPIC)
		expect(says()).toEqual({ "New!" })
	end)

	it("stays whole on the screen", function()
		seenAt = Vector2.new(640, 715)
		take("a", EPIC)
		wait(0.5)
		expect(says()).toEqual({})
	end)
end)
