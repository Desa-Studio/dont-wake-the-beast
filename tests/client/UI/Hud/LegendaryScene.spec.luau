--!strict
-- Tests for LegendaryScene: the short film of a Legendary that appears, and who is not interrupted.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local LegendaryConfig = require(ReplicatedStorage.Shared.Config.Legendary)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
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

describe("LegendaryScene", function()
	it("shows the beast without the HUD for less than four seconds and gives all back", function()
		appear()
		expect(isFilm()).toBe(true)
		expect(Probe.shows(scene, "Slumberstag")).toBe(true)
		expect(Probe.shows(scene, "Legendary in Meadow!")).toBe(true)
		local looks = (camera :: CFrame):PointToObjectSpace(PLACE + Vector3.yAxis * SCENE.Look)
		expect(looks.X).toBeCloseTo(0, 2)
		expect(looks.Z).toBeLessThan(0)

		expect(SCENE.Seconds).toBeLessThan(4)
		ClientHarness.advance(harness, SCENE.Seconds + 0.05)
		expect(camera).toBe("own")
		expect(hud.Visible).toBe(true)
		expect(scene.Visible).toBe(false)
		-- It was told: no banner says it again.
		ClientHarness.advance(harness, 0.1)
		expect(banner.Visible).toBe(false)
	end)
end)

describe("LegendaryScene and the rest of the night", function()
	-- What the banner says, or nil while it is hidden.
	local function told(): string?
		local text = banner:FindFirstChild("Text", true) :: TextLabel
		return if banner.Visible then text.Text else nil
	end

	local function goTo(at: number)
		ClientHarness.advance(harness, at - 0.1 - harness.clock:now())
		ClientHarness.advance(harness, 0.1)
	end

	-- The film of a Legendary that comes with the first dawn that brings a stray; returns the next night.
	local function dawn(): number
		local index = NightRules.at(harness.clock:now()).index
		while not NightRules.bringsStray(index) do
			index += 1
		end
		local _, endsAt = NightRules.spanOf(index)
		goTo(endsAt)
		appear()
		expect(isFilm()).toBe(true)
		expect(Stage.waitFor(function()
			return not banner.Visible
		end)).toBe(true)
		return index + 1
	end

	it("leaves the stray of that dawn to the banner, once the Legendary is old news", function()
		dawn()
		for _ = 1, 11 do
			ClientHarness.advance(harness, LegendaryConfig.AnnounceSeconds / 12)
			expect(told()).toBeNil()
		end
		ClientHarness.advance(harness, LegendaryConfig.AnnounceSeconds / 12 + 0.1)
		expect(told()).toBe("A Swamp beast wandered into Meadow!")
	end)

	it("leaves the next night to the banner while nobody catches it", function()
		local startsAt = NightRules.spanOf(dawn())
		ClientHarness.advance(harness, SCENE.Seconds + 0.05)
		ClientHarness.advance(harness, 60)
		goTo(startsAt)
		expect(told()).never.toBeNil()
	end)
end)

