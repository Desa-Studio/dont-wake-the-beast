--!strict
-- Tests for NightClock (spec 007, J1): how long the night takes to come, always in sight but
-- on a phone, which has it when it is near (spec 011, AA).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local Theme = require(UI.Theme)
-- As wide as the narrowest reference layer that has the HUD of a computer (UI/Layouts.spec).
local TABLET_WIDTH = 1050
-- How far over its goal a tween of the style Back goes.
local REBOUND = 1.1

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local root: Frame

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = require(UI.Hud.NightClock).build(stage, ctx)
	root = screen.instance :: Frame
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- Moves the clock to `at`: the harness starts at 1000 s and every night at a multiple of 300.
local function goTo(at: number)
	ClientHarness.advance(harness, at - harness.clock:now())
	-- The clock on the HUD looks a few times per second.
	ClientHarness.advance(harness, 0.2)
end

-- The first night after the start that brings a Legendary, or one that does not, with no Golden Moon there nor before it.
local function nightWith(legendary: boolean): (number, number)
	local index = 4
	while
		NightRules.bringsLegendary(index) ~= legendary
		or NightRules.kindOf(index - 1) == "Golden"
		or NightRules.kindOf(index) == "Golden"
	do
		index += 1
	end
	return NightRules.spanOf(index)
end

local function caption(): string
	local label = assert(root:FindFirstChild("Caption", true), "expected the caption") :: Frame
	return if label.Visible then table.concat(Probe.texts(label), " ") else ""
end

describe("NightClock", function()
	it("says how long is left as minutes and seconds", function()
		goTo(nightWith(false) - 84.5)
		expect(Probe.shows(root, "1:24")).toBe(true)
		expect(caption()).toBe("")
	end)

	it("says in the last minute what it counts down to", function()
		local startsAt = nightWith(false)
		goTo(startsAt - 45.4)
		expect(Probe.shows(root, "0:45")).toBe(true)
		expect(caption()).toBe("Night")
	end)

	it("counts down to the night that brings a Legendary as to any other, with a medal", function()
		local startsAt, endsAt = nightWith(true)
		local medal = assert(root:FindFirstChild("Medal", true), "expected the medal") :: GuiObject
		goTo(startsAt - 62)
		expect(medal.Visible).toBe(false)
		-- It never goes back up, as when it turned to count to the dawn (spec 011, AI).
		for _, left in { 59.5, 39.5, 1.5 } do
			goTo(startsAt - left)
			expect(Probe.shows(root, string.format("0:%02d", math.floor(left - 0.2)))).toBe(true)
			expect(caption()).toBe("Night")
			expect(medal.Visible).toBe(true)
		end
		goTo(startsAt + 5)
		expect(caption()).toBe("Safe to carry!")
		expect(Probe.shows(root, "0:14")).toBe(true)
		expect(medal.Visible).toBe(true)
		goTo(endsAt + 1)
		expect(medal.Visible).toBe(false)
	end)

	it("counts what is left of the night while it lasts", function()
		local startsAt, endsAt = nightWith(false)
		goTo(startsAt + 5)
		expect(caption()).toBe("Safe to carry!")
		local left = math.floor(endsAt - harness.clock:now())
		expect(Probe.shows(root, string.format("0:%02d", left))).toBe(true)
	end)
end)

-- When the first Golden Moon that has no other one before nor after it falls.
local function loneMoon(): number
	local index = 4
	while
		NightRules.kindOf(index) ~= "Golden"
		or NightRules.kindOf(index - 1) == "Golden"
		or NightRules.kindOf(index + 1) == "Golden"
	do
		index += 1
	end
	return (NightRules.spanOf(index))
end

describe("NightClock and its moon", function()
	it("wears a golden moon from a Golden Moon to the next night, and not before", function()
		local startsAt = loneMoon()
		local moon = assert(root:FindFirstChild("Moon", true), "expected the moon")
		local seen = {}
		for _, at in { startsAt - 40, startsAt + 5, startsAt + 200, startsAt + 305 } do
			goTo(at)
			table.insert(seen, moon:GetAttribute("Face"))
		end
		expect(seen).toEqual({ "Moon", "Gold", "Gold", "Moon" })
	end)
end)

