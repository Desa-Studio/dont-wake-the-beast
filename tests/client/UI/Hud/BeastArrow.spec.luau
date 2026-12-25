--!strict
-- Tests for BeastArrow: the pin at the edge of the screen that points at the nearest sleeping beast the
-- player can carry, once they have seen none for a while.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local GiantSteps = require(ReplicatedStorage.Tests.client.GiantSteps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
-- 120 studs into the first biome, which lies towards the smaller z.
local IN_MEADOW = Vector3.new(0, 3, -WorldLayout.biome("Meadow").start - 120)
local IN_PLAZA = Vector3.new(0, 3, -10)
local SCREEN = Vector2.new(1600, 900)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local hud: Frame
local screen: ClientContext.ScreenHandle

local function push(values: { [string]: unknown }, cleared: { string }?)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = cleared or {} })
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	stage = Stage.mount()
	harness.guiRoot = stage
	harness.here, harness.ownPosition = IN_MEADOW, IN_MEADOW
	-- A camera at the player that looks at the far end, 45 degrees to each side.
	harness.toCamera = function(point: Vector3): Vector3?
		return point - harness.here
	end
	harness.toScreen = function(point: Vector3): Vector2?
		local off = point - harness.here
		if off.Z >= 0 then
			return nil
		end
		return hud.AbsolutePosition
			+ SCREEN / 2
			+ Vector2.new(off.X, -off.Y) / -off.Z * SCREEN.X / 2
	end
	ctx = ClientHarness.boot(harness)
	hud = Instance.new("Frame")
	hud.BackgroundTransparency = 1
	hud.Size = UDim2.fromOffset(SCREEN.X, SCREEN.Y)
	hud.Parent = stage
	screen = require(UI.Hud.BeastArrow).build(hud, ctx)
	push({ plot = 1 })
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function wait(seconds: number)
	-- What the engine tells of a new beast comes at the end of the frame.
	task.wait()
	for _ = 1, math.round(seconds / 0.05) do
		harness.frame:Fire(0.05)
	end
	Stage.still(hud)
end

local function pin(): GuiObject
	local found = hud:FindFirstChild("Pin", true)
	assert(found and found:IsA("GuiObject"), "expected the pin")
	return found
end

-- Whether the pin shows, whole, once it has come or gone.
local function shows(): boolean
	local isIn = screen.instance:GetAttribute("Points") ~= nil
	local pop = pin():FindFirstChildOfClass("UIScale")
	assert(pop, "expected the scale of the pin")
	local wanted = if isIn then 1 else 0
	expect(Stage.settle(function()
		return pop.Scale
	end, wanted)).toBeCloseTo(wanted, 2)
	expect(pin().Visible).toBe(isIn)
	return isIn
end

local function pointsAt(): unknown
	return screen.instance:GetAttribute("Points")
end

local function sleeper(offset: Vector3, species: string?): Model
	local model = ClientHarness.beast(harness, "Sleeping", offset)
	model:SetAttribute("Species", species or "meadow_common")
	return model
end

describe("BeastArrow", function()
	it("comes after 3 seconds without a beast in sight, not before", function()
		local behind = sleeper(Vector3.new(0, 0, 40))
		wait(2.5)
		expect(shows()).toBe(false)
		wait(1)
		expect(pointsAt()).toBe(behind.Name)
		expect(shows()).toBe(true)
	end)

	it("leaves as soon as the beast is seen, and waits again", function()
		local model = sleeper(Vector3.new(0, 0, 40))
		wait(3.5)
		local body = assert(model.PrimaryPart, "expected a body")
		body.Position = harness.here + Vector3.new(0, 0, -40)
		wait(0.5)
		expect(shows()).toBe(false)
		body.Position = harness.here + Vector3.new(0, 0, 40)
		wait(2.5)
		expect(shows()).toBe(false)
		wait(1)
		expect(shows()).toBe(true)
	end)
end)

