--!strict
-- Tests for WeightIndicator: a mark over each sleeping beast near the camera that says whether the
-- local player would bring it home asleep, just in time or not at all.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local WeightSteps = require(ReplicatedStorage.Tests.client.UI.World.WeightSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local Theme = require(UI.Theme)
-- 340 studs behind the delivery zone of plot 1, whose center is at x = -161, z = 25.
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

local function marks(): { [string]: string }
	return WeightSteps.marks(stage)
end

describe("WeightIndicator and the Calms", function()
	it("says Risky while the Calms that are left bring it home", function()
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		sleeper("meadow_epic", 0)
		listener({ values = { calmCharges = 5 }, cleared = {} })
		ClientHarness.check(harness)
		expect(marks()).toEqual({ meadow_epic = "Risky/Tight" })

		listener({ values = { calmCharges = 0 }, cleared = {} })
		ClientHarness.check(harness)
		expect(marks()).toEqual({ meadow_epic = "Too heavy/Heavy" })
	end)
end)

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

	it("outlives the character, at whose spawn the engine empties the PlayerGui", function()
		local holder = stage:FindFirstChild("WeightMarks")
		assert(holder and holder:IsA("ScreenGui"), "expected a holder that the engine can keep")
		expect(holder.ResetOnSpawn).toBe(false)
	end)

	it("shows none behind the film that takes the HUD away", function()
		local hud = Instance.new("Frame")
		hud.Parent = stage
		screen.destroy()
		screen = require(UI.World.WeightIndicator).build(hud, ctx)
		sleeper("meadow_common", 0)
		ClientHarness.check(harness)
		local before = marks()
		hud.Visible = false
		ClientHarness.check(harness)

		expect(before).toEqual({ meadow_common = "Easy/Reach" })
		expect(marks()).toEqual({})
	end)

	it("hides the mark of a beast that is not Sleeping", function()
		local model = sleeper("meadow_common", 0)
		ClientHarness.check(harness)
		expect(marks()).toEqual({ meadow_common = "Easy/Reach" })

		model:SetAttribute("State", "Carried")
		ClientHarness.check(harness)

		expect(marks()).toEqual({})
	end)
end)

-- Has the player run where they are, which the beasts within NoticeDistance hear.
local function run()
	local root = ClientHarness.character(harness, harness.userId, harness.here)
	root.AssemblyLinearVelocity = Vector3.new(0, 0, 22)
	ctx.Input.ActionBegan:Fire("Sprint")
	ClientHarness.check(harness)
	ClientHarness.check(harness)
end

describe("WeightIndicator over a beast that heard the player", function()
	-- How far the mark over the only beast turns at most in a moment.
	local function turn(): number
		local mark = WeightSteps.billboards(stage)[1]
		local whole = mark and mark:FindFirstChild("Whole")
		assert(whole and whole:IsA("GuiObject") and mark.Enabled, "expected a mark")
		local most = 0
		for _ = 1, 30 do
			harness.frame:Fire(1 / 60)
			most = math.max(most, math.abs(whole.Rotation))
		end
		return most
	end

	it("says so and trembles until the beast forgets", function()
		sleeper("meadow_common", 8)
		ClientHarness.check(harness)
		expect(turn()).toBe(0)

		run()
		expect(turn()).toBeGreaterThan(0.5)
		expect(marks()).toEqual({ meadow_common = "It heard you!/Sound" })

		ctx.Input.ActionEnded:Fire("Sprint")
		harness.clock:advance(TripConfig.NoticeSeconds + 1)
		ClientHarness.check(harness)
		expect(turn()).toBe(0)
		expect(marks()).toEqual({ meadow_common = "Easy/Reach" })
	end)
end)

describe("WeightIndicator over the beast", function()
	-- How high over the middle of the server's body the mark of `model` is, whatever the camera does.
	local function liftOf(model: Model): number
		for _, mark in WeightSteps.billboards(stage) do
			if mark.Enabled and mark.Adornee == model.PrimaryPart then
				expect(mark.StudsOffset).toBe(Vector3.zero)
				return mark.StudsOffsetWorldSpace.Y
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
			-- From the server's body and not from the drawing: a colossus stands higher than its body.
			local body = assert(model.PrimaryPart, "expected a body")
			local top = middle.Y + size.Y / 2 - body.Position.Y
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

-- Has each beast drawn at (`x` of its place) px across the screen for each stud.
local function project(pxPerStud: number)
	harness.toScreen = function(point: Vector3): Vector2?
		return Vector2.new((point.X - harness.here.X) * pxPerStud, 100)
	end
end

describe("WeightIndicator on the screen", function()
	it("leaves out the marks that would cover a nearer one, and shows those that fit", function()
		project(20)
		sleeper("meadow_common", 0)
		sleeper("meadow_rare", 5)
		sleeper("meadow_epic", 12)
		ClientHarness.check(harness)

		-- 100 px apart they would overlap; 240 px apart they do not.
		expect(marks()).toEqual({ meadow_common = "Easy/Reach", meadow_epic = "Too heavy/Heavy" })
	end)

	it("counts how wide each mark is: one that says it heard takes more", function()
		project(15)
		sleeper("meadow_common", 0)
		-- 195 px away: room for two marks of the weight, and not for a wider one. Too far to hear.
		sleeper("meadow_rare", 13)
		ClientHarness.check(harness)
		expect(marks().meadow_common).toBe("Easy/Reach")
		expect(marks().meadow_rare).toBeDefined()

		run()
		expect(marks()).toEqual({ meadow_common = "It heard you!/Sound" })
	end)

	it("keeps the mark that shows until the other beast is clearly nearer", function()
		project(20)
		sleeper("meadow_common", 0)
		sleeper("meadow_rare", 5)
		local start = harness.here
		local function shownAt(studs: number): string
			harness.ownPosition = start + Vector3.new(studs, 0, 0)
			ClientHarness.check(harness)
			local names = {}
			for name in marks() do
				table.insert(names, name)
			end
			return table.concat(names, " ")
		end

		expect(shownAt(1)).toBe("meadow_common")
		-- Half a stud past the middle, back and forth: no change.
		expect(shownAt(3)).toBe("meadow_common")
		expect(shownAt(4)).toBe("meadow_rare")
		expect(shownAt(2)).toBe("meadow_rare")
		expect(shownAt(1)).toBe("meadow_common")
	end)
end)

describe("WeightIndicator and the camera", function()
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

		local mark = WeightSteps.billboards(stage)[1]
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
		-- side.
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
		local made = #WeightSteps.billboards(stage)

		first:Destroy()
		sleeper("meadow_epic", -5)
		ClientHarness.check(harness)

		expect(made).toBe(2)
		expect(#WeightSteps.billboards(stage)).toBe(made)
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
