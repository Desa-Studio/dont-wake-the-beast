--!strict
-- FirstCover: what covers the screen from the first instant, in place of Roblox's own (H of spec 009): a beast that
-- sleeps before the moon, "Shh…" and a tip. There is one, and the client does not draw another: it takes this one, which goes
-- up like a curtain when it is told that there is a world to see. When no client takes it, it leaves alone.
local TweenService = game:GetService("TweenService")

local CoverLook = require(script.Parent.CoverLook)
local MoonBall = require(script.Parent.MoonBall)
local Shapes = require(script.Parent.Shapes)
local SleepingBeast = require(script.Parent.SleepingBeast)

local NAME = "FirstCover"
local LOOK = CoverLook.Cover
local CENTER = Vector2.new(0.5, 0.5)

-- Shows a piece so many seconds after it began, without moving it for who asked for less motion. Nothing new comes in
-- once it is leaving.
type Show = (seconds: number, isStill: boolean, isLeaving: boolean) -> ()

type Connection = { read Disconnect: (self: any) -> () }

export type Deps = {
	read clock: () -> number,
	-- Fires before every frame.
	read frame: { read Connect: (self: any, listener: (...any) -> ()) -> Connection },
	-- Whether the player asked for less motion.
	read isStill: () -> boolean,
	-- Whether everything the client starts from has come.
	read isLoaded: () -> boolean,
	-- Whether the engine has the font of the words: until then it writes them with another one.
	read hasFont: () -> boolean,
	-- The useful line under the hush, asked for once, when the words come in: what the client knows of the player
	-- may take a moment.
	read tip: () -> string,
	-- Called once it is gone.
	read onGone: (() -> ())?,
}

export type Handle = {
	read instance: Frame,
	-- The client is there: it stays until it is told to leave, `most` seconds at most.
	read take: (most: number) -> (),
	-- Goes up, or away at once for who asked for less motion.
	read leave: () -> (),
	read destroy: () -> (),
}

local FirstCover = {}

-- The one that is on the screen, and who waits for it to go.
local current: Handle? = nil
local waiting: { () -> () } = {}

-- A night that hides everything and takes the touches meant for what is under it.
local function buildNight(parent: Instance): Frame
	local root = Shapes.frame(NAME, parent)
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 0
	root.BackgroundColor3 = Color3.new(1, 1, 1)
	-- A frame lets the touches through to the buttons of the HUD, which is under it.
	local shield = Instance.new("TextButton")
	shield.Name = "Shield"
	shield.BackgroundTransparency = 1
	shield.Text = ""
	shield.Selectable = false
	shield.Size = UDim2.fromScale(1, 1)
	shield.Parent = root
	local sky = Instance.new("UIGradient")
	sky.Color = LOOK.Sky
	sky.Rotation = 90
	sky.Parent = root
	return root
end

-- What is drawn over the night, and what has its px follow the height of the screen: it is asked before every frame,
-- since a change of size is told one frame late.
local function buildDrawing(root: Frame): (Frame, () -> ())
	local drawing = Shapes.frame("Drawing", root)
	local scale = Instance.new("UIScale")
	scale.Name = "Fit"
	scale.Parent = drawing
	local function fit()
		local tall = root.AbsoluteSize.Y
		local factor = if tall > 0 then math.max(tall / LOOK.Tall, LOOK.Least) else 1
		if factor ~= scale.Scale or drawing.Size == UDim2.new() then
			scale.Scale = factor
			drawing.Size = UDim2.fromScale(1 / factor, 1 / factor)
		end
	end
	return drawing, fit
end

-- The moon behind the beast, with a glow of two rings.
local function buildMoon(stage: Frame)
	local moon = Shapes.frame("Moon", stage)
	moon.AnchorPoint = CENTER
	moon.Position = UDim2.fromScale(LOOK.MoonAt.X, LOOK.MoonAt.Y)
	moon.Size = UDim2.fromScale(LOOK.Moon, LOOK.Moon)
	moon.Rotation = LOOK.MoonTilt
	for _, wide in LOOK.Glows do
		local glow = Shapes.oval("Glow", CENTER, Vector2.new(wide, wide), LOOK.Glow, 0.5)
		glow.BackgroundTransparency = LOOK.GlowFade
		glow.Parent = moon
	end
	MoonBall.new(moon).ZIndex = 2
