--!strict
-- Tests for Announcement: the banner of a Legendary that appeared (decision D81). BiomeControls is
-- a fake written against its interface, so the spec does not depend on how the state reaches it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local NightConfig = require(ReplicatedStorage.Shared.Config.Night)
local LegendaryConfig = require(ReplicatedStorage.Shared.Config.Legendary)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local BiomeTypes = require(ReplicatedStorage.Shared.Types.Biome)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type LegendaryView = BiomeTypes.LegendaryView

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local SECONDS = LegendaryConfig.AnnounceSeconds
-- What could not be said for this long is no news any more.
local LATE = require(UI.Theme).Hud.News.Late
local SLUMBERSTAG: LegendaryView = { species = "meadow_legendary", biome = "Meadow" }
local MONARCH: LegendaryView = { species = "swamp_legendary", biome = "Swamp" }

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle?
-- What the fake BiomeControls says is alive, and the signal of its changes.
local alive: LegendaryView?
local legendaryChanged: Packages.Signal<LegendaryView?>

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	local booted = ClientHarness.boot(harness)
	alive, legendaryChanged = nil, Signal.new()
	-- Reason: a copy of the real controller with the two members this screen reads replaced.
	local controls = table.clone(booted.BiomeControls) :: any
	controls.LegendaryChanged = legendaryChanged
	controls.legendary = function(): LegendaryView?
		return alive
	end
	local copy = table.clone(booted) :: any
	copy.BiomeControls = controls
	ctx = copy
	stage = Stage.mount()
	screen = nil
end)

afterEach(function()
	if screen then
		screen.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function build(): GuiObject
	local handle: ClientContext.ScreenHandle = require(UI.Hud.Announcement).build(stage, ctx)
	screen = handle
	return handle.instance :: GuiObject
end

-- The player gets into the game: their pen arrives, and the banner looks.
local function join()
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = { pen = {} }, cleared = {} })
	ClientHarness.check(harness)
end

local function tell(view: LegendaryView?)
	alive = view
	legendaryChanged:Fire(view)
end

-- What the banner says, or nil while it is hidden.
local function shown(root: GuiObject): string?
	local text = root:FindFirstChild("Text", true)
	assert(text and text:IsA("TextLabel"), "expected the text of the banner")
	return if root.Visible then text.Text else nil
end

local function hides(root: GuiObject): boolean
	return Stage.waitFor(function()
		return not root.Visible
	end)
end

-- The first night after the start that is `kind` and brings no peddler, who has news of his own.
local function nightOf(kind: NightRules.Kind): (number, number)
	local index = 4
	while NightRules.kindOf(index) ~= kind or PeddlerRules.comesWith(index) do
		index += 1
	end
	return NightRules.spanOf(index)
end
-- Brings the clock to just before `at` and then to it.
local function goTo(at: number)
	ClientHarness.advance(harness, at - 0.1 - harness.clock:now())
	ClientHarness.advance(harness, 0.1)
end

describe("Announcement", function()
	it("announces a Legendary for 6 s", function()
		local root = build()
		join()
		expect(shown(root)).toBeNil()

		tell(SLUMBERSTAG)
		expect(shown(root)).toBe("A Legendary Slumberstag appeared in Meadow!")
		ClientHarness.advance(harness, SECONDS - 0.1)
		task.wait()
		expect(shown(root)).toBe("A Legendary Slumberstag appeared in Meadow!")
		ClientHarness.advance(harness, 0.2)

		expect(hides(root)).toBe(true)
	end)

	it("gives a new Legendary its whole time over the one before", function()
		local root = build()
		join()
		tell(SLUMBERSTAG)
		ClientHarness.advance(harness, SECONDS - 1)
		tell(MONARCH)
		ClientHarness.advance(harness, SECONDS - 1)

		expect(shown(root)).toBe("A Legendary Hushhydra appeared in Swamp!")
		ClientHarness.advance(harness, 1.1)
		expect(hides(root)).toBe(true)
	end)
end)

