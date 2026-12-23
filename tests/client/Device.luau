--!strict
-- Device: mounts the real App on the screen of a real device, for the specs that check what a player
-- sees there: the area Roblox leaves under its top bar and between the notches, at the scale App gives
-- it, with the thumbstick and the jump button of Roblox where a touch screen has them. The spec calls
-- `jest.resetModules()` before each mount and `destroy` after it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local TextService = game:GetService("TextService")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

-- `top`: px the bar of Roblox takes, 59 on every screen. `side`: px of notch at each side.
-- `touch`: the thumbstick and the jump button of Roblox, in real px of the useful area; none on the PC.
export type Screen = {
	read size: Vector2,
	read top: number,
	read side: number,
	read touch: { Rect },
}

export type Device = {
	read screen: Screen,
	read harness: ClientHarness.Harness,
	read ctx: ClientContext.ClientContext,
	-- The useful area of the screen, where the layers of App are.
	read area: Frame,
	read destroy: () -> (),
}

-- What is drawn, in real px: after the scale and after every size constraint.
export type Piece = {
	read name: string,
	read rect: Rect,
	read isButton: boolean,
	read isText: boolean,
	-- "Hud", "Panel" for what is over it, or "Window" for what is in the panel that is open.
	read group: string,
	-- The part of it that no parent clips, which is nothing for what a list has scrolled away.
	read seen: Rect?,
	-- Whether it leaves its window or a parent that clips it and does not scroll there.
	read spills: boolean,
	-- For a text: the px of its letters and whether all of it shows.
	read letters: number,
	read fits: boolean,
}

-- The parents of a piece: what clips it, the edges it may not cross and its group.
type Place = { group: string, seen: Rect?, edges: { Rect }, path: string }

local BAR = 59
-- Measured in Studio with the Device Simulator: iPhone 7, iPhone 13 and iPad of sixth generation.
local SCREENS: { [string]: Screen } = {
	Phone = {
		size = Vector2.new(667, 375),
		top = BAR,
		side = 0,
		touch = { Rect.new(29, 223, 103, 297), Rect.new(571, 226, 641, 296) },
	},
	Notch = {
		size = Vector2.new(844, 390),
		top = BAR,
		side = 47,
		touch = { Rect.new(29, 237, 103, 311), Rect.new(654, 240, 724, 310) },
	},
	Tablet = {
		size = Vector2.new(1024, 768),
		top = BAR,
		side = 0,
		touch = { Rect.new(58, 524, 206, 672), Rect.new(853, 500, 973, 620) },
	},
	Desktop = { size = Vector2.new(1920, 1080), top = BAR, side = 0, touch = {} },
}
table.freeze(SCREENS)
-- Development tools and pictures: no player reads or presses them.
local SKIPPED = { "Gallery", "TouchGui", "Glyph", "Tile" }
table.freeze(SKIPPED)
-- No text of the interface has more lines.
local MOST_LINES = 6
-- A piece may stick out this much by rounding.
local ROUNDING = 1

local Device = {}

Device.Screens = SCREENS

-- Roblox's jump button, where the HUD looks for it.
local function buildJump(area: Frame, rect: Rect)
	local parent: Instance = area
	for _, name in { "TouchGui", "TouchControlFrame", "JumpButton" } do
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.BackgroundTransparency = 1
		frame.Size = UDim2.fromScale(1, 1)
		if name == "JumpButton" then
			frame.Position = UDim2.fromOffset(rect.Min.X, rect.Min.Y)
			frame.Size = UDim2.fromOffset(rect.Width, rect.Height)
		end
		frame.Parent = parent
		parent = frame
	end
end

-- Mounts the real App on the useful area of `screen`, for a player who touches it if it is touched.
function Device.mount(harness: ClientHarness.Harness, screen: Screen): Device
	local stage = Stage.mount()
	local area = Instance.new("Frame")
	area.Name = "UsefulArea"
	area.Size = UDim2.fromOffset(screen.size.X - 2 * screen.side, screen.size.Y - screen.top)
	area.Parent = stage
	local jump = screen.touch[2]
	if jump then
		buildJump(area, jump)
		harness.preferredInput = Enum.PreferredInput.Touch
	end
	harness.guiRoot = area
	local ctx = ClientHarness.boot(harness)
	local App: ClientContext.AppInterface =
		require(StarterPlayer.StarterPlayerScripts.Client.UI.App)
	App.init(ctx)
	App.start()
	-- One wait for the sizes the pieces follow, another for the engine to lay them out.
	task.wait()
	task.wait()
	return table.freeze({
		screen = screen,
		harness = harness,
		ctx = ctx,
		area = area,
		destroy = function()
			stage:Destroy()
			ClientHarness.destroy(harness)
		end,
	})
end

-- The size of each layer of App in its own px, by its name.
function Device.layers(device: Device): { [string]: Vector2 }
	local sizes = {}
	for _, layer in device.area:GetChildren() do
		local root = layer:FindFirstChild("Root")
		local scale = root and root:FindFirstChildOfClass("UIScale")
		if root and root:IsA("GuiObject") and scale then
			sizes[layer.Name] = root.AbsoluteSize / scale.Scale
		end
	end
	return sizes