end

-- The ground, and the beast that sleeps on it before the moon. Returns what has it breathe.
local function buildSleeper(drawing: Frame): (seconds: number) -> ()
	local ground = Shapes.frame("Ground", drawing)
	ground.Position = UDim2.fromScale(0, LOOK.Ground)
	ground.Size = UDim2.fromScale(1, 1 - LOOK.Ground)
	ground.BackgroundTransparency = 0
	ground.BackgroundColor3 = LOOK.Soil
	local stage = Shapes.frame("Sleeper", drawing)
	stage.AnchorPoint = Vector2.new(0.5, 1)
	stage.Position = UDim2.fromScale(0.5, LOOK.Ground + LOOK.Sunk)
	stage.Size = UDim2.fromScale(LOOK.Share, LOOK.Share)
	stage.SizeConstraint = Enum.SizeConstraint.RelativeYY
	stage.ZIndex = 2
	buildMoon(stage)
	return SleepingBeast.new(stage)
end

-- The words `text`, of `size` px, which are not seen yet.
local function buildLetters(
	parent: Frame,
	name: string,
	text: string,
	size: number,
	stroke: number
): TextLabel
	local letters = Instance.new("TextLabel")
	letters.Name = name
	letters.BackgroundTransparency = 1
	-- The hush is the same in every language, and a tip comes in the one of the player.
	letters.AutoLocalize = false
	letters.Text = text
	letters.FontFace = LOOK.Font
	letters.TextSize = size
	letters.TextColor3 = LOOK.Outline
	letters.TextTransparency = 1
	letters.Size = UDim2.fromScale(1, 1)
	Shapes.outline(letters, LOOK.Outline, stroke).Transparency = 1
	letters.Parent = parent
	return letters
end

-- Shows `letters` with their outline, `fade` of the way to nothing.
local function fadeLetters(letters: TextLabel, fade: number)
	letters.TextTransparency = fade
	local outline = letters:FindFirstChildOfClass("UIStroke")
	if outline then
		outline.Transparency = fade
	end
end

-- "Shh…" under the beast. Returns its letters, the last ones the ones on top, and what has them beat.
local function buildHush(drawing: Frame): ({ TextLabel }, (seconds: number) -> ())
	local place = Shapes.frame("Text", drawing)
	place.AnchorPoint = CENTER
	place.Position = UDim2.fromScale(0.5, LOOK.TextAt)
	place.Size = UDim2.new(1, 0, 0, 2 * LOOK.Text)
	place.ZIndex = 3
	local beat = Instance.new("UIScale")
	beat.Parent = place
	local under = buildLetters(place, "Drop", LOOK.Hush, LOOK.Text, LOOK.Stroke)
	under.Position = UDim2.fromOffset(0, LOOK.Drop)
	local letters = buildLetters(place, "Hush", LOOK.Hush, LOOK.Text, LOOK.Stroke)
	letters.ZIndex = 2
	letters.TextColor3 = Color3.new(1, 1, 1)
	local fill = Instance.new("UIGradient")
	fill.Color = LOOK.Letters
	fill.Rotation = 90
	fill.Parent = letters
	return { under, letters }, function(seconds: number)
		beat.Scale = 1 + LOOK.Beat * math.sin(2 * math.pi * seconds / LOOK.BeatSeconds)
	end
end

-- The line of the tip, under the hush, which says nothing yet.
local function buildTip(drawing: Frame): TextLabel
	local letters = buildLetters(drawing, "Tip", "", LOOK.Tip, LOOK.TipStroke)
	letters.AnchorPoint = CENTER
	letters.Position = UDim2.fromScale(0.5, LOOK.TipAt)
	letters.Size = UDim2.new(1, 0, 0, LOOK.Tip)
	letters.TextColor3 = LOOK.TipColor
	letters.ZIndex = 3
	return letters