describe("NightClock in a Golden Moon", function()
	it("says how long the beasts stay golden, from its dawn until the last minute", function()
		local startsAt = loneMoon()
		local seen = {}
		for _, after in { 5, 50, 139.7, 250, 290, 350 } do
			goTo(startsAt + after)
			table.insert(seen, caption())
			if after == 139.7 then
				expect(Probe.shows(root, "2:40")).toBe(true)
			end
		end
		local golden = "Golden Moon"
		expect(seen).toEqual({ "Safe to carry!", golden, golden, "Night", "Night", "" })
	end)

	it("says nothing of it to who learns the game", function()
		local startsAt = loneMoon()
		Steps.push(harness, { tutorial = { step = 5, goal = "train" } })
		goTo(startsAt + 100)
		expect(caption()).toBe("")
	end)
end)

describe("NightClock on a trip", function()
	it("does not call it safe with a beast awake, which goes on breaking the cart", function()
		local startsAt = nightWith(false)
		local beast = { id = "b1", species = "meadow_common", value = 20, at = 1000, rate = 0 }
		ShopSteps.pushRaw(harness, { trip = { table.clone(beast) } })
		goTo(startsAt + 5)
		expect(caption()).toBe("Safe to carry!")
		beast.value = 0
		ShopSteps.pushRaw(harness, { trip = { beast } })
		goTo(startsAt + 6)
		expect(caption()).toBe("Night")
	end)

	it("shows with a beast in the arms too", function()
		ShopSteps.carry(harness, 1)
		goTo(1100)
		expect(root.Visible).toBe(true)
	end)
end)

-- The same clock on the layer of a phone.
local function mountOnPhone()
	screen.destroy()
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(832, 395)
	layer.Parent = stage
	task.wait()
	screen = require(UI.Hud.NightClock).build(layer, ctx)
	root = screen.instance :: Frame
end

describe("NightClock on a phone in a Golden Moon", function()
	beforeEach(mountOnPhone)

	it("tells of it for some seconds after its dawn, and is gone until the last minute", function()
		local startsAt = loneMoon()
		local _, endsAt = NightRules.spanOf(startsAt / 300)
		local seen = {}
		for _, at in
			{
				endsAt + 1,
				endsAt + Theme.Night.Clock.MoonSeconds + 1,
				startsAt + 150,
				startsAt + 238,
			}
		do
			goTo(at)
			table.insert(seen, if root.Visible then caption() else "")
		end
		expect(seen).toEqual({ "Golden Moon", "", "", "" })
		goTo(startsAt + 245)
		expect({ root.Visible, caption() }).toEqual({ true, "Night" })
	end)
end)

describe("NightClock on a phone", function()
	beforeEach(mountOnPhone)

	it("comes with the last minute and stays until dawn", function()
		local startsAt, endsAt = nightWith(false)
		local seen = {}
		for _, at in { startsAt - 62, startsAt - 58, startsAt + 5, endsAt + 5 } do
			goTo(at)
			table.insert(seen, root.Visible)
		end
		expect(seen).toEqual({ false, true, true, false })
	end)

	it("moves only when it has to", function()
		harness.ownPosition = Steps.home
		goTo(1190)
		local moves = 0
		-- What a signal tells may come a frame later.
		task.wait()
		for _, property in { "Size", "Position" } do
			root:GetPropertyChangedSignal(property):Connect(function()
				moves += 1
			end)
		end
		goTo(1191)
		goTo(1192)
		task.wait()
		expect(moves).toBe(0)
	end)

	it("goes up to the corner while the counters are away", function()
		local meadow = -WorldLayout.biome("Meadow").start - 100
		harness.ownPosition = Steps.home
		goTo(1190)
		local below = root.Position.Y.Offset
		harness.ownPosition = Vector3.new(0, 3, meadow)
		ClientHarness.advance(harness, 0.3)
		expect(root.Position.Y.Offset).toBe(Theme.Hud.Counter.Margin)
		harness.ownPosition = Steps.home
		ClientHarness.advance(harness, 0.3)
		expect(root.Position.Y.Offset).toBe(below)
		expect(below).toBeGreaterThan(Theme.Hud.Counter.Margin)
	end)
end)

