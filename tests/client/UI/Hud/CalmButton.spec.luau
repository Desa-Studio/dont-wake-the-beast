--!strict
-- Tests for CalmButton: the HUD button that calms the carried beasts or helps a nearby carrier,
-- with the charges left and a bar that fills over the Calm.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local THEMES = require(UI.Theme).ButtonThemes
local CARRIER = 8000000002
local BAR =
	table.freeze({ id = "beast-1", species = "meadow_common", value = 100, at = 1000, rate = 2 })

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = require(UI.Hud.CalmButton).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function pushState(values: { [string]: unknown }, cleared: { string }?)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = cleared or {} })
end

local function button(): ImageButton
	local found = screen.instance:FindFirstChild("Button", true)
	assert(found and found:IsA("ImageButton"), "expected the Button of the screen")
	return found
end

-- The label of the button, and the color of its outline, which is its theme's.
local function looks(): (string, Color3)
	local text = button():FindFirstChild("Text", true)
	local body = button():FindFirstChild("Body")
	assert(text and text:IsA("TextLabel") and body and body:IsA("Frame"), "expected the button")
	return text.Text, body.BackgroundColor3
end

local function fillOf(): number
	local bar = screen.instance:FindFirstChild("ProgressBar", true)
	local fill = bar and bar:FindFirstChild("Fill")
	assert(fill and fill:IsA("Frame"), "expected the fill of the bar")
	return fill.Size.X.Scale
end

describe("CalmButton text and state", function()
	it("shows Calm x2 and is disabled with no charges", function()
		pushState({ trip = { BAR }, calmCharges = 2 })
		expect((looks())).toBe("Calm x2")
		expect(button().Selectable).toBe(true)

		pushState({ calmCharges = 0 })
		expect((looks())).toBe("Calm x0")
		expect(button().Selectable).toBe(false)
	end)

	it("offers Help x2 when the player carries nothing and another carrier is near", function()
		pushState({ calmCharges = 2, freeHelp = harness.clock:now() + 34 })
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(0, 0, 4))
		model:SetAttribute("Carrier", CARRIER)
		ClientHarness.character(harness, CARRIER, harness.here + Vector3.new(0, 0, 4))
		ClientHarness.check(harness)

		local text, outline = looks()
		expect(text).toBe("Help x2")
		expect(outline).toEqual(THEMES.blue.Outline)

		pushState({ calmCharges = 0 })
		expect({ (looks()), button().Selectable }).toEqual({ "Help in 34s", false })
		harness.clock:advance(33.5)
		ClientHarness.check(harness)
		expect((looks())).toBe("Help in 1s")
		harness.clock:advance(1)
		ClientHarness.check(harness)
		expect({ (looks()), button().Selectable }).toEqual({ "Help FREE", true })
	end)
end)

describe("CalmButton while it helps another player", function()
	it("goes on saying Help, though they walked away from beside", function()
		local calm = { endsAt = 1000 + TripConfig.CalmSeconds, targetUserId = CARRIER }
		pushState({ calmCharges = 2, calm = calm, freeHelp = harness.clock:now() + 34 })
		local text, outline = looks()
		expect(text).toBe("Help x2")
		expect(outline).toEqual(THEMES.blue.Outline)
		expect(button().Selectable).toBe(true)
	end)
end)

describe("CalmButton Calm", function()
	it("fills its bar over the 2 s while the calm state is set", function()
		pushState({
			trip = { BAR },
			calmCharges = 1,
			calm = { endsAt = 1000 + TripConfig.CalmSeconds },
		})

		ClientHarness.advance(harness, TripConfig.CalmSeconds / 2)

		expect(fillOf()).toBeCloseTo(0.5)
	end)

	it("is bound to the Calm action of Input", function()
		local action = harness.inputOwner:FindFirstChild("Calm", true)
		assert(action, "expected the Calm action")

		-- Input binds a button once it is in the game: a resumption point after the build.
		local bound = Stage.waitFor(function()
			for _, child in action:GetChildren() do
				if child:IsA("InputBinding") and child.UIButton == button() then
					return true
				end
			end
			return false
		end)
		expect(bound).toBe(true)
	end)
end)

-- Has a Calm of the player go on for `seconds` and end; `target` is who they help.
local function calmFor(seconds: number, target: number?)
	pushState({
		calm = {
			endsAt = harness.clock:now() + TripConfig.CalmSeconds,
			targetUserId = target,
		},
	})
	harness.clock:advance(seconds)
	-- One that ends well takes a charge.
	local isPaid = seconds >= TripConfig.CalmSeconds
	pushState(if isPaid then { calmCharges = 1 } else {}, { "calm" })
