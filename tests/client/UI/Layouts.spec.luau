--!strict
-- Layouts: each state of each screen, mounted by the real App on the screen of four devices: every
-- button is whole, apart from the others and large enough for a finger, and every text can be read.
-- A state that fails names the piece and the device; one with `pending` waits for the task it names.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local DeviceFind = require(ReplicatedStorage.Tests.client.DeviceFind)
local ScreenStates = require(ReplicatedStorage.Tests.client.ScreenStates)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)

local beforeAll = JestGlobals.beforeAll
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- The gallery of pieces only shows in Studio, no player sees it, and it is the dearest screen to build.
jest.mock(StarterPlayer.StarterPlayerScripts.Client.UI.Gallery, function()
	return {
		build = function()
			return { instance = Instance.new("Frame"), destroy = function() end }
		end,
	} :: any
end)

-- A notice leaves on its own by the clock of the PC, and a busy one measures it while it shrinks: here it
-- stays longer than any state takes.
jest.mock(StarterPlayer.StarterPlayerScripts.Client.UI.Theme, function()
	local theme =
		table.clone(jest.requireActual(StarterPlayer.StarterPlayerScripts.Client.UI.Theme) :: any)
	theme.Motion = table.clone(theme.Motion)
	theme.Motion.Toast = table.clone(theme.Motion.Toast)
	theme.Motion.Toast.Seconds = 60
	return theme
end)

type Device = Device.Device
type Piece = Device.Piece
type State = ScreenStates.State

-- The devices, in the order in which each state goes through them.
local DEVICES = { "Phone", "Notch", "Tablet", "Desktop" }
table.freeze(DEVICES)
-- The layers of App on each device, in their own px, as measured in Studio: the specs of the HUD use
-- them too.
local LAYERS: { [string]: Vector2 } = {
	Phone = Vector2.new(832, 395),
	Notch = Vector2.new(936, 413),
	Tablet = Vector2.new(1050, 727),
	Desktop = Vector2.new(1627, 866),
}
table.freeze(LAYERS)
local LAYER_TOLERANCE = 2
-- Real px: the side of what a finger hits without aiming and the letters a child reads on a phone.
local MIN_TOUCH = 44
local MIN_LETTERS = 12
-- Longer than any window or button takes to come in.
local SETTLE_SECONDS = 0.45
-- Milliseconds for mounting every state on every device: 96 states take about 110 s in the cloud, and more
-- when it is busy.
local MOUNT_TIMEOUT = 200000

-- What is wrong, by rule and then by device: one line per piece.
type Findings = { [string]: { [string]: { string } } }

local findings: Findings = {}
local layers: { [string]: { [string]: Vector2 } } = {}

local function note(rule: string, device: string, line: string)
	local byDevice = findings[rule] or {}
	findings[rule] = byDevice
	local lines = byDevice[device] or {}
	byDevice[device] = lines
	table.insert(lines, line)
end

-- Whether what the player can press of `one` and of `other` is over the same place.
local function covers(one: Piece, other: Piece): boolean
	return one.group == other.group
		and one.seen ~= nil
		and other.seen ~= nil
		and Device.shared(one.seen, other.seen) ~= nil
end

-- What leaves on its own before anything comes over it: the name of a biome is said at its entrance, far from
-- the barrier at its end.
local PASSING = "ZoneName"

-- The screen of the HUD that `piece` belongs to.
local function screenOf(piece: Piece): string?
	return string.match(piece.name, "^/([^/ ]+)")
end

-- Whether `button`, of one screen of the HUD, is over the letters or the bar of another one. What a screen puts
-- on its own button is its own business.
local function hides(button: Piece, piece: Piece): boolean
	local isRead = piece.isText or string.match(piece.name, "/ProgressBar$") ~= nil
	return isRead
		and button.group == "Hud"
		and piece.group == "Hud"
		and screenOf(button) ~= screenOf(piece)
		and screenOf(piece) ~= PASSING
		and button.seen ~= nil
		and Device.shared(button.seen, piece.ink) ~= nil
end

-- Notes whether `piece`, a button, a window or a list, leaves the screen of `device` or what holds it.
local function checkEdges(name: string, state: string, device: Device, piece: Piece)
	local screen = Rect.new(Vector2.zero, device.area.AbsoluteSize)
	if piece.spills then
		note("window", name, `{state}: {piece.name}`)
	end
	-- What a list scrolls is out of the screen until it comes.
	if not piece.scrolls and not Device.isInside(piece.rect, screen) then
		note("screen", name, `{state}: {piece.name}`)
	end
end

-- Notes what is wrong with the button `pieces[index]` for a finger.
local function checkButton(name: string, state: string, pieces: { Piece }, index: number)
	local piece = pieces[index]
	local line = `{state}: {piece.name}`
	local size = Vector2.new(piece.rect.Width, piece.rect.Height)
	if math.min(size.X, size.Y) < MIN_TOUCH - 0.5 then
		note("touch", name, `{line} is {math.round(size.X)} x {math.round(size.Y)}`)
	end
	for other = index + 1, #pieces do
		if pieces[other].isButton and covers(piece, pieces[other]) then
			note("apart", name, `{line} and {pieces[other].name}`)
		end
	end
	for _, other in pieces do
		if hides(piece, other) then
			note("read", name, `{line} and {other.name}`)
		end
	end
