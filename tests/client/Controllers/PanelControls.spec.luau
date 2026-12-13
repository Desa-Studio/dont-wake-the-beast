--!strict
-- Tests for PanelControls: which panel of the pen is open, at most one at a time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local ARRIVING = table.freeze({ species = "meadow_uncommon" })

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function pushState(values: { [string]: unknown }, cleared: { string }?)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = cleared or {} })
end

describe("PanelControls", function()
	it("opening a panel hides the touch controls and closing it shows them again", function()
		ctx.PanelControls.open("Pen")
		expect(ctx.PanelControls.current()).toBe("Pen")

		ctx.PanelControls.close()

		expect(ctx.PanelControls.current()).toBeNil()
		expect(harness.touchControls).toEqual({ false, true })
	end)

	it("opening another panel closes the first", function()
		local seen: { string } = {}
		ctx.PanelControls.Changed:Connect(function(name: ClientContext.PanelName?)
			table.insert(seen, name or "none")
		end)

		ctx.PanelControls.open("Pen")
		ctx.PanelControls.open("Upgrades")

		expect(ctx.PanelControls.current()).toBe("Upgrades")
		expect(seen).toEqual({ "Pen", "Upgrades" })
		-- The touch controls stay hidden from one panel to the next.
		expect(harness.touchControls).toEqual({ false })
	end)

	it("fullPen opens the full pen prompt and clearing it closes it", function()
		pushState({ fullPen = ARRIVING })
		expect(ctx.PanelControls.current()).toBe("FullPen")

		pushState({}, { "fullPen" })

		expect(ctx.PanelControls.current()).toBeNil()
		expect(harness.touchControls).toEqual({ false, true })
	end)

	it("opening the pen while a beast waits for room opens the full pen prompt", function()
		pushState({ fullPen = ARRIVING })
		ctx.PanelControls.close()

		ctx.PanelControls.open("Pen")

		expect(ctx.PanelControls.current()).toBe("FullPen")
	end)
end)
