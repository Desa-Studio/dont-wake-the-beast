--!strict
-- Tests for WonderNotice: one line for a Crystal and for a star, a large title for a Shadow, nothing for a
-- Golden nor for a Legendary, which has a banner of its own (spec 007, J4).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Trove = require(ReplicatedStorage.Packages.Trove)
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local Wonders = require(ReplicatedStorage.Shared.Config.Wonders)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.Controllers.Effects.WonderSteps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local Theme = require(UI.Theme)
local PLACE = Vector3.new(0, 0, -400)
local NAME = BeastRegistry.get("swamp_common").name

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local root: GuiObject

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = require(UI.Hud.WonderNotice).build(stage, ctx)
	root = screen.instance :: GuiObject
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- What it says now, its lines joined, or "" while it says nothing.
local function said(): string
	local lines: { [string]: string } = {}
	for _, piece in if root.Visible then root:GetDescendants() else {} do
		if
			piece:IsA("Frame")
			and piece.Visible
			and (piece.Name == "Title" or piece.Name == "Line")
		then
			local text = piece:FindFirstChild("Text", true) :: TextLabel
			expect(lines[piece.Name]).toBeNil()
			lines[piece.Name] = text.Text
		end
	end
	return if lines.Title then `{lines.Title} | {lines.Line}` else lines.Line or ""
end

local function come(id: string, kind: string)
	Steps.send(harness, { wonders = { Steps.wonder(harness, id, kind, PLACE) } })
	Steps.wait(harness, 0.05)
end

local function star(kind: string?)
	Steps.send(harness, {
		star = {
			id = "beast-1",
			species = "swamp_common",
			biome = "Swamp",
			x = 0,
			z = -400,
			at = harness.clock:now() + (if kind then 0 else Wonders.Star.WarnSeconds),
			kind = kind,
		},
	})
	Steps.wait(harness, 0.05)
end

describe("WonderNotice", function()
	it("says where a Crystal sleeps, in a line that leaves", function()
		come("a", "Crystal")
		expect(said()).toBe(`A Crystal {NAME} is sleeping in Swamp!`)

		Steps.wait(harness, Theme.Wonders.Seconds)
		expect(said()).toBe("")
	end)

	it("says a Shadow large, once its bolt falls", function()
		come("a", "Shadow")
		expect(said()).toBe("")
		Steps.wait(harness, WonderLooks.Omen.StrikeAt)
		expect(said()).toBe(`Shadow {NAME} | It sleeps in Swamp!`)

		Steps.wait(harness, Theme.Wonders.TitleSeconds)
		expect(said()).toBe("")
	end)

	it("says nothing of a Legendary, which has its banner", function()
		come("a", "Legendary")
		expect(said()).toBe("")
	end)

	it("says where a star is falling, and what it made", function()
		star()
		expect(said()).toBe("A star is falling on Swamp!")
		Steps.wait(harness, Wonders.Star.WarnSeconds)
		star("Golden")
		expect(said()).toBe(`The star made a Golden {NAME}!`)
	end)
end)

describe("WonderNotice one at a time", function()
	it("says one thing after the other", function()
		come("a", "Crystal")
		star()
		expect(said()).toBe(`A Crystal {NAME} is sleeping in Swamp!`)
		Steps.wait(harness, Theme.Wonders.Seconds)
		expect(said()).toBe("A star is falling on Swamp!")
	end)

	it("lets a Shadow go before the rest of what waits", function()
		come("a", "Crystal")
		star()
		Steps.send(harness, {
			wonders = {
				Steps.wonder(harness, "a", "Crystal", PLACE, 1),
				Steps.wonder(harness, "b", "Shadow", PLACE),
			},
		})
		Steps.wait(harness, Theme.Wonders.Seconds)
		expect(said()).toBe(`Shadow {NAME} | It sleeps in Swamp!`)
	end)

	it("tells once what a star made of a Crystal", function()
		star("Crystal")
		local made = Steps.wonder(harness, "beast-1", "Crystal", PLACE)
		made.fell = true
		Steps.send(harness, { wonders = { made } })
		Steps.wait(harness, 0.05)
		expect(said()).toBe(`The star made a Crystal {NAME}!`)
		Steps.wait(harness, Theme.Wonders.Seconds)
		expect(said()).toBe("")
	end)
end)

