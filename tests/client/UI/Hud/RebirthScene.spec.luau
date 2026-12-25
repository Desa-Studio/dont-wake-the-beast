--!strict
-- Tests for RebirthScene (J3-T3 of spec 007): what a rebirth took and gave, for five seconds or until a tap.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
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
local LOOK = require(UI.Theme).Hud.Reborn

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local hud: Frame
local screen: ClientContext.ScreenHandle
local scene: Frame
local watch: Probe.Watch
-- Whether the player asked for less motion, and whether a film has the camera now.
local isStill: boolean
local isFilmed: boolean
-- Where the camera was last.
local filmed: CFrame?

beforeEach(function()
	jest.resetModules()
	watch = Probe.watch()
	harness = ClientHarness.new()
	stage = Stage.mount()
	ctx = ClientHarness.boot(harness)
	isStill, isFilmed = false, false
	-- Reason: the context is read only for the game; a test gives it a camera.
	local open = ctx :: any
	open.deps.film = function(at: CFrame?): boolean
		isFilmed = at ~= nil
		filmed = at or filmed
		return true
	end
	-- Reason: a test says it for the player.
	(require(UI.Hud.Film) :: any).isStill = function(): boolean
		return isStill
	end
	hud = Instance.new("Frame")
	hud.Size = UDim2.fromScale(1, 1)
	hud.Parent = stage
	screen = require(UI.Hud.RebirthScene).build(stage, hud, ctx)
	scene = screen.instance :: Frame
	Steps.push(harness, { plot = 1, coins = 20400, rebirths = 0, speed = 2000 })
	ClientHarness.advance(harness, 0)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- The player does the rebirth number `rebirths`, which takes every coin.
local function rebirth(rebirths: number)
	Steps.push(harness, { coins = 0, rebirths = rebirths, speed = 0 })
	ClientHarness.advance(harness, 0)
end

-- Goes on until every card is there.
local function reveal()
	ClientHarness.advance(harness, LOOK.Spill + 0.01)
	ClientHarness.advance(harness, 3 * LOOK.Stagger)
end

-- Whether the card named `name` shows; false when the rebirth has none.
local function hasCard(name: string): boolean
	local card = scene:FindFirstChild(name, true)
	return card ~= nil and card:IsA("GuiObject") and card.Visible
end

describe("RebirthScene over a button that is held", function()
	it("lets go of Calm, as its button is not there any more", function()
		local release = jest.spyOn(ctx.Input, "release")
		rebirth(1)
		expect(scene.Visible).toBe(true)
		expect(release).toHaveBeenCalledWith("Calm")
	end)
end)

describe("RebirthScene", function()
	it("counts the coins down to 0, then says what the rebirth gave, and gives all back", function()
		rebirth(1)
		expect(scene.Visible and not hud.Visible).toBe(true)
		expect(Probe.shows(scene, "20,400")).toBe(true)
		expect(hasCard("TrainingCard")).toBe(false)

		reveal()
		expect(Probe.shows(scene, "REBIRTH 1!")).toBe(true)
		expect(Probe.shows(scene, "Training 8/s")).toBe(true)
		expect(Probe.shows(scene, "was 5/s")).toBe(true)
		expect(Probe.shows(scene, "Your beasts stay!")).toBe(true)
		expect(hasCard("CartCard")).toBe(false)

		ClientHarness.advance(harness, LOOK.Seconds + LOOK.Dress.Seconds)
		expect(scene.Visible).toBe(false)
		expect(hud.Visible).toBe(true)
	end)

	it("says the new cart of the second one", function()
		Steps.push(harness, { rebirths = 1 })
		ClientHarness.advance(harness, LOOK.Seconds + 0.01)
		ClientHarness.advance(harness, LOOK.Seconds + LOOK.Dress.Seconds + 0.01)
		Steps.push(harness, { coins = 150000 })

		rebirth(2)
		reveal()

		expect(Probe.shows(scene, "Training 12/s")).toBe(true)
		expect(Probe.shows(scene, "was 8/s")).toBe(true)
		expect(hasCard("CartCard")).toBe(true)
	end)

	it("counts the steps of the ladder and the VIP pass, as the server does", function()
		local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
		local Format = require(ReplicatedStorage.Shared.Infra.Format)
		ShopSteps.push(harness, { step = 2, passes = { "Vip" } })
		rebirth(1)
		reveal()

		local rate = 8 * Treadmill.Ladder[3] * Treadmill.VipFactor
		expect(Probe.shows(scene, `Training {Format.perSecond(rate)}`)).toBe(true)
	end)
end)

describe("RebirthScene and the player", function()
	it("ends with a tap, but not with the one that asked for the rebirth", function()
		rebirth(1)
		Probe.handlers(watch, scene, "Tap").activate(nil)
		expect(scene.Visible).toBe(true)

		reveal()
		Probe.handlers(watch, scene, "Tap").activate(nil)
		expect(scene.Visible).toBe(false)
		expect(hud.Visible).toBe(true)
	end)

	it("ends with a button of the gamepad, and goes on for who walks with the keys", function()
		rebirth(1)
		reveal()
		for listener in harness.takeListeners do
			listener()
		end
		expect(scene.Visible).toBe(true)

		harness.preferredInput = Enum.PreferredInput.Gamepad
		for listener in harness.takeListeners do
			listener()
		end
		expect(scene.Visible).toBe(false)
	end)

	it("says the same to who asked for less motion, with nothing that flies", function()
		isStill = true
		rebirth(1)
		expect(scene:FindFirstChild("Spill")).toBeNil()
		reveal()
		expect(Probe.shows(scene, "Training 8/s")).toBe(true)
		local card = scene:FindFirstChild("TrainingCard", true)
		local scale = card and card:FindFirstChildOfClass("UIScale")
		expect(scale and scale.Scale).toBe(1)
	end)
end)

describe("RebirthScene and the windows", function()
	it("waits for the window of the rebirth to close", function()
		ctx.PanelControls.open("Rebirth")
		rebirth(1)
		expect(scene.Visible).toBe(false)
		ctx.PanelControls.close()
		ClientHarness.advance(harness, 0.1)
		expect(scene.Visible).toBe(true)
	end)

	it("says nothing of the rebirths the player came with", function()
		screen.destroy()
		screen = require(UI.Hud.RebirthScene).build(stage, hud, ctx)
		ClientHarness.advance(harness, 0)
		expect((screen.instance :: Frame).Visible).toBe(false)
	end)
end)

-- How many times the pen was told to be built again.
local grown: number

local function watchPen()
	grown = 0
	jest.spyOn(ctx.PlotView, "grow").mockImplementation(function()
		grown += 1
	end)
end

-- Goes on until the camera is on the pen.
local function film()
	rebirth(1)
	reveal()
	ClientHarness.advance(harness, LOOK.Take - LOOK.Spill - 3 * LOOK.Stagger)
	expect({ isFilmed, require(UI.Hud.Film).isShooting() }).toEqual({ true, true })
end

describe("RebirthScene and the pen", function()
	beforeEach(watchPen)

	it(
		"leaves the camera to the new treadmill, then takes it to the pen, which is built again",
		function()
			rebirth(1)
			reveal()
			expect({ isFilmed, grown }).toEqual({ false, 0 })

			ClientHarness.advance(harness, LOOK.Take - LOOK.Spill - 3 * LOOK.Stagger)
			expect({ isFilmed, grown }).toEqual({ true, 0 })
			expect(hasCard("TrainingCard")).toBe(true)
			ClientHarness.advance(harness, LOOK.Pen - LOOK.Take)
			expect({ isFilmed, grown }).toEqual({ true, 1 })
			ClientHarness.advance(harness, 0.5)
			expect(grown).toBe(1)
		end
	)

	it("has the pen built again also for who ends it before or never sees it", function()
		rebirth(1)
		reveal()
		Probe.handlers(watch, scene, "Tap").activate(nil)
		expect(grown).toBe(1)

		ctx.PanelControls.open("Shop")
		Steps.push(harness, { rebirths = 2 })
		ClientHarness.advance(harness, LOOK.Wait + 0.1)
		expect(grown).toBe(2)
	end)

	it("takes the rays away from the pen and has them back for the next rebirth", function()
		film()
		local rays = assert(scene:FindFirstChild("Rays", true), "expected the rays") :: ImageLabel
		expect(rays.Visible).toBe(true)
		ClientHarness.advance(harness, LOOK.Pen - LOOK.Take)
		expect(rays.Visible).toBe(false)
		ClientHarness.advance(harness, LOOK.Seconds + LOOK.Dress.Seconds)
		rebirth(2)
		expect(rays.Visible).toBe(true)
	end)
end)

describe("RebirthScene and the camera", function()
	beforeEach(watchPen)

	it("does not move the camera of who asked for less motion", function()
		isStill = true
		rebirth(1)
		reveal()
		ClientHarness.advance(harness, LOOK.Pen)
		expect({ isFilmed, grown }).toEqual({ false, 1 })
	end)

	it("ends for who walks away, and does not take their camera", function()
		rebirth(1)
		reveal()
		local here = assert(harness.ownPosition, "expected the player to stand somewhere")
		harness.ownPosition = here + Vector3.new(LOOK.Walked + 0.1, 0, 0)
		ClientHarness.advance(harness, LOOK.Take)
		expect({ scene.Visible, isFilmed, grown }).toEqual({ false, false, 1 })
	end)
end)

describe("RebirthScene when it ends", function()
	beforeEach(watchPen)

	it("gives the camera back when it is over, at a tap and when it goes away half way", function()
		local ends: { () -> () } = {
			function()
				ClientHarness.advance(harness, LOOK.Seconds + LOOK.Dress.Seconds)
			end,
			function()
				Probe.handlers(watch, scene, "Tap").activate(nil)
			end,
			function()
				screen.destroy()
				screen = require(UI.Hud.RebirthScene).build(stage, hud, ctx)
			end,
		}
		for index, finish in ends do
			Steps.push(harness, { rebirths = 0 })
			ClientHarness.advance(harness, LOOK.Wait + 0.1)
			grown = 0
			film()
			finish()
			ClientHarness.advance(harness, 0)
			local isShooting = require(UI.Hud.Film).isShooting()
			expect({ index, isFilmed, isShooting, grown }).toEqual({ index, false, false, 1 })
		end
	end)
end)

-- The player with a body, for the shot of the pajamas.
local function embody()
	watchPen()
	local userId = assert(ctx.deps.userId, "expected the own player")
	ClientHarness.character(harness, userId, harness.here)
end

local function toShot(rebirths: number)
	rebirth(rebirths)
	reveal()
	ClientHarness.advance(harness, LOOK.Pen)
	ClientHarness.advance(harness, LOOK.Seconds - LOOK.Pen)
end

describe("RebirthScene and the pajamas of the first rebirth", function()
	beforeEach(embody)

	it("ends on the player who wears them, and then gives all back", function()
		toShot(1)
		expect({ scene.Visible, isFilmed }).toEqual({ true, true })
		expect(Probe.shows(scene, "STARRY PAJAMAS!")).toBe(true)
		expect(Probe.shows(scene, "Yours for your first rebirth!")).toBe(true)

		ClientHarness.advance(harness, LOOK.Dress.Seconds)
		expect({ scene.Visible, isFilmed, hud.Visible, grown }).toEqual({ false, false, true, 1 })
	end)

	it("is no part of the next ones", function()
		Steps.push(harness, { rebirths = 1 })
		ClientHarness.advance(harness, 0)
		ClientHarness.advance(harness, LOOK.Seconds + LOOK.Dress.Seconds + 0.01)

		toShot(2)

		expect(scene.Visible).toBe(false)
	end)

	it("tells it with their own camera to who asked for less motion", function()
		isStill = true
		toShot(1)

		expect({ scene.Visible, isFilmed }).toEqual({ true, false })
		expect(Probe.shows(scene, "STARRY PAJAMAS!")).toBe(true)
	end)
end)

describe("The shot of the pajamas", function()
	beforeEach(embody)

	it("has them turn to the camera with a light, which goes when it ends", function()
		local Workspace = game:GetService("Workspace")
		local root = harness.roots[ctx.deps.userId :: number]
		toShot(1)

		local view = assert(filmed, "expected the camera to be taken")
		local toCamera = (view.Position - root.Position) * Vector3.new(1, 0, 1)
		expect(root.CFrame.LookVector:Dot(toCamera.Unit)).toBeGreaterThan(0.99)
		expect(Workspace:FindFirstChild("PajamasLight")).never.toBeNil()

		ClientHarness.advance(harness, LOOK.Dress.Seconds + 0.01)
		expect(Workspace:FindFirstChild("PajamasLight")).toBeNil()
	end)

	it("shows who plays in first person, and has them as they were when it ends", function()
		local character = harness.roots[ctx.deps.userId :: number].Parent :: Instance
		local head = Instance.new("Part")
		local face = Instance.new("Decal")
		face.Parent = head
		head.Parent = character
		toShot(1)
		-- The camera script of Roblox has the body out of sight.
		head.LocalTransparencyModifier, face.LocalTransparencyModifier = 1, 1

		ClientHarness.advance(harness, 0.1)
		expect({ head.LocalTransparencyModifier, face.LocalTransparencyModifier }).toEqual({ 0, 0 })

		ClientHarness.advance(harness, LOOK.Dress.Seconds)
		expect({ head.LocalTransparencyModifier, face.LocalTransparencyModifier }).toEqual({ 1, 1 })
	end)

	it("ends for who dies in it", function()
		toShot(1)
		harness.ownPosition = nil
		ClientHarness.advance(harness, 0.1)
		expect({ scene.Visible, isFilmed }).toEqual({ false, false })
	end)

	it("ends with a tap, as the rest", function()
		toShot(1)
		Probe.handlers(watch, scene, "Tap").activate(nil)
		expect({ scene.Visible, isFilmed }).toEqual({ false, false })
	end)
end)