end

local function rectOf(object: GuiObject, origin: Vector2): Rect
	local from = object.AbsolutePosition - origin
	return Rect.new(from, from + object.AbsoluteSize)
end

-- The part `one` and `other` share, or nil when they do not touch.
function Device.shared(one: Rect, other: Rect): Rect?
	local left, top = math.max(one.Min.X, other.Min.X), math.max(one.Min.Y, other.Min.Y)
	local right, bottom = math.min(one.Max.X, other.Max.X), math.min(one.Max.Y, other.Max.Y)
	return if right - left > ROUNDING and bottom - top > ROUNDING
		then Rect.new(left, top, right, bottom)
		else nil
end

-- Whether `inner` is whole inside `outer`.
function Device.isInside(inner: Rect, outer: Rect): boolean
	return inner.Min.X >= outer.Min.X - ROUNDING
		and inner.Min.Y >= outer.Min.Y - ROUNDING
		and inner.Max.X <= outer.Max.X + ROUNDING
		and inner.Max.Y <= outer.Max.Y + ROUNDING
end

-- The px of the letters of `label`. The engine gives the height of the whole text, not its lines: the
-- fewest that keep each under the largest size allowed, which no UIScale changes, and under the width
-- it was given.
local function lettersOf(label: TextLabel): number
	local bounds = label.TextBounds
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
	local largest = if limit then limit.MaxTextSize else math.huge
	local params = Instance.new("GetTextBoundsParams")
	params.Text = label.Text
	params.Font = label.FontFace
	params.Width = math.huge
	local lines = 1
	while lines < MOST_LINES do
		local size = bounds.Y / lines
		params.Size = math.max(1, size)
		local wide = TextService:GetTextBoundsAsync(params).X
		if size <= largest + ROUNDING and wide <= lines * label.AbsoluteSize.X + 2 * ROUNDING then
			break
		end
		lines += 1
	end
	return bounds.Y / lines
end

-- What `place` is for the children of `object`.
local function placeIn(object: GuiObject, rect: Rect, place: Place): Place
	local edges = place.edges
	local seen = place.seen
	if object:IsA("ScrollingFrame") then
		-- What does not fit scrolls up and down, so only its sides are edges.
		seen = if seen then Device.shared(seen, rect) else nil
		local sides = Rect.new(rect.Min.X, -math.huge, rect.Max.X, math.huge)
		edges = { sides }
	elseif object.ClipsDescendants or object.Name == "Window" then
		seen = if seen and object.ClipsDescendants then Device.shared(seen, rect) else seen
		edges = table.clone(edges)
		table.insert(edges, rect)
	end
	return {
		group = if object.Name == "Window" then "Window" else place.group,
		seen = seen,
		edges = edges,
		path = if place.path == ""
				or object:IsA("GuiButton")
				or object.Name == "Window"
			then `{place.path}/{object.Name}`
			else place.path,
	}
end

local function pieceOf(object: GuiObject, rect: Rect, place: Place): Piece
	local isText = object:IsA("TextLabel") and object.Text ~= ""
	local spills = false
	for _, edge in place.edges do
		spills = spills or not Device.isInside(rect, edge)
	end
	return table.freeze({
		name = if isText
			then `{place.path} "{(object :: TextLabel).Text}"`
			else `{place.path}/{object.Name}`,
		rect = rect,
		isButton = object:IsA("GuiButton"),
		isText = isText,
		group = place.group,
		seen = if place.seen then Device.shared(rect, place.seen) else nil,
		spills = spills,
		letters = if isText then lettersOf(object :: TextLabel) else 0,
		fits = not isText or (object :: TextLabel).TextFits,
	})
end

-- Whether `object` is a piece and not what a piece is made of.
local function isPiece(object: GuiObject): boolean
	if object:IsA("TextLabel") then
		return object.Text ~= "" and string.find(object.Name, "Shadow$") == nil
	end
	return object:IsA("GuiButton") or object.Name == "ProgressBar" or object.Name == "Pill"
end

-- What `device` draws: its buttons, its texts, its bars and its counters.
function Device.pieces(device: Device): { Piece }
	local found: { Piece } = {}
	local origin = device.area.AbsolutePosition
	local whole = Rect.new(Vector2.zero, device.area.AbsoluteSize)
	local function walk(parent: Instance, place: Place)
		for _, object in parent:GetChildren() do
			if table.find(SKIPPED, object.Name) or object:IsA("BillboardGui") then
				continue
			elseif not object:IsA("GuiObject") then
				walk(object, place)
			elseif object.Visible then
				local rect = rectOf(object, origin)
				if isPiece(object) then
					table.insert(found, pieceOf(object, rect, place))
				end
				walk(object, placeIn(object, rect, place))
			end
		end
	end
	for _, layer in device.area:GetChildren() do
		local root = layer:FindFirstChild("Root")
		if root then
			walk(root, { group = layer.Name, seen = whole, edges = {}, path = "" })
		end
	end
	return found
end

return Device