describe("NightClock about to fall", function()
	it("turns red and beats in the last 15 s, and stops at dawn", function()
		local startsAt = nightWith(false)
		local moon = assert(root:FindFirstChild("Moon", true), "expected the moon")
		local isRed = function(): boolean
			return moon:GetAttribute("Alarm") == true
		end
		goTo(startsAt - 16)
		expect(isRed()).toBe(false)
		goTo(startsAt - 14)
		expect(isRed()).toBe(true)
		goTo(startsAt + 1)
		expect(isRed()).toBe(false)
	end)
end)

describe("NightClock under the banner", function()
	-- The banner, `aside` px right of where the caption begins.
	local function bannerAt(aside: number): Frame
		local label = root:FindFirstChild("Caption", true) :: Frame
		Stage.still(stage)
		local banner = Instance.new("Frame")
		banner.Name = "Announcement"
		banner.Size = UDim2.fromOffset(200, 80)
		banner.Parent = stage
		local offset = label.AbsolutePosition - banner.AbsolutePosition
		banner.Position = UDim2.fromOffset(offset.X + aside, offset.Y - 20)
		return banner
	end

	it("keeps its words to itself while the banner goes over them, not the time", function()
		local startsAt = nightWith(false)
		goTo(startsAt - 45.4)
		local banner = bannerAt(30)
		goTo(startsAt - 44.4)
		expect(caption()).toBe("")
		expect(Probe.shows(root, "0:44")).toBe(true)
		banner.Visible = false
		goTo(startsAt - 43.4)
		expect(caption()).toBe("Night")
	end)

	it("says them beside a banner that leaves them free", function()
		local startsAt = nightWith(false)
		goTo(startsAt - 45.4)
		bannerAt(400)
		goTo(startsAt - 44.4)
		expect(caption()).toBe("Night")
	end)
end)

describe("NightClock under a capture", function()
	it("stands aside while the bar of the capture goes over it", function()
		local capture = Instance.new("Frame")
		capture.Name = "CaptureButton"
		capture.Size = UDim2.fromOffset(200, 90)
		local bar = Instance.new("Frame")
		bar.Name = "ProgressBar"
		bar.Size = UDim2.fromOffset(200, 18)
		bar.Parent = capture
		capture.Parent = stage
		Stage.still(stage)
		local offset = root.AbsolutePosition - capture.AbsolutePosition
		capture.Position = UDim2.fromOffset(offset.X, offset.Y + root.AbsoluteSize.Y / 2)
		goTo(1100)
		expect(root.Visible).toBe(false)
		-- It is measured while it is hidden too.
		goTo(1100.5)
		expect(root.Visible).toBe(false)
		bar.Visible = false
		goTo(1101)
		expect(root.Visible).toBe(true)
	end)
end)

describe("NightClock beside the goal", function()
	it("leaves the goal free on the narrowest screen that is not a phone", function()
		local place, goal = Theme.Night.Clock, Theme.Hud.Goal
		expect(place.Left + place.Size.X < TABLET_WIDTH / 2 - goal.Size.X / 2).toBe(true)
	end)

	it("never lets the moon over the words, as big as it gets", function()
		local moon = Theme.Night.Moon
		local widest = moon.Size / 2 * moon.Grown * REBOUND * (1 + Theme.Motion.Pulse.Scale)
			+ moon.Outline * moon.Grown
		expect(widest < moon.Size / 2 + Theme.Night.Clock.Gap).toBe(true)
	end)
end)