end

-- Whether the button is lit now and once `seconds` went by.
local function isLit(seconds: number): (boolean, boolean)
	local before = button().Selectable
	harness.clock:advance(seconds)
	ClientHarness.check(harness)
	return before, button().Selectable
end

describe("CalmButton for a moment after a Calm", function()
	it("is off after a help that ended well, as a press asks for nothing", function()
		pushState({ calmCharges = 2 })
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(0, 0, 4))
		model:SetAttribute("Carrier", CARRIER)
		ClientHarness.character(harness, CARRIER, harness.here + Vector3.new(0, 0, 4))
		ClientHarness.check(harness)
		expect(button().Selectable).toBe(true)

		calmFor(TripConfig.CalmSeconds, CARRIER)
		expect({ isLit(TripConfig.CalmAgainSeconds - 0.1) }).toEqual({ false, false })
		expect({ isLit(0.2) }).toEqual({ false, true })
	end)

	it("is off after the free help too, which takes no charge", function()
		pushState({ calmCharges = 0, trip = { BAR } })
		local endsAt = harness.clock:now() + TripConfig.CalmSeconds
		pushState({ trip = {}, calm = { endsAt = endsAt, targetUserId = CARRIER } })
		harness.clock:advance(TripConfig.CalmSeconds)
		pushState({ freeHelp = endsAt + 60 }, { "calm" })
		expect(ctx.TripControls.isTooSoon()).toBe(true)
	end)

	it("is off after one of the own beast too", function()
		pushState({ trip = { BAR }, calmCharges = 2 })
		calmFor(TripConfig.CalmSeconds)
		expect({ isLit(TripConfig.CalmAgainSeconds + 0.1) }).toEqual({ false, true })
	end)

	it("stays lit after one that was cut short, which may begin again at once", function()
		pushState({ trip = { BAR }, calmCharges = 2 })
		calmFor(TripConfig.CalmSeconds / 2)
		expect({ isLit(0.1) }).toEqual({ true, true })
	end)

	it("stays lit while another beast of the load is in danger", function()
		local low = { id = "beast-2", species = "meadow_rare", value = 20, at = 1000, rate = 1 }
		pushState({ trip = { BAR, low }, calmCharges = 2 })
		calmFor(TripConfig.CalmSeconds)
		expect({ isLit(0.1) }).toEqual({ true, true })
	end)
end)

describe("CalmButton and an awake beast", function()
	it("marks a beast that is awake", function()
		local awake = { id = "beast-2", species = "meadow_rare", value = 1, at = 1000, rate = 1 }
		pushState({ trip = { BAR, awake }, calmCharges = 1 })
		local before = select(2, looks())

		ClientHarness.advance(harness, 2)
		ClientHarness.check(harness)

		expect(before).toEqual(THEMES.green.Outline)
		expect(select(2, looks())).toEqual(THEMES.red.Outline)
	end)

	it("stops inviting while the Calm runs, though it stays lit", function()
		local Motion = require(UI.Motion)
		local awake = { id = "beast-2", species = "meadow_rare", value = 0, at = 1000, rate = 0 }
		local resting = Motion.activeCount()
		pushState({ trip = { awake }, calmCharges = 2 })
		local inviting = Motion.activeCount()

		pushState({ calm = { endsAt = 1000 + TripConfig.CalmSeconds } })

		expect(inviting).toBe(resting + 1)
		expect(Motion.activeCount()).toBe(resting)
		expect(select(2, looks())).toEqual(THEMES.green.Outline)
		expect(button().Selectable).toBe(true)
	end)
end)

describe("CalmButton in the escape window", function()
	it("offers nothing while the window is open, when the server takes no Calm", function()
		local Motion = require(UI.Motion)
		local awake = { id = "beast-2", species = "meadow_rare", value = 0, at = 1000, rate = 0 }
		local resting = Motion.activeCount()
		pushState({ trip = { awake }, calmCharges = 2 })
		expect(select(2, looks())).toEqual(THEMES.red.Outline)

		pushState({ escape = { openedAt = 1000, endsAt = 1005, requested = false } })

		expect(button().Selectable).toBe(false)
		expect(Motion.activeCount()).toBe(resting)

		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({ values = {}, cleared = { "escape" } })

		expect(button().Selectable).toBe(true)
	end)
end)
