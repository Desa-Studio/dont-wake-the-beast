--!strict
-- Tests for the contracts of the sprint 7 controllers (R001-T087): CollectionControls,
-- SettingsControls and Moments boot with the others and ask for nothing, and the new refusals have
-- words. What each controller does is tested by the tasks that fill them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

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

describe("Sprint 7 controllers", function()
	it("boots every controller of sprint 7", function()
		local collection, settings = ctx.CollectionControls, ctx.SettingsControls
		expect(collection.name).toBe("CollectionControls")
		expect(settings.name).toBe("SettingsControls")
		expect(ctx.Moments.name).toBe("Moments")

		expect(collection.isLoaded()).toBe(false)
		expect(collection.view()).toEqual({ obtained = {}, claimed = {} })
		expect(settings.isLoaded()).toBe(false)
		expect(settings.get()).toEqual({
			sound = true,
			music = true,
			effects = "Auto",
			pajamas = true,
		})
		expect(settings.detail()).toBe("High")
		expect(ClientHarness.sentNames(harness)).toEqual({})
	end)

	it("has a signal for everything the screens follow", function()
		local signals = {
			ctx.CollectionControls.Changed,
			ctx.CollectionControls.Claimed,
			ctx.CollectionControls.Refused,
			ctx.SettingsControls.Changed,
		} :: { any }
		for _, signal in signals do
			expect(type(signal.Connect)).toBe("function")
		end
	end)

	it("takes the detail and the volumes from the settings", function()
		expect(function()
			ctx.PenView.setDetail("Low")
			ctx.Effects.setDetail("Low")
			ctx.Audio.setGroups(false, true)
		end).never.toThrow()
	end)
end)

describe("The harness of the client", function()
	it("knows the device through the doubles of the harness", function()
		local deps = ctx.deps
		local changes = 0
		local onPreferredInput = assert(deps.onPreferredInput, "expected the signal of the device")
		local stop = onPreferredInput(function()
			changes += 1
		end)

		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Gamepad)
		stop()
		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Touch)

		expect(changes).toBe(1)
		local preferredInput = assert(deps.preferredInput, "expected the device")
		local savedQuality = assert(deps.savedQuality, "expected the quality of the device")
		local keyText = assert(deps.keyText, "expected the names of the keys")
		expect(preferredInput()).toBe(Enum.PreferredInput.Touch)
		expect(savedQuality()).toBeNil()
		expect(keyText(Enum.KeyCode.E)).toBe("E")
	end)
end)

describe("Refusal.text", function()
	local function text(group: string, code: string): string
		return require(StarterPlayer.StarterPlayerScripts.Client.UI.Refusal).text(group, code)
	end

	it("has words for the two new refusals", function()
		expect(text("Collection", "incomplete")).toBe("Catch every beast there first!")
		expect(text("Collection", "already_claimed")).toBe("You already got this reward.")
	end)

	it("says something for any code of any group", function()
		expect(text("Collection", "server_error")).toBe("Something went wrong. Try again.")
		expect(text("Nobody", "no_coins")).toBe("Something went wrong. Try again.")
		expect(text("Economy", "rate_limited")).toBe("Slow down! Try again.")
		expect(text("Nobody", "in_progress")).toBe("Slow down! Try again.")
	end)
end)