end

-- The hush and the tip. Returns what brings them in, once the engine has their font, and has the hush beat.
local function buildWords(drawing: Frame, deps: Deps): Show
	local words, beat = buildHush(drawing)
	local tip = buildTip(drawing)
	table.insert(words, tip)
	local fontAt: number? = nil
	return function(seconds: number, isStill: boolean, isLeaving: boolean)
		if fontAt == nil and not isLeaving and deps.hasFont() then
			fontAt = seconds
			tip.Text = deps.tip()
		end
		if fontAt and tip.TextTransparency > 0 then
			local fade = 1 - math.clamp((seconds - fontAt) / LOOK.HushIn, 0, 1)
			for _, letters in words do
				fadeLetters(letters, fade)
			end
		end
		if not isStill then
			beat(seconds)
		end
	end
end

-- Draws it all on `parent`; returns its root and what shows it.
local function draw(parent: Instance, deps: Deps): (Frame, Show)
	local root = buildNight(parent)
	local drawing, fit = buildDrawing(root)
	local breathe, showWords = buildSleeper(drawing), buildWords(drawing, deps)
	local function show(seconds: number, isStill: boolean, isLeaving: boolean)
		fit()
		if not isStill then
			breathe(seconds)
		end
		showWords(seconds, isStill, isLeaving)
	end
	show(0, true, false)
	return root, show
end

-- Has `root` go up from `leavesAt` on, at once if `isStill`, and says whether it is out of the screen at `now`.
local function raise(root: Frame, leavesAt: number, now: number, isStill: boolean): boolean
	local share = math.clamp((now - leavesAt) / LOOK.Leave, 0, 1)
	local up = TweenService:GetValue(share, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	root.Position = UDim2.fromScale(0, if isStill then 0 else -up)
	return share >= 1 or (isStill and now >= leavesAt)
end

-- Calls who waits for the cover to go.
local function tellGone()
	local listeners = waiting
	waiting = {}
	for _, listener in listeners do
		listener()
	end
end

-- The cover on the screen, or nil once it left.
function FirstCover.current(): Handle?
	return current
end

-- Calls `listener` once there is no cover, now if there is none. Returns what forgets it.
function FirstCover.whenGone(listener: () -> ()): () -> ()
	if current == nil then
		listener()
		return function() end
	end
	table.insert(waiting, listener)
	return function()
		local at = table.find(waiting, listener)
		if at then
			table.remove(waiting, at)
		end
	end
end

-- Covers `parent`, a ScreenGui over all the others, and returns the cover, which is the current one until it leaves.
function FirstCover.show(parent: Instance, deps: Deps): Handle
	local root, show = draw(parent, deps)
	local since = deps.clock()
	-- When it goes up: nobody knows until the client takes it or the game has come.
	local leavesAt: number? = nil
	local connection: Connection? = nil
	local function finish()
		if connection == nil then
			return
		end
		connection:Disconnect()
		connection, current = nil, nil
		root:Destroy()
		if deps.onGone then
			deps.onGone()
		end
		tellGone()
	end
	connection = deps.frame:Connect(function()
		debug.profilebegin(NAME)
		local now, isStill = deps.clock(), deps.isStill()
		show(now - since, isStill, leavesAt ~= nil and now >= leavesAt)
		if leavesAt == nil and deps.isLoaded() then
			leavesAt = now + LOOK.Alone
		end
		if leavesAt and raise(root, leavesAt, now, isStill) then
			finish()
		end
		debug.profileend()
	end)
	local handle: Handle = table.freeze({
		instance = root,
		take = function(most: number)
			local now = deps.clock()
			-- One that is going up does not come down again.
			if leavesAt == nil or now < leavesAt then
				leavesAt = now + most
			end
		end,
		leave = function()
			local now = deps.clock()
			leavesAt = math.min(leavesAt or now, now)
		end,
		destroy = finish,
	})
	current = handle
	return handle
end

return FirstCover
