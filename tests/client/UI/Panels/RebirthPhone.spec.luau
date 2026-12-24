--!strict
-- Tests for RebirthPanel on a phone: all of it shows whole, in letters that can be read.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local TEXTS = Copy.Panels.Rebirth
local CONFIRM = "Sure? All your coins will be gone, bought ones too."

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local watch: Probe.Watch

local function pushState(values: { [string]: unknown })
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = {} })
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	watch = Probe.watch()
	-- What a screen of 667 x 375 leaves for the layer of the panels.
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(832, 395)
	layer.Parent = stage
	screen = require(UI.Panels.RebirthPanel).build(layer, ctx)
	ctx.PanelControls.open("Rebirth")
	pushState({ speed = 10000, coins = 1000000, rebirths = 1 })
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

describe("RebirthPanel on a phone", function()
	it("keeps what is lost, what is kept and the button whole, without scrolling", function()
		Stage.rest(stage)

		for _, name in { "Now", "Upcoming", "Lose", "Keep", "Body" } do
			local piece = assert(screen.instance:FindFirstChild(name, true), `expected {name}`)
			expect({ name = name, outside = Probe.outside(piece) }).toEqual({
				name = name,
				outside = {},
			})
		end
		expect(screen.instance:FindFirstChildWhichIsA("ScrollingFrame", true)).toBeNil()
	end)

	it("writes what goes and what stays in letters of one size", function()
		Stage.rest(stage)

		local strip = assert(screen.instance:FindFirstChild("Strip", true), "expected the strip")
		local tall: { [string]: number } = {}
		for _, piece in strip:GetDescendants() do
			if piece:IsA("TextLabel") and piece.Name == "Text" then
				tall[piece.Text] = piece.TextBounds.Y
			end
		end
		local line = tall[TEXTS.LoseItems.Speed]
		expect(tall).toEqual({
			[TEXTS.Lose] = line,
			[TEXTS.LoseItems.Speed] = line,
			[TEXTS.LoseItems.Coins] = line,
			[TEXTS.LoseItems.Upgrades] = line,
			[TEXTS.Keep] = line,
			[TEXTS.KeepItems] = 2 * line,
		})
	end)
end)

describe("RebirthPanel on a phone, at its moments", function()
	it("keeps Confirm and its warning whole", function()
		Probe.handlers(watch, screen.instance, "RebirthButton").activate(nil)
		Stage.rest(stage)

		expect(Probe.buttonText(screen.instance, "RebirthButton")).toBe("Confirm")
		expect(Probe.shows(screen.instance, CONFIRM)).toBe(true)
		local body = assert(screen.instance:FindFirstChild("Body", true), "expected the body")
		expect(Probe.outside(body)).toEqual({})
		for _, piece in body:GetDescendants() do
			if piece:IsA("TextLabel") and piece.Text == CONFIRM then
				expect(piece.TextFits).toBe(true)
			end
		end
	end)

	it("keeps what it says after the last rebirth whole", function()
		-- The rebirth closes the window, and the player opens it again once it is gone.
		pushState({ rebirths = #Rebirth.Steps })
		local window = assert(screen.instance:FindFirstChild("Window", true), "expected a window")
		assert(window:IsA("Frame"), "expected the frame of a window")
		expect(Stage.waitFor(function()
			return not window.Visible
		end)).toBe(true)
		ctx.PanelControls.open("Rebirth")
		Stage.rest(stage)

		local max = assert(screen.instance:FindFirstChild("Max", true), "expected the last words")
		expect(Probe.outside(max)).toEqual({})
		local icon = assert(max:FindFirstChild("Drawing", true), "expected the drawing")
		assert(max:IsA("GuiObject") and icon:IsA("GuiObject"), "expected pieces of the interface")
		local above = icon.AbsolutePosition.Y - max.AbsolutePosition.Y
		expect(above).toBeLessThan(max.AbsoluteSize.Y / 4)
	end)
end)
