--!strict
-- LayoutRun: mounts states of the screens with the real App on the screen of four devices and tells what is
-- wrong on each, by the rules of LayoutRules. A state that fails names the piece and the device; one with
-- `pending` waits for the task it names. The states go in four specs, by halves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local LayoutRules = require(ReplicatedStorage.Tests.client.LayoutRules)
local ScreenStates = require(ReplicatedStorage.Tests.client.ScreenStates)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local Words = require(ReplicatedStorage.Tests.client.Words)

local beforeAll = JestGlobals.beforeAll
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local CLIENT = StarterPlayer.StarterPlayerScripts.Client

type Device = Device.Device
type State = ScreenStates.State

-- The devices, in the order in which each state goes through them.
local DEVICES = { "Small", "Notch", "Tablet", "Desktop" }
table.freeze(DEVICES)
-- A window of a PC goes only through the states that ask for it.
-- The longer of the two translations of each text: what fits then, fits in both.
local LANGUAGE: Words.Language = "longest"
-- The phones scale the same and the PC more: what can be read on these two in another language, can be on
-- the others.
local TRANSLATED = { "Small", "Tablet" }
table.freeze(TRANSLATED)
-- The layers of App on each device, in their own px, as measured in Studio, but for the smallest phone,
-- which is worked out as those: the specs of the HUD use them too.
local LAYERS: { [string]: Vector2 } = {
	Small = Vector2.new(800, 350),
	Notch = Vector2.new(936, 413),
	Tablet = Vector2.new(1050, 727),
	Narrow = Vector2.new(1025, 836),
	Desktop = Vector2.new(1627, 866),
}
table.freeze(LAYERS)
local LAYER_TOLERANCE = 2
-- How long the pieces take to come in here, where only how they end counts: some 200 screens are measured.
local AT_ONCE = TweenInfo.new(0.01)
-- Milliseconds for mounting the states of a spec on every device: some 60 take about 55 s in the cloud, and
-- more when it is busy.
local MOUNT_TIMEOUT = 200000

local layers: { [string]: { [string]: Vector2 } } = {}

