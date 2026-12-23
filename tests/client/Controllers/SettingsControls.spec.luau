--!strict
-- Tests for SettingsControls: a change is heard and seen at once, reaches the server without the
-- fields the player did not touch, and no late answer or old state undoes it (decision D98).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local SettingsTypes = require(ReplicatedStorage.Shared.Types.Settings)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local SLOW = 1 / 25

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local settings: ClientContext.SettingsControlsController

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.sounds = { Music = "rbxassetid://9118823101" }
	ctx = ClientHarness.boot(harness)
	settings = ctx.SettingsControls
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- The server says what the player has saved.
local function arrive(sound: boolean, music: boolean, effects: string)
	local listener = assert(harness.stateListener, "expected ClientState to listen")
	local values = { settings = { sound = sound, music = music, effects = effects } }
	listener({ values = values, cleared = {} })
end

-- What each request for the settings carried, in order.
local function sent(): { unknown }
	local all = {}
	for _, request in harness.sent do
		if request.name == "SetSettings" then
			table.insert(all, request.args)
		end
	end
	return all
end

local function advance(seconds: number)
	ClientHarness.advance(harness, seconds)
end

local function isMusicOn(): boolean
	for _, player in harness.viewRoot:QueryDescendants("AudioPlayer") do
		if player.Name == "Music" then
			return (player :: AudioPlayer).IsPlaying
		end
	end
	error("expected the music")
end

-- The server refuses every change until the returned function is called.
local function refuse(): () -> ()
	harness.answers.SetSettings = function(): unknown
		return { ok = false, code = "not_ready" }
	end
	return function()
		harness.answers.SetSettings = nil
	end
end

describe("SettingsControls changes", function()
	it("applies a change at once", function()
		arrive(true, true, "Auto")
		local groups = jest.spyOn(ctx.Audio, "setGroups")
		local changes = 0
		settings.Changed:Connect(function()
			changes += 1
		end)

		settings.setSound(false)

		expect(groups).toHaveBeenLastCalledWith(false, true)
		expect(settings.get()).toEqual({ sound = false, music = true, effects = "Auto" })
		expect(changes).toBe(1)
		settings.setMusic(false)
		expect(groups).toHaveBeenLastCalledWith(false, false)
		settings.setEffects("Low")
		expect(settings.detail()).toBe("Low")
	end)

	it("sends the first change at once and groups the rest", function()
		arrive(true, true, "Auto")
		local touches: { SettingsTypes.EffectsChoice } = { "Low", "Auto", "High", "Low", "High" }
		for _, choice in touches do
			settings.setEffects(choice)
			advance(0.1)
		end
		expect(sent()).toEqual({ { effects = "Low" } })

		advance(1)
		advance(1)

		expect(sent()).toEqual({ { effects = "Low" }, { effects = "High" } })
	end)

	it("groups changes of different settings in one request", function()
		arrive(true, true, "Auto")
		settings.setSound(false)
		settings.setMusic(false)
		settings.setEffects("High")
		settings.setEffects("Low")

		advance(1)

		expect(sent()).toEqual({ { sound = false }, { music = false, effects = "Low" } })
	end)
end)

