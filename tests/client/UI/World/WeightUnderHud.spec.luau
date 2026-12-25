--!strict
-- Tests for WeightIndicator and the HUD: no mark hides under a button, a bar or a counter.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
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
-- How far apart a stud is on the fake screen, in px.
local PX_PER_STUD = 40

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
-- What is on the HUD, over the beast that is straight ahead.
local counter: Frame

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	stage = Stage.mount()
	harness.guiRoot = stage
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = stage
	counter = Instance.new("Frame")
	counter.Position = UDim2.fromOffset(200, 80)
	counter.Size = UDim2.fromOffset(120, 40)
	counter.Parent = holder
	harness.toScreen = function(point: Vector3): Vector2?
		local across = (point.X - harness.here.X) * PX_PER_STUD
		return counter.AbsolutePosition + counter.AbsoluteSize / 2 + Vector2.new(across, 0)
	end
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

-- The names of the beasts with a mark that shows.
local function marked(): { string }
	local found = {}
	for _, mark in stage:QueryDescendants("BillboardGui") do
		local gui = mark :: BillboardGui
		if gui.Enabled and gui.Adornee and gui.Adornee.Parent then
			table.insert(found, gui.Adornee.Parent.Name)
		end
	end
	table.sort(found)
	return found
end

describe("WeightIndicator under the HUD", function()
	it("shows no mark under a counter, and shows it once nothing covers it", function()
		local covered = ClientHarness.beast(harness, "Sleeping", Vector3.zero)
		local clear = ClientHarness.beast(harness, "Sleeping", Vector3.new(12, 0, 0))
		ClientHarness.check(harness)
		expect(marked()).toEqual({ clear.Name })

		counter.Visible = false
		ClientHarness.check(harness)
		local both = { covered.Name, clear.Name }
		table.sort(both)
		expect(marked()).toEqual(both)
	end)

	it("keeps the mark of a beast that the pin of BeastArrow goes over", function()
		ClientHarness.beast(harness, "Sleeping", Vector3.zero)
		require(UI.Hud.HudPieces).float(counter)
		ClientHarness.check(harness)
		expect(#marked()).toBe(1)
	end)

	it("paints a mark again only when it says another thing", function()
		counter.Visible = false
		ClientHarness.beast(harness, "Sleeping", Vector3.zero)
		ClientHarness.check(harness)
		local changes = 0
		for _, gui in stage:QueryDescendants("BillboardGui") do
			for _, piece in gui:GetDescendants() do
				-- The scales are those of its pop and its pulse, which move.
				if not piece:IsA("UIScale") then
					piece.Changed:Connect(function()
						changes += 1
					end)
				end
			end
		end

		for _ = 1, 5 do
			harness.frame:Fire(1)
		end
		task.wait()

		expect(#marked()).toBe(1)
		expect(changes).toBe(0)
	end)
end)

describe("WeightIndicator as the HUD moves", function()
	it("hides a mark in the next frame when the load changes and the HUD grows over it", function()
		counter.Visible = false
		ClientHarness.beast(harness, "Sleeping", Vector3.zero)
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		local cage = { value = 100, at = 1000, rate = 0 }
		local cart = { index = 1, slots = 2, mode = "out", cage = cage, cageMax = 100 }
		listener({ values = { cart = cart }, cleared = {} })
		ClientHarness.check(harness)
		expect(#marked()).toBe(1)

		-- A Sleep bar more moves the bar of the cage down at once.
		ctx.TripControls.CargoChanged:Connect(function()
			counter.Visible = true
		end)
		local bar = { id = "b", species = "meadow_common", value = 90, at = 1000, rate = 0 }
		listener({ values = { trip = { bar } }, cleared = {} })
		harness.frame:Fire(1 / 60)

		expect(marked()).toEqual({})
	end)
end)

describe("WeightIndicator at the edge of another mark", function()
	it(
		"does not have the farther mark come and go as the way between them changes a little",
		function()
			counter.Visible = false
			local mark = require(UI.Theme).Sizes.WeightMark
			local apart = 0
			harness.toScreen = function(point: Vector3): Vector2?
				return Vector2.new(if point.X > harness.here.X + 1 then 400 + apart else 400, 200)
			end
			ClientHarness.beast(harness, "Sleeping", Vector3.zero)
			ClientHarness.beast(harness, "Sleeping", Vector3.new(12, 0, 0))
			-- `gap` is what shows between the outlines of the two.
			local function shownAt(gap: number): number
				apart = mark.Size.X + 2 * mark.Stroke + gap
				ClientHarness.check(harness)
				return #marked()
			end

			-- To come in, it needs the whole gap; to stay, only not to be covered.
			expect(shownAt(mark.Gap - 1)).toBe(1)
			expect(shownAt(mark.Gap + 1)).toBe(2)
			expect(shownAt(mark.Gap - 1)).toBe(2)
			expect(shownAt(1)).toBe(2)
			expect(shownAt(-1)).toBe(1)
			expect(shownAt(1)).toBe(1)
		end
	)
end)
