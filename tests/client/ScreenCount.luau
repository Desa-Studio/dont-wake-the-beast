--!strict
-- ScreenCount: how loaded the HUD of a device is (spec 011, AA): which pieces it shows and what share of the
-- whole screen they take. A piece is what a player tells apart: a button, a counter, a row of bars, a
-- sentence.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Device = require(ReplicatedStorage.Tests.client.Device)
local Ink = require(ReplicatedStorage.Tests.client.Ink)

export type Count = { read pieces: { string }, read share: number }

-- The screens that hold several pieces, one in each child.
local HOLDERS: { [string]: true } = { PanelButtons = true, SleepBar = true, CartHud = true }
table.freeze(HOLDERS)
-- What a screen is inside of when it slides aside for the chat.
local PASSING: { [string]: true } = { LeftEdge = true }
table.freeze(PASSING)
-- Real px of the side of each square in which the taken part of the screen is counted.
local STEP = 2

local ScreenCount = {}

-- The places of what `object` draws: a panel, a picture or a button whole, and only the letters of a text.
local function collect(object: GuiObject, found: { Rect })
	if not object.Visible or object.AbsoluteSize.X < 1 or object.AbsoluteSize.Y < 1 then
		return
	end
	local from = object.AbsolutePosition
	local rect = Rect.new(from, from + object.AbsoluteSize)
	if object:IsA("TextLabel") and object.Text ~= "" then
		table.insert(found, Ink.of(object, rect))
	elseif
		object:IsA("GuiButton")
		or object:IsA("ImageLabel")
		or object:IsA("ViewportFrame")
		or object.BackgroundTransparency < 1
	then
		table.insert(found, rect)
	end
	for _, child in object:GetChildren() do
		if child:IsA("GuiObject") then
			collect(child, found)
		end
	end
end

-- The share of a screen of `size`, whose useful area starts at `origin`, that `rects` take, each square once.
local function shareOf(rects: { Rect }, origin: Vector2, size: Vector2): number
	local taken: { [number]: true } = {}
	local across, down = math.floor(size.X / STEP), math.floor(size.Y / STEP)
	local count = 0
	for _, rect in rects do
		local from, to = (rect.Min - origin) / STEP, (rect.Max - origin) / STEP
		for y = math.max(0, math.floor(from.Y)), math.min(down, math.ceil(to.Y)) - 1 do
			for x = math.max(0, math.floor(from.X)), math.min(across, math.ceil(to.X)) - 1 do
				local square = y * across + x
				if not taken[square] then
					taken[square] = true
					count += 1
				end
			end
		end
	end
	return count / (across * down)
end

-- What the HUD of `device` shows now.
function ScreenCount.of(device: Device.Device): Count
	local pieces: { string }, rects: { Rect } = {}, {}
	local hud = assert(device.area:FindFirstChild("Hud"), "expected the layer of the HUD")
	local root = assert(hud:FindFirstChild("Root"), "expected its root")
	local function add(object: GuiObject, name: string)
		local before = #rects
		collect(object, rects)
		if #rects > before then
			table.insert(pieces, name)
		end
	end
	local function walk(parent: Instance)
		for _, child in parent:GetChildren() do
			if not child:IsA("GuiObject") or not child.Visible then
				continue
			elseif PASSING[child.Name] then
				walk(child)
			elseif HOLDERS[child.Name] then
				for _, piece in child:GetChildren() do
					if piece:IsA("GuiObject") and piece.Visible then
						-- A button goes by its own name, without its holder's.
						local button = string.match(piece.Name, "^(.+)Holder$")
						add(piece, button or `{child.Name}.{piece.Name}`)
					end
				end
			else
				add(child, child.Name)
			end
		end
	end
	walk(root)
	table.sort(pieces)
	local screen = device.screen
	local origin = device.area.AbsolutePosition - Vector2.new(screen.side, screen.top)
	return { pieces = pieces, share = shareOf(rects, origin, screen.size) }
end

return ScreenCount
