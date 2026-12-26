--!strict
-- Tests for what the specs of the layouts measure with: Contrast, Blocks and Words, and that no state is left out
-- of them. A measure that finds nothing wrong looks the same as one that does not look.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Blocks = require(ReplicatedStorage.Tests.client.Blocks)
local Contrast = require(ReplicatedStorage.Tests.client.Contrast)
local LayoutRun = require(ReplicatedStorage.Tests.client.LayoutRun)
local ScreenStates = require(ReplicatedStorage.Tests.client.ScreenStates)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local Words = require(ReplicatedStorage.Tests.client.Words)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

local stage: ScreenGui

beforeEach(function()
	stage = Stage.mount()
end)

afterEach(function()
	stage:Destroy()
end)

-- White letters with an outline of `color`, drawn as `mode` says.
local function outlined(color: Color3, mode: Enum.ApplyStrokeMode): TextLabel
	local label = Instance.new("TextLabel")
	label.TextColor3 = WHITE
	local outline = Instance.new("UIStroke")
	outline.Color = color
	outline.ApplyStrokeMode = mode
	outline.Parent = label
	label.Parent = stage
	return label
end

describe("Contrast", function()
	it("goes from 1 to 21, as in the guides of the web", function()
		expect(Contrast.between(WHITE, BLACK)).toBeCloseTo(21, 5)
		expect(Contrast.between(WHITE, WHITE)).toBeCloseTo(1, 5)
	end)

	it("is that of the letters with their outline", function()
		expect(Contrast.of(outlined(BLACK, Enum.ApplyStrokeMode.Contextual))).toBeCloseTo(21, 5)
	end)

	it("is the least of a gradient", function()
		local label = outlined(BLACK, Enum.ApplyStrokeMode.Contextual)
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(WHITE, BLACK)
		gradient.Parent = label
		expect(Contrast.of(label)).toBeCloseTo(1, 5)
	end)

	it("is none for an outline around the box", function()
		expect(Contrast.of(outlined(BLACK, Enum.ApplyStrokeMode.Border))).toBe(1)
	end)
end)

describe("Blocks", function()
	-- A screen `name` of the HUD in `root` with a button at `x`.
	local function screenAt(root: Frame, name: string, x: number)
		local screen = Instance.new("Frame")
		screen.Name = name
		screen.BackgroundTransparency = 1
		screen.Size = UDim2.fromScale(1, 1)
		local button = Instance.new("ImageButton")
		button.Position = UDim2.fromOffset(x, 0)
		button.Size = UDim2.fromOffset(100, 50)
		button.Parent = screen
		screen.Parent = root
	end

	-- The root of a layer `name` in `area`.
	local function layerIn(area: Frame, name: string): Frame
		local layer = Instance.new("Frame")
		layer.Name = name
		layer.Parent = area
		local root = Instance.new("Frame")
		root.Name = "Root"
		root.Parent = layer
		return root
	end

	it("throws where App has no layers", function()
		expect(function()
			Blocks.of({ area = stage } :: any)
		end).toThrow("expected the layer Hud")
	end)

	it("gives each piece with the screen that draws it and its place", function()
		local area = Instance.new("Frame")
		local root = layerIn(area, "Hud")
		layerIn(area, "Panel")
		screenAt(root, "One", 0)
		screenAt(root, "Other", 60)
		area.Parent = stage
		task.wait()
		local found = {}
		for _, block in Blocks.of({ area = area } :: any) do
			table.insert(found, { block.screen, block.rect.Min.X, block.rect.Width })
		end
		expect(found).toEqual({ { "One", 0, 100 }, { "Other", 60, 100 } })
	end)
end)

describe("Words", function()
	it("writes the translation and puts the English back", function()
		local label = Instance.new("TextLabel")
		label.Text = "Unlock Swamp first"
		label.Parent = stage
		local restore = Words.put(stage, "es")
		expect(label.Text).toBe("Antes, abre Pantano")
		restore()
		expect(label.Text).toBe("Unlock Swamp first")
	end)

	it("leaves in English what the table does not have", function()
		expect(Words.of("pt", "No such text in the game")).toBe("No such text in the game")
	end)
end)

describe("The halves of the states", function()
	local lists: { [string]: { ScreenStates.State } } =
		{ hud = ScreenStates.hud, panels = ScreenStates.panels }
	for name, states in lists do
		it(`have each state of {name} once`, function()
			local names: { [string]: number } = {}
			for _, part in { "first", "second" } :: { "first" | "second" } do
				for _, state in LayoutRun.half(states, part) do
					names[state.name] = (names[state.name] or 0) + 1
				end
			end
			local wrong = {}
			for _, state in states do
				if names[state.name] ~= 1 then
					table.insert(wrong, state.name)
				end
			end
			expect(#states).toBeGreaterThan(1)
			expect(wrong).toEqual({})
		end)
	end
end)