describe("BeastArrow chooses", function()
	it("points at the nearest one the player can carry", function()
		sleeper(Vector3.new(0, 0, 20), "meadow_epic")
		local near = sleeper(Vector3.new(0, 0, 40))
		sleeper(Vector3.new(0, 0, 70))
		wait(3.5)
		expect(pointsAt()).toBe(near.Name)
	end)

	it("points at one that takes the Calms the player has, until they are spent", function()
		local heavy = sleeper(Vector3.new(0, 0, 20), "meadow_epic")
		local light = sleeper(Vector3.new(0, 0, 40))
		push({ calmCharges = 5 })
		wait(3.5)
		expect(pointsAt()).toBe(heavy.Name)
		push({ calmCharges = 0 })
		wait(3.5)
		expect(pointsAt()).toBe(light.Name)
	end)

	it("passes by a Legendary that would wake up on the way, though it is Risky", function()
		harness.here, harness.ownPosition = Vector3.new(0, 3, -426), Vector3.new(0, 3, -426)
		local legendary = sleeper(Vector3.new(0, 0, 20), "meadow_legendary")
		local light = sleeper(Vector3.new(0, 0, 40))
		for speed, wanted in { [110] = light, [300] = legendary, [999] = legendary } do
			push({ plot = 4, speed = speed, calmCharges = 5 })
			wait(3.5)
			expect({ speed, pointsAt() } :: { any }).toEqual({ speed, wanted.Name } :: { any })
		end
	end)

	it("helps too when the only one in sight is too heavy", function()
		sleeper(Vector3.new(0, 0, -40), "meadow_epic")
		local light = sleeper(Vector3.new(0, 0, 40))
		wait(3.5)
		expect(pointsAt()).toBe(light.Name)
	end)
end)

describe("BeastArrow and distance", function()
	it("points at one ahead that is too far to see", function()
		local far = sleeper(Vector3.new(0, 0, -200))
		push({ calmCharges = 2 })
		wait(3.5)
		expect({ pointsAt(), shows() } :: { any }).toEqual({ far.Name, true } :: { any })
		-- Over it: a pin as big as the beast looks from here must not hide it.
		local top = far:GetPivot().Position
		local at = assert(ctx.deps.toScreen, "expected a screen")(top)
		assert(at, "expected it ahead")
		local tip = pin():FindFirstChild("Corner", true)
		assert(tip and tip:IsA("GuiObject"), "expected the tip")
		expect(tip.AbsolutePosition.Y + tip.AbsoluteSize.Y).toBeLessThan(at.Y)
	end)

	it("waits while a loose one the player may catch is in sight", function()
		sleeper(Vector3.new(0, 0, 40))
		local loose = ClientHarness.beast(harness, "Loose", Vector3.new(0, 0, -40))
		wait(4)
		expect(shows()).toBe(false)
		loose:SetAttribute("LostBy", harness.userId)
		wait(4)
		expect(shows()).toBe(true)
	end)
end)

describe("BeastArrow and who is next", function()
	it("does not swap between two that are about as near", function()
		local first = sleeper(Vector3.new(0, 0, 40))
		local second = sleeper(Vector3.new(30, 0, 40))
		wait(3.5)
		expect(pointsAt()).toBe(first.Name)
		local body = assert(second.PrimaryPart, "expected a body")
		body.Position = harness.here + Vector3.new(0, 0, 36)
		wait(0.5)
		expect(pointsAt()).toBe(first.Name)
		body.Position = harness.here + Vector3.new(0, 0, 10)
		wait(0.5)
		expect(pointsAt()).toBe(second.Name)
	end)

	it("does not come in the plaza", function()
		sleeper(Vector3.new(0, 0, 40))
		harness.ownPosition = IN_PLAZA
		wait(4)
		expect(shows()).toBe(false)
	end)

	it("does not point at a beast of a biome that is closed", function()
		local swamp = WorldLayout.biome("Swamp").start
		local model = sleeper(Vector3.zero)
		local body = assert(model.PrimaryPart, "expected a body")
		body.Position = Vector3.new(0, 3, -swamp - 20)
		wait(4)
		expect(shows()).toBe(false)
	end)
end)

describe("BeastArrow gives way", function()
	beforeEach(function()
		sleeper(Vector3.new(0, 0, 40))
		wait(3.5)
		expect(shows()).toBe(true)
	end)

	it("to a beast in the arms", function()
		push({
			trip = { { id = "b1", species = "meadow_common", value = 90, at = 1000, rate = 0 } },
		})
		wait(0.5)
		expect(shows()).toBe(false)
	end)

	it("to the tutorial", function()
		push({ tutorial = { step = 1, goal = "capture" } })
		wait(0.5)
		expect(shows()).toBe(false)
	end)

	it("to the arrow of who asked for the way", function()
		ctx.TutorialView.leadToBeast()
		wait(0.5)
		expect(shows()).toBe(false)
	end)

	it("to a window", function()
		ctx.PanelControls.open("Pen")
		wait(0.5)
		expect(shows()).toBe(false)
	end)

	it("to the arrow of a giant that wakes up", function()
		GiantSteps.push(harness)
		wait(0.5)
		expect(shows()).toBe(false)
	end)

	it("to a film, which takes the HUD away", function()
		hud.Visible = false
		wait(0.5)
		expect(shows()).toBe(false)
	end)
end)