describe("WonderNotice and the panels", function()
	it("is silent while one is open", function()
		come("a", "Crystal")
		ctx.PanelControls.open("Shop")
		Steps.wait(harness, 0.05)
		expect(said()).toBe("")
	end)

	it("says the rest of what one cut, and no more, while it is news", function()
		come("a", "Crystal")
		ctx.PanelControls.open("Shop")
		Steps.wait(harness, Theme.Wonders.WaitSeconds - 0.5)
		ctx.PanelControls.close()
		Steps.wait(harness, Theme.Wonders.Seconds - 0.1)
		expect(said()).toBe(`A Crystal {NAME} is sleeping in Swamp!`)
		Steps.wait(harness, 0.2)
		expect(said()).toBe("")
	end)

	it("does not say again what was read before one cut it", function()
		come("a", "Crystal")
		Steps.wait(harness, Theme.Wonders.Seconds - 0.5)
		ctx.PanelControls.open("Shop")
		Steps.wait(harness, 0.5)
		ctx.PanelControls.close()
		Steps.wait(harness, 0.1)
		expect(said()).toBe("")
	end)

	it("lets what is worth more go before what one cut", function()
		come("a", "Crystal")
		come("b", "Shadow")
		Steps.wait(harness, WonderLooks.Omen.StrikeAt)
		expect(said()).toBe(`A Crystal {NAME} is sleeping in Swamp!`)
		ctx.PanelControls.open("Shop")
		Steps.wait(harness, 0.5)
		ctx.PanelControls.close()
		Steps.wait(harness, 0.05)
		expect(said()).toBe(`Shadow {NAME} | It sleeps in Swamp!`)
	end)

	it("forgets what one cut for too long", function()
		come("a", "Crystal")
		ctx.PanelControls.open("Shop")
		Steps.wait(harness, Theme.Wonders.WaitSeconds + 0.2)
		ctx.PanelControls.close()
		Steps.wait(harness, 0.05)
		expect(said()).toBe("")
	end)
end)

describe("WonderNotice and the films", function()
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
		local close = play()
		come("a", "Crystal")
		Steps.wait(harness, Theme.Wonders.Seconds + Theme.Wonders.WaitSeconds)
		close()
		Steps.wait(harness, Theme.Wonders.Seconds - 0.1)
		expect(said()).toBe(`A Crystal {NAME} is sleeping in Swamp!`)
		Steps.wait(harness, 0.2)
		expect(said()).toBe("")
	end)
end)

describe("WonderNotice beside the clock of the night", function()
	-- The species with the longest name.
	local function longest(): string
		local best = "swamp_common"
		for _, biome in WorldLayout.biomes() do
			for _, beast in BeastRegistry.inBiome(biome) do
				if #beast.name > #BeastRegistry.get(best).name then
					best = beast.id
				end
			end
		end
		return best
	end

	-- The narrowest screen that is not a phone, that of the capture of Q1 and a full one.
	for _, size in { Vector2.new(1050, 700), Vector2.new(1218, 735), Vector2.new(1920, 1010) } do
		it(`never goes over it: {size.X} x {size.Y}`, function()
			local layer = Instance.new("Frame")
			layer.Size = UDim2.fromOffset(size.X, size.Y)
			layer.Parent = stage
			local clock = require(UI.Hud.NightClock).build(layer, ctx)
			local notice = require(UI.Hud.WonderNotice).build(layer, ctx)
			local wonder = Steps.wonder(harness, "a", "Shadow", PLACE)
			wonder.species = longest()
			Steps.send(harness, { wonders = { wonder } })
			Steps.wait(harness, WonderLooks.Omen.StrikeAt + 0.05)
			Stage.still(layer)
			local seen = 0
			for _, piece in notice.instance:GetDescendants() do
				local isLine = piece.Name == "Title" or piece.Name == "Line"
				if isLine and piece:IsA("Frame") and piece.Visible then
					seen += 1
					expect(Stage.covers(clock.instance :: GuiObject, piece)).toBe(false)
				end
			end
			expect(seen).toBe(2)
			notice.destroy()
			clock.destroy()
		end)
	end
end)