describe("Announcement of what changes", function()
	it("leaves at once when somebody got it", function()
		local root = build()
		join()
		tell(SLUMBERSTAG)
		tell(nil)

		expect(hides(root)).toBe(true)
	end)

	it("comes back when a new one appears while it leaves", function()
		local root = build()
		join()
		tell(SLUMBERSTAG)
		tell(nil)
		tell(MONARCH)
		-- Longer than the exit takes.
		Stage.playOut(require(UI.Theme).Motion.ToastOut.Time * 2)

		expect(shown(root)).toBe("A Legendary Hushhydra appeared in Swamp!")
	end)
end)

describe("Announcement of what is no news", function()
	it("does not announce a Legendary that has been there a while", function()
		alive = MONARCH
		local root = build()
		expect(shown(root)).toBeNil()

		-- The server tells who joins which one waits, with the rest of what it sends first.
		tell(MONARCH)
		join()
		ClientHarness.advance(harness, 1)
		expect(shown(root)).toBeNil()

		tell(SLUMBERSTAG)
		expect(shown(root)).toBe("A Legendary Slumberstag appeared in Meadow!")
	end)

	it("leaves for a panel that opens right when a second one takes its place", function()
		local root = build()
		join()
		tell(SLUMBERSTAG)
		local scale = root:FindFirstChild("Scale")
		assert(scale and scale:IsA("UIScale"), "expected the scale of the banner")
		local function isWhole(): boolean
			return root.Visible and scale.Scale == 1
		end
		expect(Stage.waitFor(isWhole)).toBe(true)

		tell(nil)
		tell(MONARCH)
		ctx.PanelControls.open("Upgrades")
		expect(hides(root)).toBe(true)
		ctx.PanelControls.close()

		-- And the next one comes in whole.
		tell(nil)
		tell(SLUMBERSTAG)
		expect(Stage.waitFor(isWhole)).toBe(true)
	end)
end)

describe("Announcement of the story of the Legendary", function()
	local function story(step: string, biome: string?)
		local told = { number = 1, stage = step, species = "volcano_legendary", who = "Alex" }
		-- Reason: the biome is only there when it got away in one.
		local values = told :: any
		values.biome = biome
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({ values = { legendaryStory = values }, cleared = {} })
	end

	it("tells who caught it, where it got away and who got it home", function()
		local root = build()
		join()
		tell(SLUMBERSTAG)
		tell(nil)
		story("caught")
		expect(shown(root)).toBe("Alex caught the Eruption King!")
		story("escaped", "Volcano")
		expect(shown(root)).toBe("It got away in Volcano! Catch it!")
		story("escaped")
		expect(shown(root)).toBe("It got away by the plaza! Catch it!")
		story("home")
		expect(shown(root)).toBe("Alex got it home!")
	end)

	it("lets a new Legendary be told first when the story of another one goes on", function()
		local root = build()
		join()
		tell(SLUMBERSTAG)
		story("escaped", "Volcano")
		story("caught")
		expect(shown(root)).toBe("A Legendary Slumberstag appeared in Meadow!")
		ClientHarness.advance(harness, SECONDS + 0.1)
		expect(shown(root)).toBe("It got away in Volcano! Catch it!")
		ClientHarness.advance(harness, LegendaryConfig.StorySeconds + 0.1)
		expect(shown(root)).toBe("Alex caught the Eruption King!")
	end)

	it("keeps the news of who caught it when the state clears the Legendary after it", function()
		local root = build()
		join()
		tell(SLUMBERSTAG)
		story("caught")
		tell(nil)
		expect(shown(root)).toBe("Alex caught the Eruption King!")
	end)
end)

describe("Announcement of the night", function()
	it("tells that beasts won't wake up, and at dawn that there are new ones", function()
		local root = build()
		join()
		local startsAt, endsAt = nightOf("Normal")
		goTo(startsAt)
		expect(shown(root)).toBe("Deep Sleep! Beasts won't wake up for 20s!")
		ClientHarness.advance(harness, NightConfig.NewsSeconds + 0.1)
		expect(hides(root)).toBe(true)
		goTo(endsAt)
		expect(shown(root)).toBe("Good morning! New beasts are out!")
	end)

	it("tells a Golden Moon and a Long Nap as they fall", function()
		local root = build()
		join()
		goTo((nightOf("Golden")))
		expect(shown(root)).toBe("GOLDEN MOON! Beasts turn golden!")
	end)

	it("tells at the dawn of a Golden Moon that there are golden beasts", function()
		local root = build()
		join()
		local _, endsAt = nightOf("Golden")
		goTo(endsAt)
		expect(shown(root)).toBe("Good morning! Golden beasts are out!")
	end)

	it("tells how long a Long Nap is", function()
		local root = build()
		join()
		goTo((nightOf("Long")))
		expect(shown(root)).toBe("LONG NAP! 40s of deep sleep!")
	end)
end)

