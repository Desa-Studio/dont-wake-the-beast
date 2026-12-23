--!strict
-- Tests for WeightIndicator: a mark over each sleeping beast near the camera that says whether the
-- local player would bring it home asleep, just in time or not at all.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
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
local Theme = require(UI.Theme)
-- 340 studs behind the delivery zone of plot 1, whose center is at x = -161, z = 25, and far from
-- the beasts the game's own server puts in Meadow.
local FROM_PLOT_1 = Vector3.new(-161, 3, 25 + 340)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	stage = Stage.mount()
	harness.guiRoot = stage
	harness.here, harness.ownPosition = FROM_PLOT_1, FROM_PLOT_1
	ctx = ClientHarness.boot(harness)
	screen = require(UI.World.WeightIndicator).build(stage, ctx)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = { plot = 1 }, cleared = {} })
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- A sleeping beast of `species`, `x` studs to the side of the camera.
local function sleeper(species: string, x: number): Model
	local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(x, 0, 0))
	model:SetAttribute("Species", species)
	return model
end

local function billboards(): { BillboardGui }
	local folder = stage:FindFirstChild("WeightMarks")
	local found = {}
	for _, child in if folder then folder:GetChildren() else {} do
		if child:IsA("BillboardGui") then
			table.insert(found, child)
		end
	end
	return found
end

-- The name of the one icon a mark shows, or nil.
local function iconOf(mark: BillboardGui): string?
	local icons = mark:FindFirstChild("Icons", true)
	for _, icon in if icons then icons:GetChildren() else {} do
		if icon:IsA("GuiObject") and icon.Visible then
			return icon.Name
		end
	end
	return nil
end

-- What each shown mark says and which icon it shows, by the species of the beast it is over.
local function marks(): { [string]: string }
	local found = {}
	for _, mark in billboards() do
		local model = mark.Adornee and mark.Adornee.Parent
		local text = mark:FindFirstChild("Text", true)
		if mark.Enabled and model and text and text:IsA("TextLabel") then
			found[tostring(model:GetAttribute("Species"))] = `{text.Text}/{iconOf(mark)}`
		end
	end
	return found
end

describe("WeightIndicator marks", function()
	it(
		"shows Easy, Risky or Too heavy with its icon over each sleeping beast near the camera",
		function()
			sleeper("meadow_common", 0)
			sleeper("meadow_rare", 5)
			sleeper("meadow_epic", -5)
			ClientHarness.check(harness)

			expect(marks()).toEqual({
				meadow_common = "Easy/Reach",
				meadow_rare = "Risky/Tight",
				meadow_epic = "Too heavy/Heavy",
			})
		end
	)

	it("hides the mark of a beast that is not Sleeping", function()
		local model = sleeper("meadow_common", 0)
		ClientHarness.check(harness)
		expect(marks()).toEqual({ meadow_common = "Easy/Reach" })

		model:SetAttribute("State", "Carried")
		ClientHarness.check(harness)

		expect(marks()).toEqual({})
	end)
end)

describe("WeightIndicator over the beast", function()
	-- How high over the middle of the server's body the mark of `model` is.
	local function liftOf(model: Model): number
		for _, mark in billboards() do
			if mark.Enabled and mark.Adornee == model.PrimaryPart then
				return mark.StudsOffset.Y
			end
		end
		error("expected a mark")
	end

	it("clears the top of the tallest beast, and is where it was over a low one", function()
		local low, tall = sleeper("meadow_common", 0), sleeper("canyon_legendary", 9)
		local large = sleeper("canyon_epic", -9)
		large:SetAttribute("Size", "Large")
		ClientHarness.check(harness)

		expect(liftOf(low)).toBe(Theme.Sizes.WeightMark.Lift)
		for _, model in { tall, large } do
			local drawing = assert(ctx.BeastView.drawingOf(model), "expected a drawing")
			local middle, size = drawing:GetBoundingBox()
			local top = middle.Y + size.Y / 2 - drawing:GetPivot().Y
			local wanted = math.max(Theme.Sizes.WeightMark.Lift, top + BeastLook.MarkClear)
			expect(liftOf(model)).toBeCloseTo(wanted, 1)
		end
		expect(liftOf(tall) > Theme.Sizes.WeightMark.Lift + 2).toBe(true)
	end)
end)