-- Presses the button at `path`: its name or, inside another piece, "Choice0.SellButton".
local function press(watch: Probe.Watch, device: Device, path: string)
	local root: Instance, names = device.area, string.split(path, ".")
	for index = 1, #names - 1 do
		root = assert(root:FindFirstChild(names[index], true), `expected {names[index]}`)
	end
	Probe.handlers(watch, root, names[#names]).activate(nil)
	ClientHarness.advance(device.harness, 0.5)
end

-- Mounts `state` once and takes it to every device that has it.
local function checkState(state: State)
	jest.resetModules()
	local watch = Probe.watch()
	local devices = state.on or DEVICES
	local device = Device.mount(ClientHarness.new(), Device.Screens[devices[1]])
	state.seed(device.harness)
	if state.panel then
		device.ctx.PanelControls.open(state.panel)
	end
	for _, path in state.press or {} do
		press(watch, device, path)
	end
	for _, name in devices do
		Device.show(device, Device.Screens[name])
		-- What a device has and the one before had not comes in now.
		Stage.still(device.area)
		layers[name] = Device.layers(device)
		LayoutRules.look(name, state, device)
		if table.find(TRANSLATED, name) then
			local restore = Words.put(device.area, LANGUAGE)
			-- One frame for the engine to lay them out.
			task.wait()
			LayoutRules.lookAtWords(name, state, device, LANGUAGE)
			restore()
		end
	end
	device.destroy()
end

-- Each rule: what the player gets, by the name `check` gives it.
local RULES: { { read name: string, read rule: string } } = {
	{ name = "shows what each state is about", rule = "shown" },
	{ name = "keeps every button, window and list inside the screen", rule = "screen" },
	{ name = "covers no button with another", rule = "apart" },
	{ name = "draws no hand over another button", rule = "finger" },
	{ name = "keeps apart what each state wants apart", rule = "clear" },
	{ name = "covers no text nor bar of the HUD with the button of another screen", rule = "read" },
	{
		name = "keeps every button and list inside its window and every clipping parent",
		rule = "window",
	},
	{ name = "gives every button 44 real px", rule = "touch" },
	{ name = "keeps the thumbstick and the jump button free", rule = "thumbs" },
	{ name = "keeps the HUD out from under Roblox's list of players", rule = "list" },
	{ name = "fits every text", rule = "fits" },
	{ name = "shows no text under 12 real px", rule = "letters" },
	{ name = "sets every text apart", rule = "contrast" },
	{ name = "puts no piece of the HUD over another, with no panel open", rule = "over" },
	{ name = "says it whole in Spanish and Portuguese", rule = "words" },
}
table.freeze(RULES)

local LayoutRun = {}

-- One of the two halves of `states`. Each goes in a spec file of its own: a file is the
-- least that a group of the suite can hold, and all of the states in one took over a minute (tools/lib/CloudSuite).
function LayoutRun.half(states: { State }, part: "first" | "second"): { State }
	local half: { State } = {}
	local rest = if part == "first" then 1 else 0
	for index, state in states do
		if index % 2 == rest then
			table.insert(half, state)
		end
	end
	return half
end

-- The gallery of pieces only shows in Studio, no player sees it, and it is the dearest screen to build. And a
-- notice leaves on its own by the clock of the PC, and a busy one measures it while it shrinks: here it stays
-- longer than any state takes. The motions are over at once.
local function mockScreens()
	jest.mock(CLIENT.UI.Gallery, function()
		return {
			build = function()
				return { instance = Instance.new("Frame"), destroy = function() end }
			end,
		} :: any
	end)
	jest.mock(CLIENT.UI.Theme, function()
		local theme = table.clone(jest.requireActual(CLIENT.UI.Theme) :: any)
		theme.Motion = table.clone(theme.Motion)
		for name, value in theme.Motion do
			if typeof(value) == "TweenInfo" then
				theme.Motion[name] = AT_ONCE
			end
		end
		theme.Motion.Toast = table.clone(theme.Motion.Toast)
		theme.Motion.Toast.Seconds = 60
		return theme
	end)
end

-- Whether any of `states` goes on the device `name`.
local function isUsed(states: { State }, name: string): boolean
	for _, state in states do
		if table.find(state.on or DEVICES, name) then
			return true
		end
	end
	return false
end

-- What `states` say of themselves.
local function describeStates(title: string, states: { State })
	describe(title, function()
		it("skips no state", function()
			local skipped = {}
			for _, state in states do
				if state.pending then
					table.insert(skipped, `{state.name} waits for {state.pending}`)
				end
			end
			expect(skipped).toEqual({})
		end)

		it("knows what every state shows", function()
			local mute = {}
			for _, state in states do
				if state.shows == nil or #state.shows == 0 then
					table.insert(mute, state.name)
				end
			end
			expect(mute).toEqual({})
		end)
	end)
end

-- What was found on the device `name`, whose layers are of `size`.
local function describeDevice(title: string, name: string, size: Vector2)
	describe(`{title} on {name}`, function()
		it("gives App its layers", function()
			for _, layer in { "Hud", "Panel" } do
				local found = assert(layers[name], "expected a mounted device")[layer]
				expect(math.abs(found.X - size.X)).toBeLessThanOrEqual(LAYER_TOLERANCE)
				expect(math.abs(found.Y - size.Y)).toBeLessThanOrEqual(LAYER_TOLERANCE)
			end
		end)

		for _, rule in RULES do
			it(rule.name, function()
				local byDevice = LayoutRules.book[rule.rule] or {}
				expect(table.concat(byDevice[name] or {}, " | ")).toBe("")
			end)
		end
	end)
end

-- The tests of `states`, once each of them has been on every device.
function LayoutRun.of(title: string, states: { State })
	mockScreens()
	beforeAll(function()
		for _, state in states do
			if state.pending == nil then
				checkState(state)
			end
		end
	end, MOUNT_TIMEOUT)
	describeStates(title, states)
	for name, size in LAYERS do
		if isUsed(states, name) then
			describeDevice(title, name, size)
		end
	end
end

return LayoutRun
