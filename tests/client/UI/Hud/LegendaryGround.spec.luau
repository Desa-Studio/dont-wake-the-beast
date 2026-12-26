--!strict
-- Tests for LegendaryScene and the map: its film waits for the ground of the beast, looks from where nothing hides
-- it, and costs the banner none of its time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local LegendaryConfig = require(ReplicatedStorage.Shared.Config.Legendary)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local SCENE = require(UI.Theme).Hud.Scene
local SPECIES = "meadow_legendary"
local PLACE = Vector3.new(40, 2, -300)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local hud: Frame
local built: { ClientContext.ScreenHandle }
local banner: Frame
local scene: Frame
-- Where the camera is put, or "own" while it is Roblox's; whether it lets itself be moved.
local camera: CFrame | "own"
local obeys: boolean
-- Whether the body of the beast is on this client.
local isHere: boolean

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	camera, obeys, isHere = "own", true, true
	-- Reason: the context is read only for the game; a test gives it a camera and a beast.
	local open = ctx :: any
	open.deps.film = function(at: CFrame?): boolean
		if at and not obeys then
			return false
		end
		camera = at or "own"
		return true
	end
	jest.spyOn(open.BeastView, "sleepingNear").mockImplementation(function()
		return if isHere then { { id = "l1", species = SPECIES, position = PLACE } } else {}
	end)
	stage = Stage.mount()
	hud = Instance.new("Frame")
	hud.Size = UDim2.fromScale(1, 1)
	hud.Parent = stage
	built = {
		require(UI.Hud.Announcement).build(hud, ctx),
		require(UI.Hud.LegendaryScene).build(stage, hud, ctx),
	}
	banner, scene = built[1].instance :: Frame, built[2].instance :: Frame
	Steps.push(harness, { plot = 1, pen = {} })
	harness.ownPosition = Steps.home
	ClientHarness.check(harness)
end)

afterEach(function()
	for _, screen in built do
		screen.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function appear()
	Steps.push(harness, { legendary = { species = SPECIES, biome = "Meadow" } })
	ClientHarness.advance(harness, 0)
end

local function isFilm(): boolean
	return scene.Visible and not hud.Visible and camera ~= "own"
end

-- The place whose ground the scene asked for, and whether it is all drawn.
local visited: Vector3 | "none"
local isDressed: boolean

-- Has the map tell what it is asked, and draw it when the spec says.
local function spyMap()
	visited, isDressed = "none", false
	local map = (ctx :: any).MapPieceView
	jest.spyOn(map, "visit").mockImplementation(function(at: Vector3?)
		visited = at or "none"
	end)
	jest.spyOn(map, "isDressed").mockImplementation(function()
		return isDressed
	end)
end

describe("LegendaryScene and the map around the beast", function()
	beforeEach(spyMap)

	it("waits for the ground of the beast to be drawn, and lets it go at the end", function()
		appear()
		expect(visited).toEqual(PLACE)
		expect(isFilm()).toBe(false)

		isDressed = true
		ClientHarness.advance(harness, 0.1)
		expect(isFilm()).toBe(true)
		expect(visited).toEqual(PLACE)

		ClientHarness.advance(harness, SCENE.Seconds + 0.05)
		expect(isFilm()).toBe(false)
		expect(visited).toBe("none")
	end)

	it("gives the ground its time when the beast comes late, and no more than that", function()
		isHere = false
		appear()
		ClientHarness.advance(harness, SCENE.FindSeconds - 0.1)
		isHere = true
		ClientHarness.advance(harness, 0)
		ClientHarness.advance(harness, SCENE.DressSeconds - 0.1)
		expect(isFilm()).toBe(false)
		expect(banner.Visible).toBe(false)
		ClientHarness.advance(harness, 0.2)
		expect(isFilm()).toBe(true)
	end)
end)

describe("LegendaryScene and what stands in the way", function()
	beforeEach(spyMap)

	it("looks from another side when a piece of the map hides the beast", function()
		isDressed = true
		appear()
		local own = (camera :: CFrame).Position
		ClientHarness.advance(harness, SCENE.Seconds / 2)
		local ownLater = (camera :: CFrame).Position
		ClientHarness.advance(harness, SCENE.Seconds / 2 + 0.05)

		local cone = Instance.new("Part")
		cone.Size = Vector3.new(16, 60, 16)
		cone.Position = PLACE:Lerp(own, 0.6)
		jest.spyOn((ctx :: any).MapPieceView, "around").mockReturnValue({ cone })
		Steps.push(harness, { legendary = { species = SPECIES, biome = "Meadow", again = true } })
		ClientHarness.advance(harness, 0)
		expect(isFilm()).toBe(true)
		expect(((camera :: CFrame).Position - own).Magnitude).toBeGreaterThan(10)
		ClientHarness.advance(harness, SCENE.Seconds / 2)
		expect(((camera :: CFrame).Position - ownLater).Magnitude).toBeGreaterThan(10)
	end)
end)

describe("LegendaryScene cut before its film", function()
	beforeEach(spyMap)

	it("lets the ground go and leaves the banner to who gets busy meanwhile", function()
		appear()
		ctx.PanelControls.open("Shop")
		ClientHarness.advance(harness, 0)
		ctx.PanelControls.close()
		ClientHarness.advance(harness, 0.1)
		expect(visited).toBe("none")
		expect(isFilm()).toBe(false)
		expect(banner.Visible).toBe(true)
	end)
end)

describe("LegendaryScene and the time of the banner", function()
	beforeEach(spyMap)

	it("tells at once who asked for less motion, and prepares nothing for them", function()
		obeys = false
		jest.spyOn(require(UI.Hud.Film) :: any, "isStill").mockReturnValue(true)
		appear()
		ClientHarness.advance(harness, 0)
		expect(banner.Visible).toBe(true)
		expect(visited).toBe("none")
	end)

	it("gives the banner all its seconds when the film is cut as it begins", function()
		appear()
		ClientHarness.advance(harness, SCENE.DressSeconds - 0.1)
		isDressed = true
		ClientHarness.advance(harness, 0)
		expect(isFilm()).toBe(true)
		ClientHarness.advance(harness, SCENE.Told - 0.1)
		ctx.PanelControls.open("Shop")
		ClientHarness.advance(harness, 0)
		ctx.PanelControls.close()
		ClientHarness.advance(harness, 0.1)
		expect(banner.Visible).toBe(true)

		ClientHarness.advance(harness, LegendaryConfig.AnnounceSeconds - 0.3)
		ClientHarness.advance(harness, 0)
		-- One on its way out shrinks in a tween: it is given the time to.
		expect(Stage.waitFor(function()
			return not banner.Visible
		end, 0.5)).toBe(false)
		ClientHarness.advance(harness, 0.4)
		expect(Stage.waitFor(function()
			return not banner.Visible
		end)).toBe(true)
	end)
end)