end

-- Whether the player sees on `device` the piece `name`: the name of an object, or a text in quotes.
local function isThere(device: Device, pieces: { Piece }, name: string): boolean
	if string.sub(name, 1, 1) ~= '"' then
		return Device.isShown(device, name)
	end
	for _, piece in pieces do
		if piece.isText and string.sub(piece.name, -#name) == name then
			return true
		end
	end
	return false
end

-- Notes what `state` says the player sees on `device` and does not, and the other way round. App leaves
-- out a screen that fails to build, and a screen that is not there breaks no other rule.
local function checkShown(name: string, state: State, device: Device, pieces: { Piece })
	if state.panel then
		local current = device.ctx.PanelControls.current()
		if current ~= state.panel then
			note("shown", name, `{state.name}: {current or "nothing"} is open`)
		end
		local hasButton = false
		for _, piece in pieces do
			hasButton = hasButton or (piece.isButton and piece.group == "Window")
		end
		if not hasButton then
			note("shown", name, `{state.name}: no button in the window`)
		end
	elseif state.shows == nil then
		note("shown", name, `{state.name} does not say what it shows`)
	end
	for _, piece in state.shows or {} do
		if not isThere(device, pieces, piece) then
			note("shown", name, `{state.name}: no {piece}`)
		end
	end
	for _, piece in state.hides or {} do
		if isThere(device, pieces, piece) then
			note("shown", name, `{state.name}: {piece} shows`)
		end
	end
end

-- Notes everything else that is wrong on `device`, which is in `state`.
local function check(name: string, state: string, device: Device, pieces: { Piece })
	for index, piece in pieces do
		if piece.isButton then
			checkButton(name, state, pieces, index)
		end
		if piece.isButton or piece.isHolder then
			checkEdges(name, state, device, piece)
		end
		if piece.isText then
			if not piece.fits then
				note("fits", name, `{state}: {piece.name}`)
			end
			if piece.letters < MIN_LETTERS - 0.05 then
				local px = string.format("%.1f", piece.letters)
				note("letters", name, `{state}: {piece.name} has {px} px`)
			end
		end
		local list = device.screen.list
		if list and piece.group == "Hud" and Device.shared(piece.rect, list) then
			note("list", name, `{state}: {piece.name}`)
		end
		for _, control in device.screen.touch do
			if piece.group == "Hud" and Device.shared(piece.rect, control) then
				note("thumbs", name, `{state}: {piece.name}`)
			end
		end
	end
end

-- Notes which of the pieces `state` wants apart are one over another on `device`.
local function checkApart(name: string, state: State, device: Device)
	local found: { { name: string, rect: Rect } } = {}
	for _, wanted in state.apart or {} do
		local rect = DeviceFind(device, wanted)
		if rect then
			for _, other in found do
				if Device.shared(rect, other.rect) then
					note("clear", name, `{state.name}: {wanted} and {other.name}`)
				end
			end
			table.insert(found, { name = wanted, rect = rect })
		end
	end
end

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
	for index, name in devices do
		Device.show(device, Device.Screens[name])
		if index == 1 then
			task.wait(SETTLE_SECONDS)
		end
		layers[name] = Device.layers(device)
		local pieces = Device.pieces(device)
		checkShown(name, state, device, pieces)
		check(name, state.name, device, pieces)
		checkApart(name, state, device)
	end
	device.destroy()
end

beforeAll(function()
	for _, state in ScreenStates.all do
		if state.pending == nil then
			checkState(state)
		end
	end
end, MOUNT_TIMEOUT)

-- Each rule: what the player gets, by the name `check` gives it.
local RULES: { { read name: string, read rule: string } } = {
	{ name = "shows what each state is about", rule = "shown" },
	{ name = "keeps every button, window and list inside the screen", rule = "screen" },
	{ name = "covers no button with another", rule = "apart" },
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
}
table.freeze(RULES)

describe("Layouts", function()
	it("skips no state", function()
		local skipped = {}
		for _, state in ScreenStates.all do
			if state.pending then
				table.insert(skipped, `{state.name} waits for {state.pending}`)
			end
		end
		expect(skipped).toEqual({})
	end)

	it("knows what every state shows", function()
		local mute = {}
		for _, state in ScreenStates.all do
			if state.shows == nil or #state.shows == 0 then
				table.insert(mute, state.name)
			end
		end
		expect(mute).toEqual({})
	end)
end)

for name, size in LAYERS do
	describe(`Layouts on {name}`, function()
		it("gives App the layers measured in Studio", function()
			for _, layer in { "Hud", "Panel" } do
				local found = assert(layers[name], "expected a mounted device")[layer]
				expect(math.abs(found.X - size.X)).toBeLessThanOrEqual(LAYER_TOLERANCE)
				expect(math.abs(found.Y - size.Y)).toBeLessThanOrEqual(LAYER_TOLERANCE)
			end
		end)

		for _, rule in RULES do
			it(rule.name, function()
				local byDevice = findings[rule.rule] or {}
				expect(table.concat(byDevice[name] or {}, " | ")).toBe("")
			end)
		end
	end)
end