-- The two lines of `notice`, which says a Shadow, never leave the room it has, which others share.
local function expectInside(notice: ClientContext.ScreenHandle)
	local room = notice.instance :: GuiObject
	Stage.still(room)
	local seen = 0
	for _, piece in room:GetDescendants() do
		if (piece.Name == "Title" or piece.Name == "Line") and piece:IsA("Frame") then
			if piece.Visible then
				seen += 1
				expect(piece.AbsoluteSize.X <= room.AbsoluteSize.X + 0.5).toBe(true)
			end
		end
	end
	expect(seen).toBe(2)
end

describe("WonderNotice while its place changes", function()
	local layer: Frame
	local notice: ClientContext.ScreenHandle

	beforeEach(function()
		layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(1920, 700)
		layer.Parent = stage
		notice = require(UI.Hud.WonderNotice).build(layer, ctx)
		Steps.send(harness, { wonders = { Steps.wonder(harness, "a", "Shadow", PLACE) } })
		Steps.wait(harness, WonderLooks.Omen.StrikeAt + 0.05)
	end)

	afterEach(function()
		notice.destroy()
	end)

	it("keeps its lines inside when the window gets narrower", function()
		layer.Size = UDim2.fromOffset(700, 700)
		expectInside(notice)
	end)

	it("keeps its lines inside when more beasts come to the arms", function()
		layer.Size = UDim2.fromOffset(1050, 700)
		task.wait()
		local trip = {}
		for index = 1, 4 do
			local bar =
				{ id = `b{index}`, species = "meadow_common", value = 90, at = 1000, rate = 0 }
			table.insert(trip, bar)
		end
		Steps.send(harness, { trip = trip, cargo = { "b1", "b2", "b3", "b4" } })
		expectInside(notice)
	end)

	it("ends over the counters, which are at its side", function()
		layer.Size = UDim2.fromOffset(1280, 850)
		Stage.still(layer)
		local seen = 0
		for _, piece in notice.instance:GetDescendants() do
			if piece.Name == "Line" and piece:IsA("Frame") and piece.Visible then
				seen += 1
				local bottom = piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
				local top = layer.AbsolutePosition.Y
				expect(bottom - top <= Theme.Hud.Counter.Top).toBe(true)
			end
		end
		expect(seen).toBe(1)
	end)
end)

describe("WonderNotice for a new player", function()
	it("is silent on their first trip and says nothing late", function()
		Steps.send(harness, { tutorial = { step = 1, goal = "capture" } })
		come("beast-1", "Crystal")
		expect(said()).toBe("")

		Steps.wait(harness, Theme.Wonders.WaitSeconds + 0.1)
		Steps.send(harness, { tutorial = { step = 4, goal = "train" } })
		Steps.wait(harness, 0.05)
		expect(said()).toBe("")
	end)
end)

describe("WonderNotice and a rescue", function()
	local function rescue(helper: string, species: string)
		ClientHarness.notice(
			harness,
			{ kind = "rescue", helper = helper, carrier = "Leo", species = species }
		)
		Steps.wait(harness, 0.05)
	end

	it("says who saved it, whose it was and what it is", function()
		rescue("Maya", "swamp_common")
		expect(said()).toBe(`Maya saved Leo's {NAME}!`)
		Steps.wait(harness, Theme.Wonders.Seconds)
		expect(said()).toBe("")
	end)

	it("lets a beast worth running for go first", function()
		come("a", "Crystal")
		rescue("Maya", "swamp_common")
		expect(said()).toBe(`A Crystal {NAME} is sleeping in Swamp!`)
		Steps.wait(harness, Theme.Wonders.Seconds)
		Steps.wait(harness, 0.05)
		expect(said()).toBe(`Maya saved Leo's {NAME}!`)
	end)

	it("says nothing of a beast the game lacks, nor on the first trip of a new player", function()
		rescue("Maya", "moon_common")
		expect(said()).toBe("")
		Steps.send(harness, { tutorial = { step = 1, goal = "capture" } })
		rescue("Maya", "swamp_common")
		expect(said()).toBe("")
	end)
end)