describe("LegendaryScene on the screen", function()
	it("asks for the far ground where the beast may lie, and shows it when it comes", function()
		local asked: { Vector3 } = {}
		-- Reason: the context is read only for the game; a test gives it a server to ask.
		local open = ctx :: any
		open.deps.bring = function(place: Vector3)
			table.insert(asked, place)
		end
		isHere = false
		appear()
		local waits = not isFilm()
		isHere = true
		ClientHarness.advance(harness, 0.1)

		expect(waits).toBe(true)
		expect(isFilm()).toBe(true)
		expect(#asked).toBeGreaterThan(0)
		for _, place in asked do
			expect(WorldLayout.biomeAt(place.Z)).toBe("Meadow")
		end
	end)

	it("draws its two bars inside the screen", function()
		appear()
		local bars: { Frame } = {}
		for _, piece in scene:GetChildren() do
			if piece.Name == "Bar" and piece:IsA("Frame") then
				table.insert(bars, piece)
			end
		end
		expect(#bars).toBe(2)
		expect(Stage.waitFor(function()
			local top, height = scene.AbsolutePosition.Y, scene.AbsoluteSize.Y
			for _, bar in bars do
				local from = bar.AbsolutePosition.Y - top
				if from < -1 or from + bar.AbsoluteSize.Y > height + 1 then
					return false
				end
			end
			return true
		end)).toBe(true)
	end)

	it("moves the camera closer", function()
		appear()
		local first = ((camera :: CFrame).Position - PLACE).Magnitude
		ClientHarness.advance(harness, SCENE.Seconds * 0.9)
		expect(((camera :: CFrame).Position - PLACE).Magnitude).toBeLessThan(first)
	end)
end)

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

describe("LegendaryScene and its end", function()
	it("gives the camera back when it is taken down halfway", function()
		appear()
		built[2].destroy()
		expect(camera).toBe("own")
		expect(hud.Visible).toBe(true)
	end)
end)

describe("LegendaryScene and who is busy", function()
	it("leaves the banner to who carries, is out, trains or learns", function()
		local cases: { [string]: () -> () } = {
			carries = function()
				Steps.push(harness, Steps.trip(1))
			end,
			out = function()
				harness.ownPosition = Steps.wild
			end,
			trains = function()
				local training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 }
				Steps.push(harness, { training = training })
			end,
			learns = function()
				Steps.push(harness, { tutorial = { step = 2, goal = "deliver" } })
			end,
		}
		for name, busy in cases do
			busy()
			ClientHarness.advance(harness, 0.5)
			appear()
			expect(`{name} {isFilm()} {banner.Visible}`).toBe(`{name} false true`)
			local listener = assert(harness.stateListener, "expected ClientState to be listening")
			listener({
				values = {},
				cleared = { "trip", "cart", "training", "tutorial", "legendary" },
			})
			harness.ownPosition = Steps.home
			ClientHarness.advance(harness, 0.5)
		end
	end)
end)

describe("LegendaryScene that is cut or not news", function()
	it("tells nothing of one that was there before the player", function()
		built[2].destroy()
		built[2] = require(UI.Hud.LegendaryScene).build(stage, hud, ctx)
		appear()
		expect(isFilm()).toBe(false)
	end)

	it("leaves it to the banner when it is cut as it begins, and not later", function()
		for _, seconds in { 0.1, SCENE.Told } do
			appear()
			ClientHarness.advance(harness, seconds)
			ctx.PanelControls.open("Shop")
			ClientHarness.advance(harness, 0)
			ctx.PanelControls.close()
			ClientHarness.advance(harness, 0.1)
			expect(`{seconds} {isFilm()} {banner.Visible}`).toBe(`{seconds} false {seconds == 0.1}`)
			local listener = assert(harness.stateListener, "expected ClientState to be listening")
			listener({ values = {}, cleared = { "legendary" } })
			ClientHarness.advance(harness, 0.1)
			Stage.waitFor(function()
				return not banner.Visible
			end)
		end
	end)

	it("gives the camera back at once to who starts to train", function()
		appear()
		local training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 }
		Steps.push(harness, { training = training })
		expect(camera).toBe("own")
	end)

	it("ends when the player opens a panel", function()
		appear()
		ctx.PanelControls.open("Shop")
		ClientHarness.advance(harness, 0)
		expect(camera).toBe("own")
		expect(hud.Visible).toBe(true)
	end)
end)

describe("LegendaryScene that cannot be", function()
	it("leaves the banner to who wants less motion", function()
		obeys = false
		appear()
		ClientHarness.advance(harness, 0)
		expect(isFilm()).toBe(false)
		expect(banner.Visible).toBe(true)
	end)

	it("leaves the banner for a beast too far to be here", function()
		isHere = false
		appear()
		expect(isFilm()).toBe(false)
		ClientHarness.advance(harness, SCENE.FindSeconds)
		ClientHarness.advance(harness, 0)
		expect(banner.Visible).toBe(true)
	end)
end)
