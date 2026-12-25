--!strict
-- Tests for PlotLabels: the parts of the player's own plot say what they are for, and only there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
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
-- The piece of the map over the mouth of each plot.
local ARCH = "Pen"

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	stage = Stage.mount()
	harness.guiRoot = stage
	ctx = ClientHarness.boot(harness)
	screen = require(UI.World.PlotLabels).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function label(name: string): BillboardGui
	local found = stage:FindFirstChild(name, true)
	assert(found and found:IsA("BillboardGui"), "expected the label")
	return found
end

-- What is on the ground under the label `name`.
local function spot(name: string): { x: number, z: number }
	local anchor = label(name).Adornee
	assert(anchor and anchor:IsA("BasePart"), "expected what the label hangs from")
	expect(anchor.CanCollide or anchor.CanTouch or anchor.CanQuery).toBe(false)
	return { x = anchor.Position.X, z = anchor.Position.Z }
end

describe("PlotLabels", function()
	it("names the parts of the own plot, once the player has one", function()
		expect(label("PenLabel").Enabled).toBe(false)

		Steps.push(harness, { plot = 2 })

		local plot = WorldLayout.plot(2)
		expect(label("PenLabel").Enabled).toBe(true)
		expect(label("PlateLabel").Enabled).toBe(true)
		expect(spot("DeliveryLabel")).toEqual(plot.delivery.center)
		expect(spot("PlateLabel")).toEqual(plot.plate.center)
		expect(spot("PenLabel")).toEqual(plot.pen)
		expect(Probe.shows(label("DeliveryLabel"), "Drop here!")).toBe(true)
		expect(Probe.shows(label("PlateLabel"), "Your coins")).toBe(true)
		expect(Probe.shows(label("PenLabel"), "Your pen")).toBe(true)
	end)

	it("outlives the character, at whose spawn the engine empties the PlayerGui", function()
		local holder = label("PenLabel").Parent
		assert(holder and holder:IsA("ScreenGui"), "expected a holder that the engine can keep")
		expect(holder.ResetOnSpawn).toBe(false)
	end)

	it("says from the plaza which plot is the player's, and the rest only from near", function()
		Steps.push(harness, { plot = 1 })

		local halfRow = WorldLayout.rowWidth() / 2
		expect(label("PenLabel").MaxDistance).toBeGreaterThan(halfRow)
		expect(label("DeliveryLabel").MaxDistance).toBeLessThan(halfRow / 2)
	end)
end)

describe("PlotLabels of the pen", function()
	-- What the line under the name of the pen says, or nil while it does not show.
	local function away(): string?
		local line = label("PenLabel"):FindFirstChild("Away", true)
		assert(line and line:IsA("Frame"), "expected the line")
		return if line.Visible then Probe.texts(line)[1] else nil
	end

	it("says what the pen makes until the player comes back, as the server pays it", function()
		local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
		Steps.push(harness, { plot = 1 })
		expect(away()).toBeNil()

		Steps.push(harness, { uncollected = { value = 0, at = 1000, rate = 1 } })
		expect(away()).toBe("Makes 7,200 while you're away!")
		expect(EconomyRules.offline(1, 1000, 1000 + 2 * 3600, 0, 1)).toBe(7200)

		-- Half of the first rebirth.
		Steps.push(harness, { uncollected = { value = 0, at = 1000, rate = 50 } })
		expect(away()).toBe("Makes 10K while you're away!")
		local tall = label("PenLabel").Size.Y.Offset
		Steps.push(harness, { uncollected = { value = 40, at = 1000, rate = 0 } })
		expect(away()).toBeNil()
		expect(label("PenLabel").Size.Y.Offset).toBeLessThan(tall)
	end)

	it("follows the next rebirth and the passes, as what it pays does", function()
		Steps.push(harness, {
			plot = 1,
			rebirths = 1,
			uncollected = { value = 0, at = 1000, rate = 100 },
		})
		expect(away()).toBe("Makes 75K while you're away!")

		ShopSteps.push(harness, { passes = { "DoubleCoins" } })
		expect(away()).toBe("Makes 150K while you're away!")

		Steps.push(harness, { rebirths = 2 })
		expect(away()).toBe("Makes 500K while you're away!")
	end)
end)

describe("PlotLabels and the map", function()
	it("names the pen over the arch of its plot, which would cover it from the plaza", function()
		Steps.push(harness, { plot = 1 })

		local anchor = label("PenLabel").Adornee
		assert(anchor and anchor:IsA("BasePart"), "expected what the label hangs from")
		local arch = MapPieces[ARCH]
		expect(anchor.Position.Y).toBeGreaterThan(arch.Offset.Y + arch.Size.Y / 2)
	end)
end)

-- Puts the camera at the plate of the plot `index`.
local function lookAt(index: number)
	local plate = WorldLayout.plot(index).plate.center
	harness.here = Vector3.new(plate.x, 10, plate.z)
end