describe("Announcement of a stray", function()
	-- When the first dawn comes that brings a stray, or one that does not.
	local function dawnWith(stray: boolean): number
		local index = NightRules.at(harness.clock:now()).index
		while NightRules.bringsStray(index) ~= stray or NightRules.kindOf(index) == "Golden" do
			index += 1
		end
		local _, endsAt = NightRules.spanOf(index)
		return endsAt
	end

	it("tells of no stray after a night that brings none", function()
		local root = build()
		join()
		goTo(dawnWith(false))
		expect(shown(root)).toBe("Good morning! New beasts are out!")
		ClientHarness.advance(harness, NightConfig.NewsSeconds + 0.1)
		expect(hides(root)).toBe(true)
	end)

	it("lets the Legendary of a dawn go first, and then tells of the stray", function()
		local root = build()
		join()
		goTo(dawnWith(true))
		tell(SLUMBERSTAG)
		expect(shown(root)).toBe("A Legendary Slumberstag appeared in Meadow!")
		ClientHarness.advance(harness, SECONDS + 0.1)
		expect(shown(root)).toBe("A Swamp beast wandered into Meadow!")
		ClientHarness.advance(harness, NightConfig.NewsSeconds + 0.1)
		expect(hides(root)).toBe(true)
	end)
end)

describe("Announcement and the panels", function()
	it("stands aside while a panel is open and comes back while it is news", function()
		local root = build()
		join()
		tell(SLUMBERSTAG)

		ctx.PanelControls.open("Upgrades")
		expect(hides(root)).toBe(true)
		-- Nobody has read it yet: its time does not go by.
		ClientHarness.advance(harness, SECONDS)
		ctx.PanelControls.close()
		expect(shown(root)).toBe("A Legendary Slumberstag appeared in Meadow!")

		ctx.PanelControls.open("Upgrades")
		ClientHarness.advance(harness, LATE + 0.1)
		ctx.PanelControls.close()
		expect(hides(root)).toBe(true)
	end)
end)

describe("Announcement and the films", function()
	local trove: Packages.Trove

	beforeEach(function()
		trove = Trove.new()
	end)

	afterEach(function()
		trove:Destroy()
	end)

	-- A film of the HUD plays, without the camera; returns what ends it.
	local function play(): () -> ()
		local hud = Instance.new("Frame")
		hud.Parent = stage
		local film = require(UI.Hud.Film)
		local handle = film.new(stage, ctx, { name = "Film", hud = hud, raysAt = 0.5 }, trove)
		expect(handle.open(nil, true)).toBe(true)
		return handle.close
	end

	it("waits for the end of one, and says it whole", function()
		local root = build()
		join()
		local startsAt = nightOf("Normal")
		ClientHarness.advance(harness, startsAt - 1 - harness.clock:now())
		local close = play()
		goTo(startsAt)
		ClientHarness.advance(harness, NightConfig.NewsSeconds + 1)
		expect(shown(root)).toBeNil()
		close()
		ClientHarness.advance(harness, 0.1)
		expect(shown(root)).toBe("Deep Sleep! Beasts won't wake up for 20s!")
		ClientHarness.advance(harness, NightConfig.NewsSeconds - 0.3)
		expect(shown(root)).toBe("Deep Sleep! Beasts won't wake up for 20s!")
		ClientHarness.advance(harness, 0.5)
		expect(hides(root)).toBe(true)
	end)
end)

describe("Announcement and the touch", function()
	it("takes no input, so the thumbs reach the world through it", function()
		local root = build()
		join()
		tell(SLUMBERSTAG)

		expect(root.Active).toBe(false)
		for _, item in root:GetDescendants() do
			expect(item:IsA("GuiButton")).toBe(false)
			if item:IsA("GuiObject") then
				expect(item.Active).toBe(false)
			end
		end
	end)
end)