describe("WeightIndicator and the size", function()
	it("marks a large beast by its own weight", function()
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		-- As far from plot 4 as the band of Snorehorn, but to the side.
		local home = WorldLayout.plot(4).delivery.center
		local spot = Vector3.new(home.x + 366, 3, home.z)
		harness.here, harness.ownPosition = spot, spot
		listener({ values = { plot = 4, speed = 150 }, cleared = {} })
		local model = sleeper("meadow_rare", 0)
		ClientHarness.check(harness)
		expect(marks()).toEqual({ meadow_rare = "Easy/Reach" })

		model:SetAttribute("Size", "Large")
		ClientHarness.check(harness)
		expect(marks()).toEqual({ meadow_rare = "Risky/Tight" })
	end)
end)

-- Canyon, but outside its strip, far from the beasts of the game's own server.
local CANYON = Vector3.new(300, 3, -900)
local LEVELS = { Pen = 4, Feeder = 5, CalmKit = 3, SoftGrip = 5, Cage = 5, Suspension = 5 }

-- A player of plot 4 in Canyon with the third cart out, with `values` on top.
local function setOut(values: { [string]: unknown })
	harness.here, harness.ownPosition = CANYON, CANYON
	local cage = { value = 325, at = 1000, rate = 0 }
	local all: { [string]: unknown } = {
		plot = 4,
		speed = 12600,
		upgrades = LEVELS,
		calmCharges = 5,
		cart = { index = 3, slots = 4, mode = "out", cage = cage, cageMax = 325 },
	}
	for name, value in values do
		all[name] = value
	end
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = all, cleared = {} })
end

-- The bars of `count` beasts of `species` and `size` the local player carries, at `sleep`.
local function carrying(count: number, species: string, sleep: number, size: string?): unknown
	local bars = {}
	for index = 1, count do
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(30, 0, 0))
		model:SetAttribute("Species", species)
		model:SetAttribute("Size", size)
		model:SetAttribute("Carrier", harness.userId)
		local id = model:GetAttribute("BeastId")
		bars[index] = { id = id, species = species, value = sleep, at = 1000, rate = 0 }
	end
	return bars
end

describe("WeightIndicator and the load", function()
	it("stops saying Easy of the one that would break the cart", function()
		setOut({})
		sleeper("canyon_rare", 0)
		ClientHarness.check(harness)
		expect(marks()).toEqual({ canyon_rare = "Easy/Reach" })

		setOut({ trip = carrying(3, "canyon_rare", 60) })
		ClientHarness.check(harness)
		expect(marks()).toEqual({ canyon_rare = "Too heavy/Heavy" })
	end)

	it("counts the size of what the player carries", function()
		setOut({})
		sleeper("canyon_common", 0)
		setOut({ trip = carrying(3, "canyon_rare", 90, "Small") })
		ClientHarness.check(harness)
		expect(marks()).toEqual({ canyon_common = "Easy/Reach" })

		for _, model in harness.serverRoot:GetChildren() do
			if model:GetAttribute("State") == "Carried" then
				model:SetAttribute("Size", "Large")
			end
		end
		ClientHarness.check(harness)
		expect(marks()).toEqual({ canyon_common = "Risky/Tight" })
	end)

	it("counts the bars as they are now and the Calms that are left", function()
		setOut({})
		sleeper("canyon_common", 0)
		setOut({ trip = carrying(3, "canyon_common", 25) })
		ClientHarness.check(harness)
		expect(marks()).toEqual({ canyon_common = "Risky/Tight" })

		setOut({ calmCharges = 9 })
		ClientHarness.check(harness)
		expect(marks()).toEqual({ canyon_common = "Easy/Reach" })
	end)
end)

