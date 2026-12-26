--!strict
-- Tests for SettingsPanel: what the player reads and presses in the settings (decision D98).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Effects = require(ReplicatedStorage.Shared.Config.Effects)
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

local THEME = require(StarterPlayer.StarterPlayerScripts.Client.UI.Theme).Settings
local CHOICES = { "Auto", "High", "Low" }
table.freeze(CHOICES)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local watch: Probe.Watch
local screen: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	watch = Probe.watch()
	local Panels = StarterPlayer.StarterPlayerScripts.Client.UI.Panels
	screen = require(Panels.SettingsPanel).build(stage, ctx)
	ctx.PanelControls.open("Settings")
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- Every setting, with the pajamas on.
local function all(sound: boolean, music: boolean, effects: string): { [string]: unknown }
	return { sound = sound, music = music, effects = effects, pajamas = true }
end

local function arrive(sound: boolean, music: boolean, effects: string)
	local listener = assert(harness.stateListener, "expected ClientState to listen")
	listener({ values = { settings = all(sound, music, effects) }, cleared = {} })
end

local function press(name: string)
	Probe.handlers(watch, screen.instance, name).activate(nil)
end

local function piece(name: string): Instance
	return assert(screen.instance:FindFirstChild(name, true), `expected a piece named {name}`)
end

-- What the switch `name` reads.
local function word(name: string): string
	return table.concat(Probe.texts(piece(name)), " ")
end

-- The choices of effects with the check of the one that is on.
local function lit(): { string }
	local found = {}
	for _, choice in CHOICES do
		local check = piece(`{choice}Button`):FindFirstChild("ChosenCheck", true)
		assert(check and check:IsA("GuiObject"), `expected the check of {choice}`)
		if check.Visible then
			table.insert(found, choice)
		end
	end
	return found
end

describe("SettingsPanel", function()
	it("shows what is on", function()
		arrive(false, true, "Low")

		expect(word("SoundSwitch")).toBe("Off")
		expect(word("MusicSwitch")).toBe("On")
		for _, text in { "Sound", "Music", "Beast effects" } do
			expect(Probe.shows(screen.instance, text)).toBe(true)
		end
	end)

	it("lights the chosen effect", function()
		arrive(true, true, "Low")
		expect(lit()).toEqual({ "Low" })
		expect(Probe.shows(screen.instance, "Fewer effects, smoother game.")).toBe(true)

		press("HighButton")
		expect(lit()).toEqual({ "High" })
		expect(Probe.shows(screen.instance, "All the sparkles!")).toBe(true)

		press("AutoButton")
		expect(lit()).toEqual({ "Auto" })
		expect(Probe.shows(screen.instance, "Auto picks the best for your device.")).toBe(true)
	end)
end)

describe("SettingsPanel in Auto", function()
	it("says that Auto went down to Low", function()
		arrive(true, true, "Auto")
		expect(Probe.shows(screen.instance, "Auto picked Low to keep it smooth.")).toBe(false)

		local frame = 0.2
		for _ = 1, (Effects.WarmupSeconds + Effects.SlowSeconds) / frame + 2 do
			harness.frame:Fire(frame)
		end

		expect(Probe.shows(screen.instance, "Auto picked Low to keep it smooth.")).toBe(true)
		expect(lit()).toEqual({ "Auto" })
	end)
end)

describe("SettingsPanel and its rows", function()
	it("shows every row without scrolling, on a phone too", function()
		screen.destroy()
		local layer = Instance.new("Frame")
		layer.Parent = stage
		local Panels = StarterPlayer.StarterPlayerScripts.Client.UI.Panels
		screen = require(Panels.SettingsPanel).build(layer, ctx)
		-- The layers of App on a phone, on a tablet at its scale and on the PC.
		for _, size in { Vector2.new(832, 395), Vector2.new(1024, 709), Vector2.new(1627, 866) } do
			layer.Size = UDim2.fromOffset(size.X, size.Y)
			task.wait()
			task.wait()
			local rows = piece("Rows")
			assert(rows:IsA("ScrollingFrame"), "expected the list of the rows")
			-- The canvas is never smaller than the window: what is left over is measured on the last row.
			local last = piece("PajamasRow")
			assert(last:IsA("GuiObject"), "expected the last row")
			local bottom = last.AbsolutePosition.Y + last.AbsoluteSize.Y + THEME.Gap
			local spare = rows.AbsolutePosition.Y + rows.AbsoluteWindowSize.Y - bottom
			expect(spare).toBeGreaterThan(1)
		end
	end)

	it("changes each setting from its own control", function()
		arrive(true, true, "Auto")

		press("SoundSwitch")
		expect(ctx.SettingsControls.get()).toEqual(all(false, true, "Auto"))
		press("MusicSwitch")
		expect(ctx.SettingsControls.get().music).toBe(false)
		press("LowButton")
		expect(ctx.SettingsControls.get().effects).toBe("Low")
		expect(word("SoundSwitch")).toBe("Off")
		expect(word("MusicSwitch")).toBe("Off")
	end)

	it("says it is loading until the settings arrive, and works meanwhile", function()
		expect(Probe.shows(screen.instance, "Loading…")).toBe(true)

		press("MusicSwitch")
		expect(word("MusicSwitch")).toBe("Off")
		arrive(true, true, "High")

		expect(Probe.shows(screen.instance, "Loading…")).toBe(false)
		expect(lit()).toEqual({ "High" })
	end)
end)

-- The player did `rebirths` rebirths.
local function reborn(rebirths: number)
	local listener = assert(harness.stateListener, "expected ClientState to listen")
	listener({ values = { rebirths = rebirths }, cleared = {} })
end

describe("SettingsPanel and the vibration", function()
	it("is on until the player turns it off", function()
		arrive(true, true, "Auto")
		expect(Probe.shows(screen.instance, "Vibration")).toBe(true)
		expect(word("VibrationSwitch")).toBe("On")
		-- No row wears the letter of a picture that is not uploaded.
		expect(screen.instance:FindFirstChild("Tile", true)).toBeNil()

		press("VibrationSwitch")

		expect(ctx.SettingsControls.get().vibration).toBe(false)
		expect(word("VibrationSwitch")).toBe("Off")
	end)
end)

describe("SettingsPanel and the pajamas", function()
	it("says neither thing until it knows of the rebirths", function()
		expect((piece("PajamasSwitch") :: GuiObject).Visible).toBe(false)
		expect((piece("PajamasLock") :: GuiObject).Visible).toBe(false)
	end)

	it("says how to earn them until the first rebirth, and has no switch", function()
		arrive(true, true, "Auto")
		reborn(0)

		expect((piece("PajamasSwitch") :: GuiObject).Visible).toBe(false)
		expect((piece("PajamasLock") :: GuiObject).Visible).toBe(true)
		expect(Probe.shows(screen.instance, "Rebirth to earn them!")).toBe(true)
	end)

	it("puts them on and takes them off once they are earned", function()
		arrive(true, true, "Auto")
		reborn(1)

		expect((piece("PajamasSwitch") :: GuiObject).Visible).toBe(true)
		expect((piece("PajamasLock") :: GuiObject).Visible).toBe(false)
		expect(word("PajamasSwitch")).toBe("On")
		press("PajamasSwitch")
		expect(ctx.SettingsControls.get().pajamas).toBe(false)
		expect(word("PajamasSwitch")).toBe("Off")
	end)
end)