-- Where the label of the pen of plot 1 is for a camera `studs` in front of its gate, or nil when hidden.
local function seenFrom(studs: number): Vector3?
	local gate = WorldLayout.plot(1).sign
	harness.here = Vector3.new(gate.x, 10, gate.z - studs)
	ClientHarness.check(harness)
	local gui = label("PenLabel")
	return if gui.Enabled then (gui.Adornee :: BasePart).Position else nil
end

describe("PlotLabels in front of the gate", function()
	it(
		"hangs under the board for who comes home, and over the pen from far and from inside",
		function()
			local plot, place = WorldLayout.plot(1), require(UI.Theme).Guide.Plot
			local over = Vector3.new(plot.pen.x, place.PenLift, plot.pen.z)
			local under = Vector3.new(plot.sign.x, place.Gate.Lift, plot.sign.z - place.Gate.Ahead)
			Steps.push(harness, { plot = 1 })

			expect(seenFrom(place.Gate.Far + 1)).toEqual(over)
			expect(label("PenLabel").SizeOffset).toEqual(Vector2.zero)
			expect(seenFrom(place.Gate.Far - 1)).toEqual(under)
			expect(label("PenLabel").SizeOffset).toEqual(Vector2.new(0, -0.5))
			expect(seenFrom(place.Gate.Near - 1)).toBeNil()
			expect(seenFrom(-10)).toEqual(over)
		end
	)
end)

describe("PlotLabels by the gate", function()
	it("stays over the pen for who looks from the side of the plot", function()
		local plot, gate = WorldLayout.plot(1), require(UI.Theme).Guide.Plot.Gate
		Steps.push(harness, { plot = 1 })
		harness.here = Vector3.new(plot.sign.x + gate.Far - 10, 10, plot.sign.z - 1)
		ClientHarness.check(harness)
		expect(label("PenLabel").Enabled).toBe(true)
		expect(spot("PenLabel")).toEqual(plot.pen)
	end)

	it("looks for what covers it where it is drawn, under what it hangs from", function()
		local gate, gap = require(UI.Theme).Guide.Plot.Gate, require(UI.Theme).Sizes.WeightMark.Gap
		Steps.push(harness, { plot = 1, uncollected = { value = 0, at = 1000, rate = 60 } })
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(80, 80)
		button.Position = UDim2.fromOffset(300, 300)
		button.Parent = stage
		-- The button starts lower than half the label from the point on the screen.
		local above = label("PenLabel").Size.Y.Offset / 2 + gap
		harness.toScreen = function(): Vector2?
			return button.AbsolutePosition + Vector2.new(40, -above)
		end
		expect(seenFrom(gate.Far + 1)).never.toBeNil()
		expect(seenFrom(gate.Far - 1)).toBeNil()
	end)

	it("does not come and go at the edge of a place", function()
		local gate = require(UI.Theme).Guide.Plot.Gate
		Steps.push(harness, { plot = 1 })
		local under = seenFrom(gate.Far - 1)
		expect(seenFrom(gate.Far + 1)).toEqual(under)
		expect(seenFrom(gate.Near - 1)).toBeNil()
		expect(seenFrom(gate.Near + 1)).toBeNil()
		expect(seenFrom(gate.Near + gate.Slack + 1)).toEqual(under)
	end)
end)

describe("PlotLabels of a plot that changes", function()
	it("moves with the player to another plot and goes away without one", function()
		Steps.push(harness, { plot = 1 })
		Steps.push(harness, { plot = 3 })
		expect(spot("PenLabel")).toEqual(WorldLayout.plot(3).pen)
		expect(spot("PlateLabel")).toEqual(WorldLayout.plot(3).plate.center)
		expect(label("PenLabel").Enabled).toBe(true)

		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({ values = {}, cleared = { "plot" } })

		for _, name in { "PenLabel", "PlateLabel", "DeliveryLabel" } do
			expect(label(name).Enabled).toBe(false)
		end
	end)
end)

describe("PlotLabels and the camera", function()
	it("looks at no screen from where none of them shows", function()
		Steps.push(harness, { plot = 1 })
		local looks = 0
		harness.toScreen = function(): Vector2?
			looks += 1
			return Vector2.new(600, 400)
		end
		ClientHarness.check(harness)
		expect(looks).toBe(0)

		lookAt(1)
		ClientHarness.check(harness)
		expect(looks).toBeGreaterThan(0)
	end)

	it("comes back only with a gap to what covered it", function()
		local gap = require(UI.Theme).Sizes.WeightMark.Gap
		lookAt(1)
		Steps.push(harness, { plot = 1 })
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(80, 80)
		button.Parent = stage
		local half = require(UI.Theme).Guide.Plot.Size.Y / 2
		local under = button.AbsolutePosition.Y + 80 + half
		local y = under - 1
		harness.toScreen = function(): Vector2?
			return Vector2.new(button.AbsolutePosition.X + 40, y)
		end
		ClientHarness.check(harness)
		expect(label("PlateLabel").Enabled).toBe(false)

		-- Clear of the button, but by less than the gap.
		y = under + 1
		ClientHarness.check(harness)
		expect(label("PlateLabel").Enabled).toBe(false)
		y = under + gap
		ClientHarness.check(harness)
		expect(label("PlateLabel").Enabled).toBe(true)
		-- One that shows stays while nothing touches it.
		y = under + 1
		ClientHarness.check(harness)
		expect(label("PlateLabel").Enabled).toBe(true)
	end)
end)