-- Where the middle of the pin is, in shares of the HUD.
local function middle(): Vector2
	local at = pin().AbsolutePosition + pin().AbsoluteSize / 2 - hud.AbsolutePosition
	return at / SCREEN
end

describe("BeastArrow on the screen", function()
	it("is at the right for one at the right and at the bottom for one behind", function()
		local model = sleeper(Vector3.new(80, 0, -5))
		wait(4)
		expect(middle().X).toBeGreaterThan(0.9)
		local body = assert(model.PrimaryPart, "expected a body")
		body.Position = harness.here + Vector3.new(0, 0, 60)
		wait(2)
		expect(middle().Y).toBeGreaterThan(0.85)
		expect(middle().X).toBeCloseTo(0.5, 1)
	end)

	it("comes in when a button is there", function()
		local button = Instance.new("TextButton")
		button.Position = UDim2.fromOffset(SCREEN.X - 260, 0)
		button.Size = UDim2.fromOffset(260, SCREEN.Y)
		button.Parent = hud
		sleeper(Vector3.new(80, 0, -5))
		wait(4)
		expect(shows()).toBe(true)
		local right = pin().AbsolutePosition.X + pin().AbsoluteSize.X
		expect(right).toBeLessThanOrEqual(button.AbsolutePosition.X)
	end)

	it("stays at the edge over a button that is lower than its disc", function()
		local button = Instance.new("TextButton")
		button.Position = UDim2.fromOffset(SCREEN.X - 260, 0)
		button.Size = UDim2.fromOffset(260, 200)
		button.Parent = hud
		-- Right of the camera, as high as its middle is.
		sleeper(Vector3.new(80, 0, 0))
		wait(4)
		expect(shows()).toBe(true)
		local under = pin().AbsolutePosition.Y + pin().AbsoluteSize.Y
		local size = pin().AbsoluteSize.Y
		-- Right under the disc and its sway, where the tip never is.
		button.Position =
			UDim2.fromOffset(SCREEN.X - 260, under - hud.AbsolutePosition.Y + size * 0.2)
		wait(2)
		expect(middle().X).toBeGreaterThan(0.9)
	end)
end)

describe("BeastArrow and what the player just did", function()
	it("does not point back at the one that heard them, even in sight", function()
		local heard = sleeper(Vector3.new(0, 0, 20))
		local other = sleeper(Vector3.new(0, 0, 60))
		local body = heard.PrimaryPart
		jest.spyOn(ctx.BeastView, "hasHeard").mockImplementation(function(asked: any)
			return asked == body
		end)
		wait(3.5)
		expect(pointsAt()).toBe(other.Name)
		assert(body, "expected a body").Position = harness.here + Vector3.new(0, 0, -20)
		wait(0.5)
		expect(pointsAt()).toBe(other.Name)
	end)

	it("points first at a Golden or better while that is the goal", function()
		local near = sleeper(Vector3.new(0, 0, 40))
		local ahead = sleeper(Vector3.new(0, 0, -40))
		local golden = sleeper(Vector3.new(0, 0, 70))
		golden:SetAttribute("Mutation", "Golden")
		wait(3.5)
		-- Any other goal: they see one already.
		expect(shows()).toBe(false)

		local big = {}
		for _, goal in Goals.Big do
			big[goal.Id] = if goal.Id == "mutant" then nil else true
		end
		push({
			goals = #Goals.List,
			goalTally = { big = big, giant = false, errands = 0, count = 0 },
			biomes = { "Meadow" },
		})
		harness.clock:advance(5)
		wait(4)
		expect(pointsAt()).toBe(golden.Name)

		-- Somebody else took it: any will do again.
		golden:Destroy()
		ahead:Destroy()
		harness.clock:advance(5)
		wait(1)
		expect(pointsAt()).toBe(near.Name)
	end)
end)

describe("BeastArrow at its edge", function()
	-- How far the pin moves by itself in two seconds.
	local function sway(): number
		sleeper(Vector3.new(80, 0, -5))
		wait(5)
		local least, most = math.huge, -math.huge
		for _ = 1, 40 do
			harness.frame:Fire(0.05)
			least = math.min(least, pin().Position.X.Offset)
			most = math.max(most, pin().Position.X.Offset)
		end
		return most - least
	end

	it("sways", function()
		(require(UI.Hud.Film) :: any).isStill = function(): boolean
			return false
		end
		expect(sway()).toBeGreaterThan(4)
	end)

	it("is still for a player who asked for less motion", function()
		(require(UI.Hud.Film) :: any).isStill = function(): boolean
			return true
		end
		expect(sway()).toBeLessThan(1)
	end)
end)
