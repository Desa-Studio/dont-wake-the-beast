--!strict
-- LayoutRules: what may be wrong with the pieces a screen shows on a device, for the specs of the layouts:
-- each rule notes the piece and the state in a book, by device.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Blocks = require(ReplicatedStorage.Tests.client.Blocks)
local Device = require(ReplicatedStorage.Tests.client.Device)
local DeviceFind = require(ReplicatedStorage.Tests.client.DeviceFind)
local FingerRules = require(ReplicatedStorage.Tests.client.FingerRules)
local ScreenStates = require(ReplicatedStorage.Tests.client.ScreenStates)

type Device = Device.Device
type Piece = Device.Piece
type State = ScreenStates.State

-- Real px: the side of what a finger hits without aiming and the letters a child reads on a phone.
local MIN_TOUCH = 44
local MIN_LETTERS = 12
-- What the accessibility guides of the web ask of large letters.
local MIN_CONTRAST = 3
-- The share of a line that is empty over its capital letters, and under them.
local LEADING = 0.12

-- What is wrong, by rule and then by device: one line per piece.
export type Book = { [string]: { [string]: { string } } }

-- Where what `LayoutRules.look` finds goes.
local book: Book = {}

local function note(rule: string, device: string, line: string)
	local byDevice = book[rule] or {}
	book[rule] = byDevice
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
	if piece.group == "Edge" then
		-- That of a film covers the whole screen on purpose: a touch anywhere ends it.
		local corner = -Vector2.new(device.screen.side, device.screen.top)
		screen = Rect.new(corner, corner + device.screen.size)
	end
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

-- Where the letters of `piece` are drawn: a line leaves room over and under them.
local function lettersIn(piece: Piece): Rect
	local spare = Vector2.new(0, math.min(piece.letters * LEADING, piece.ink.Height / 2))
	return Rect.new(piece.ink.Min + spare, piece.ink.Max - spare)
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
			local screen = Rect.new(Vector2.zero, device.area.AbsoluteSize)
			if not piece.scrolls and not Device.isInside(lettersIn(piece), screen) then
				note("screen", name, `{state}: {piece.name}`)
			end
			if piece.contrast < MIN_CONTRAST then
				local ratio = string.format("%.1f", piece.contrast)
				note("contrast", name, `{state}: {piece.name} has {ratio}`)
			end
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

-- How much of the smaller of two blocks the other may cover: a sticker sticks out a little of its own.
local GRAZE = 0.05

-- The share of the smaller of two blocks that the other covers: 0 for two of the same screen.
local function shareCovered(one: Blocks.Block, other: Blocks.Block): number
	local shared = if one.screen ~= other.screen then Device.shared(one.rect, other.rect) else nil
	if shared == nil then
		return 0
	end
	local least = math.min(one.rect.Width * one.rect.Height, other.rect.Width * other.rect.Height)
	return shared.Width * shared.Height / least
end

-- Notes which blocks of two screens of the HUD are one over another on `device`.
local function checkBlocks(name: string, state: string, device: Device)
	local blocks = Blocks.of(device)
	for index, one in blocks do
		for at = index + 1, #blocks do
			local other = blocks[at]
			local share = shareCovered(one, other)
			if share > GRAZE then
				local pair = `{one.screen}/{one.name} and {other.screen}/{other.name}`
				note("over", name, `{state}: {pair} {math.round(share * 100)}%`)
			end
		end
	end
end

-- Notes what is wrong with the texts of `device`, which say it in `language`.
local function checkWords(name: string, state: string, pieces: { Piece }, language: string)
	for _, piece in pieces do
		if piece.isText and not piece.fits then
			note("words", name, `{language} {state}: {piece.name} is cut`)
		elseif piece.isText and piece.letters < MIN_LETTERS - 0.05 then
			local px = string.format("%.1f", piece.letters)
			note("words", name, `{language} {state}: {piece.name} has {px} px`)
		end
	end
end

local LayoutRules = {}

LayoutRules.book = book

function LayoutRules.look(name: string, state: State, device: Device)
	local pieces = Device.pieces(device)
	checkShown(name, state, device, pieces)
	check(name, state.name, device, pieces)
	checkApart(name, state, device)
	for _, line in FingerRules.covered(device) do
		note("finger", name, `{state.name}: {line}`)
	end
	-- A panel goes over the HUD on purpose.
	if device.ctx.PanelControls.current() == nil then
		checkBlocks(name, state.name, device)
	end
end

function LayoutRules.lookAtWords(name: string, state: State, device: Device, language: string)
	checkWords(name, state.name, Device.pieces(device), language)
	if device.ctx.PanelControls.current() == nil then
		checkBlocks(name, `{language} {state.name}`, device)
	end
end

return LayoutRules