describe("PlotLabels while playing", function()
	it("hides one that a button would cover", function()
		lookAt(1)
		Steps.push(harness, { plot = 1 })
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(80, 80)
		button.Parent = stage
		harness.toScreen = function(point: Vector3): Vector2?
			local isPlate = point.X == WorldLayout.plot(1).plate.center.x
			return if isPlate then button.AbsolutePosition else Vector2.new(600, 400)
		end
		ClientHarness.check(harness)

		expect(label("PlateLabel").Enabled).toBe(false)
		expect(label("PenLabel").Enabled).toBe(true)
		button:Destroy()
		ClientHarness.check(harness)
		expect(label("PlateLabel").Enabled).toBe(true)
	end)

	it("hides one that a sentence of the HUD would cross, and not an empty one", function()
		lookAt(1)
		Steps.push(harness, { plot = 1 })
		local sentence = Instance.new("TextLabel")
		sentence.BackgroundTransparency = 1
		sentence.Size = UDim2.fromOffset(300, 40)
		sentence.Parent = stage
		harness.toScreen = function(): Vector2?
			return sentence.AbsolutePosition + sentence.AbsoluteSize / 2
		end
		sentence.Text = ""
		ClientHarness.check(harness)
		local isShown = label("PenLabel").Enabled
		sentence.Text = "Step on the gold plate!"
		ClientHarness.check(harness)

		expect({ isShown, label("PenLabel").Enabled }).toEqual({ true, false })
	end)
end)

describe("PlotLabels and a broken cart", function()
	-- What the label over the parked cart does for a player with `coins` at `place`.
	local function shows(coins: number, place: Vector3, repairAt: number?): boolean
		local cage = { value = 0, at = 1000, rate = 0 }
		local cart = {
			index = 5,
			slots = 6,
			mode = "broken",
			cage = cage,
			cageMax = 300,
			repairAt = repairAt,
		}
		harness.ownPosition = place
		Steps.push(harness, { plot = 1, coins = coins, cart = cart })
		ClientHarness.check(harness)
		return label("CartLabel").Enabled
	end
	local RICH, AWAY = 1e6, Vector3.new(WorldLayout.plot(1).plate.center.x, 3, 40)

	it("says where to fix it sooner to who can pay, away from the button that does", function()
		expect(shows(RICH, AWAY, 1020)).toBe(true)
		expect(Probe.shows(label("CartLabel"), "Fix it sooner")).toBe(true)
		expect(spot("CartLabel")).toEqual(WorldLayout.plot(1).cart)
		expect(shows(RICH, Steps.cart, 1020)).toBe(false)
	end)

	it("says nothing to who cannot pay, is not home yet or has a sound cart", function()
		expect(shows(0, AWAY, 1020)).toBe(false)
		expect(shows(RICH, AWAY, nil)).toBe(false)
		Steps.push(harness, Steps.trip(0, { coins = RICH }))
		ClientHarness.check(harness)
		expect(label("CartLabel").Enabled).toBe(false)
	end)
end)

describe("PlotLabels and what the player does", function()
	it("says where to drop only to who carries something", function()
		Steps.push(harness, Steps.trip(0))
		local empty = label("DeliveryLabel").Enabled
		Steps.push(harness, Steps.trip(1))

		expect(empty).toBe(false)
		expect(label("DeliveryLabel").Enabled).toBe(true)
	end)

	it("says nothing to who trains, nor behind the film that takes the HUD away", function()
		local hud = Instance.new("Frame")
		hud.Parent = stage
		screen.destroy()
		screen = require(UI.World.PlotLabels).build(hud, ctx)
		local training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 }
		Steps.push(harness, { plot = 1, training = training })
		ClientHarness.check(harness)
		local trains = label("PenLabel").Enabled
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({ values = {}, cleared = { "training" } })
		ClientHarness.check(harness)
		local rests = label("PenLabel").Enabled
		hud.Visible = false
		ClientHarness.check(harness)

		expect({ trains, rests, label("PenLabel").Enabled }).toEqual({ false, true, false })
	end)

	it("pulses over the delivery zone only while a beast has to get there", function()
		local Motion = require(UI.Motion)
		Steps.push(harness, Steps.trip(0))
		expect(Motion.activeCount()).toBe(0)

		Steps.push(harness, Steps.trip(1))
		expect(Motion.activeCount()).toBe(1)
		screen.destroy()

		expect(Motion.activeCount()).toBe(0)
		expect(harness.viewRoot:FindFirstChild("DeliveryLabel", true)).toBeNil()
	end)
end)