describe("WeightIndicator on the screen", function()
	-- Has each beast drawn at (`x` of its place) px across the screen for each stud.
	local function project(pxPerStud: number)
		harness.toScreen = function(point: Vector3): Vector2?
			return Vector2.new((point.X - harness.here.X) * pxPerStud, 100)
		end
	end

	it("leaves out the marks that would cover a nearer one, and shows those that fit", function()
		project(20)
		sleeper("meadow_common", 0)
		sleeper("meadow_rare", 5)
		sleeper("meadow_epic", 12)
		ClientHarness.check(harness)

		-- 100 px apart they would overlap; 240 px apart they do not.
		expect(marks()).toEqual({ meadow_common = "Easy/Reach", meadow_epic = "Too heavy/Heavy" })
	end)

	it("shows no mark over a beast behind the camera", function()
		harness.toScreen = function(_point: Vector3): Vector2?
			return nil
		end
		sleeper("meadow_common", 0)
		ClientHarness.check(harness)

		expect(marks()).toEqual({})
	end)

	it("is smaller on a phone, with letters a child still reads", function()
		screen.destroy()
		local layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(832, 395)
		layer.Parent = stage
		screen = require(UI.World.WeightIndicator).build(layer, ctx)
		sleeper("meadow_common", 0)
		ClientHarness.check(harness)

		local mark = billboards()[1]
		local full = Theme.Sizes.WeightMark
		local scale = mark.Size.X.Offset / full.Size.X
		expect(mark.Size.X.Offset).toBeLessThanOrEqual(120)
		expect(full.Text * scale).toBeGreaterThanOrEqual(12)
	end)
end)

describe("WeightIndicator and the Speed", function()
	it("recomputes a mark when the Speed changes (E13)", function()
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		-- 439.6 studs from the delivery zone of plot 4, as from the band of Thundernap, but to the
		-- side, far from the beasts the game's own server puts in Meadow.
		local home = WorldLayout.plot(4).delivery.center
		local spot = Vector3.new(home.x + 439.6, 3, home.z)
		harness.here, harness.ownPosition = spot, spot
		listener({ values = { plot = 4 }, cleared = {} })
		sleeper("meadow_epic", 0)
		ClientHarness.check(harness)
		expect(marks()).toEqual({ meadow_epic = "Too heavy/Heavy" })

		listener({ values = { speed = 700 }, cleared = {} })
		ClientHarness.check(harness)

		expect(marks()).toEqual({ meadow_epic = "Risky/Tight" })
	end)

	it("reads a Speed that is not a finite number of 0 or more as a new player's", function()
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		sleeper("meadow_rare", 0)

		for _, broken in { 0 / 0, -5, math.huge } do
			listener({ values = { speed = broken }, cleared = {} })
			ClientHarness.check(harness)
			expect(marks()).toEqual({ meadow_rare = "Risky/Tight" })
		end
	end)
end)

describe("WeightIndicator upkeep", function()
	it("shows no mark while the player has no plot", function()
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({ values = {}, cleared = { "plot" } })
		sleeper("meadow_common", 0)

		ClientHarness.check(harness)

		expect(marks()).toEqual({})
	end)

	it("reuses its billboards instead of making new ones", function()
		local first = sleeper("meadow_common", 0)
		sleeper("meadow_rare", 5)
		ClientHarness.check(harness)
		local made = #billboards()

		first:Destroy()
		sleeper("meadow_epic", -5)
		ClientHarness.check(harness)

		expect(made).toBe(2)
		expect(#billboards()).toBe(made)
	end)
end)

describe("WeightIndicator with a cart", function()
	it("counts half the weight with the cart out and repaints only on change", function()
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		local texts = { reach = "Easy/Reach", tight = "Risky/Tight", heavy = "Too heavy/Heavy" }
		local rare = BeastRegistry.get("meadow_rare")
		local home = WorldLayout.plot(1).delivery.center
		local distance = (Vector2.new(FROM_PLOT_1.X, FROM_PLOT_1.Z) - Vector2.new(home.x, home.z)).Magnitude
		local halved =
			MovementRules.indicator(0, CartRules.loadWeight(rare.weight), rare.sleepDrain, distance)
		sleeper("meadow_rare", 0)
		ClientHarness.check(harness)
		local inArms = marks()

		listener({
			values = {
				cart = {
					index = 1,
					slots = 2,
					mode = "out",
					cage = { value = 100, at = 1000, rate = 0 },
					cageMax = 100,
				},
			},
			cleared = {},
		})
		ClientHarness.check(harness)
		local inCart = marks()
		local write = jest.spyOn(require(UI.Primitives.Layers), "write")
		ClientHarness.check(harness)

		expect(inArms).toEqual({ meadow_rare = "Risky/Tight" })
		expect(halved).never.toBe("tight")
		expect(inCart).toEqual({ meadow_rare = texts[halved] })
		expect(#write.mock.calls).toBe(0)
	end)
end)