describe("SettingsControls and the panel", function()
	it("asks for nothing when the player chooses what they already have", function()
		arrive(true, true, "Low")
		settings.setEffects("Low")
		settings.setSound(true)
		advance(2)

		expect(sent()).toEqual({})
	end)

	it("sends what is pending when the panel closes", function()
		arrive(true, true, "Auto")
		ctx.PanelControls.open("Settings")
		settings.setSound(false)
		settings.setMusic(false)

		ctx.PanelControls.close()

		expect(sent()).toEqual({ { sound = false }, { music = false } })
		advance(2)
		expect(#sent()).toBe(2)
	end)

	it("sends what is pending when another panel takes its place", function()
		arrive(true, true, "Auto")
		ctx.PanelControls.open("Settings")
		settings.setSound(false)
		settings.setMusic(false)

		ctx.PanelControls.open("Upgrades")

		expect(sent()).toEqual({ { sound = false }, { music = false } })
	end)
end)

describe("SettingsControls and the server", function()
	it("sends only what the player changed before the settings arrive", function()
		expect(settings.isLoaded()).toBe(false)
		settings.setSound(false)
		expect(sent()).toEqual({ { sound = false } })

		-- The server laid it over the saved ones.
		arrive(false, false, "Low")

		expect(settings.isLoaded()).toBe(true)
		expect(settings.get()).toEqual({ sound = false, music = false, effects = "Low" })
		advance(2)
		expect(#sent()).toBe(1)
	end)

	it("keeps an early change the server was not ready for, and sends it when it is", function()
		local accept = refuse()
		settings.setSound(false)
		advance(2)
		advance(2)
		advance(2)
		expect(#sent()).toBe(3)
		accept()

		arrive(true, false, "Low")
		advance(0.1)

		expect(settings.get()).toEqual({ sound = false, music = false, effects = "Low" })
		expect(#sent()).toBe(4)
		expect(sent()[4]).toEqual({ sound = false })
	end)
end)

describe("SettingsControls and old news", function()
	it("does not let an old answer undo a newer change", function()
		arrive(true, true, "Auto")
		local waiting: { thread } = {}
		harness.answers.SetSettings = function(): unknown
			table.insert(waiting, coroutine.running())
			return coroutine.yield()
		end
		settings.setSound(false)

		-- Not answered yet: an older state says otherwise, but brings news of the music.
		arrive(true, false, "Auto")
		expect(settings.get()).toEqual({ sound = false, music = false, effects = "Auto" })

		-- On again, waiting for its turn, when the first change is answered and echoed.
		settings.setSound(true)
		task.spawn(waiting[1], { ok = true, value = true })
		arrive(false, false, "Auto")
		expect(settings.get().sound).toBe(true)

		advance(1)
		task.spawn(waiting[2], { ok = true, value = true })
		arrive(true, false, "Auto")
		expect(settings.get().sound).toBe(true)
		-- Nothing of its own is left: from here on, what the server says goes.
		arrive(false, true, "High")
		expect(settings.get()).toEqual({ sound = false, music = true, effects = "High" })
	end)

	it("ignores a state that is not three settings", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		jest.spyOn(Log, "warn").mockImplementation(function() end)

		arrive(true, false, "Ultra")

		expect(settings.isLoaded()).toBe(false)
		expect(settings.get()).toEqual({ sound = true, music = true, effects = "Auto" })
	end)
end)

describe("SettingsControls when the server refuses", function()
	it("sends again a change the server refused", function()
		arrive(true, true, "Auto")
		local accept = refuse()
		settings.setSound(false)
		expect(settings.get().sound).toBe(false)
		advance(1.5)
		expect(#sent()).toBe(1)
		accept()

		advance(0.6)
		advance(10)

		expect(sent()).toEqual({ { sound = false }, { sound = false } })
		expect(settings.get().sound).toBe(false)
	end)

	it("stops after three refusals and takes it along with the next change", function()
		arrive(true, true, "Auto")
		local accept = refuse()
		settings.setSound(false)
		for _ = 1, 10 do
			advance(2)
		end
		expect(#sent()).toBe(3)
		-- What the server still has does not undo it either.
		arrive(true, true, "Auto")
		expect(settings.get().sound).toBe(false)
		accept()

		settings.setMusic(false)

		expect(#sent()).toBe(4)
		expect(sent()[4]).toEqual({ sound = false, music = false })
	end)
end)

describe("SettingsControls and the music", function()
	it("keeps the music quiet until the settings arrive", function()
		expect(isMusicOn()).toBe(false)
		advance(4)
		expect(isMusicOn()).toBe(false)

		arrive(true, true, "Auto")

		expect(isMusicOn()).toBe(true)
	end)

	it("plays the music after five seconds without the settings", function()
		advance(4.9)
		expect(isMusicOn()).toBe(false)
		advance(0.2)
		expect(isMusicOn()).toBe(true)
	end)

	it("does not play a muted music for a player who comes back", function()
		advance(1)
		arrive(true, false, "Auto")
		advance(10)

		expect(isMusicOn()).toBe(false)
	end)
end)

describe("SettingsControls and the effects", function()
	it("tells every view the detail", function()
		local views = { ctx.BeastView, ctx.PenView, ctx.GateView, ctx.Effects } :: { any }
		local told = {}
		for index, view in views do
			told[index] = jest.spyOn(view, "setDetail")
		end

		arrive(true, true, "Low")
		for _, spy in told do
			expect(spy).toHaveBeenCalledTimes(1)
			expect(spy).toHaveBeenLastCalledWith("Low")
		end

		settings.setEffects("High")
		for _, spy in told do
			expect(spy).toHaveBeenLastCalledWith("High")
		end
	end)

	it("drops in Auto on a slow device, tells it once and sends nothing", function()
		arrive(true, true, "Auto")
		local told = jest.spyOn(ctx.Effects, "setDetail")
		local changes = 0
		settings.Changed:Connect(function()
			changes += 1
		end)

		for _ = 1, 30 / SLOW do
			harness.frame:Fire(SLOW)
		end

		expect(settings.detail()).toBe("Low")
		expect(settings.get().effects).toBe("Auto")
		expect(told).toHaveBeenCalledTimes(1)
		expect(changes).toBe(1)
		expect(sent()).toEqual({})
	end)

	it("starts low on a device set to low quality", function()
		ClientHarness.destroy(harness)
		jest.resetModules()
		harness = ClientHarness.new()
		harness.savedQuality = 2

		ctx = ClientHarness.boot(harness)

		expect(ctx.SettingsControls.detail()).toBe("Low")
	end)
end)

-- The game runs for `seconds` in frames of `frame` seconds.
local function run(seconds: number, frame: number)
	for _ = 1, math.round(seconds / frame) do
		harness.frame:Fire(frame)
	end
end

describe("SettingsControls and a window without the focus", function()
	local focused: boolean

	beforeEach(function()
		focused = true
		-- Reason: only these tests need a window, so the harness has none.
		(ctx.deps :: any).isFocused = function(): boolean
			return focused
		end
		arrive(true, true, "Auto")
		run(16, 1 / 60)
	end)

	it("measures nothing while the window is not focused", function()
		focused = false
		run(10, 1 / 15)

		expect(settings.detail()).toBe("High")
	end)

	it("measures nothing in the first second back", function()
		run(5, 1 / 15)
		expect(settings.detail()).toBe("High")
		focused = false
		run(1, 1 / 15)
		focused = true

		run(0.9, 1 / 15)
		expect(settings.detail()).toBe("High")
		run(5, 1 / 15)
		expect(settings.detail()).toBe("Low")
	end)
end)

describe("SettingsControls before Roblox first tells of the focus", function()
	it("forgets what it measured in a window that did not have it", function()
		-- The player went to another window while the game loaded, and nothing told of that.
		local focus: boolean? = nil
		-- Reason: only these tests need a window, so the harness has none.
		(ctx.deps :: any).isFocused = function(): boolean?
			return focus
		end
		arrive(true, true, "Auto")
		run(30, 1 / 15)
		expect(settings.detail()).toBe("Low")

		focus = true
		run(1, 1 / 60)
		expect(settings.detail()).toBe("High")
		run(30, 1 / 15)
		expect(settings.detail()).toBe("Low")
	end)
end)
