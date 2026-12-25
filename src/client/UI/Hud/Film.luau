--!strict
-- Film: what every short film of the HUD is made of (specs 005 and 007): two dark bars that come in, light that
-- turns behind what it is about, a name and a line under it, and the camera, which goes round a place while
-- the HUD is away. One plays at a time. Who asked Roblox for less motion keeps their camera: whoever opens a
-- film says whether it goes on without it, still.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Assets = require(script.Parent.Parent.Assets)
local Motion = require(script.Parent.Parent.Motion)
local BigText = require(script.Parent.Parent.Primitives.BigText)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext
type Trove = Packages.Trove

local PLACE = Theme.Hud.Scene
local CENTER = Vector2.new(0.5, 0.5)
local COLORS = Theme.Colors

export type Props = {
	read name: string,
	-- The root of the HUD, which goes away meanwhile.
	read hud: Instance,
	-- How far down the screen the light turns, as a share of it.
	read raysAt: number,
}

-- The way of the camera round a place, in the terms of Theme.Hud.Scene.
export type Way = {
	read From: number,
	read To: number,
	read Far: number,
	read Near: number,
	read Height: number,
	read Look: number,
}

export type Handle = {
	-- Covers the whole screen; what a film adds of its own goes in it.
	read root: Frame,
	read rays: ImageLabel,
	read name: BigText.Handle,
	read line: BigText.Handle,
	-- Takes the HUD away and brings the bars in, with the camera at `at`; false, and nothing changes, when
	-- another film plays or the camera stays with the player. With `still` it goes on without it, and
	-- without `at` it never asks for it.
	read open: (at: CFrame?, still: boolean?) -> boolean,
	-- Whether it has the camera, or goes on without it.
	read hasCamera: () -> boolean,
	read shoot: (at: CFrame) -> (),
	-- Asks for the camera, at `at`, in a film that opened without it; whether it has it.
	read take: (at: CFrame) -> boolean,
	-- Gives everything back, if it is this one that plays.
	read close: () -> (),
	read isOpen: () -> boolean,
}

local Film = {}

-- The one that plays, by its root.
local playing: Frame? = nil

-- Whether a film has the camera.
local isShooting = false

-- Whether some film plays now.
function Film.isPlaying(): boolean
	return playing ~= nil
end

-- Whether some film has the camera now: whoever else moved it leaves it be, without giving it back.
function Film.isShooting(): boolean
	return isShooting
end

-- Whether the player asked Roblox for less motion.
function Film.isStill(): boolean
	return GuiService.ReducedMotionEnabled
end

-- Whether nothing of the interface would be lost by looking away: no window, no offer, no tutorial and no
-- gamepad going through the buttons of the HUD, which would lose its place, nor a film but `own`. One that
-- `isLesson` is part of the tutorial, and plays in it.
function Film.isClear(ctx: ClientContext, own: Handle?, isLesson: boolean?): boolean
	local selected = ctx.deps.selected
	return (playing == nil or (own ~= nil and playing == own.root))
		and (selected == nil or selected() == nil)
		and ctx.PanelControls.current() == nil
		and ctx.ShopControls.escape() == nil
		and (isLesson or ctx.TutorialView.view() == nil)
		and not ctx.Carry.canCapture()
end

-- A dark bar across the top or the bottom of the screen, out of it until the scene starts.
local function buildBar(root: Frame, edge: number): Frame
	local bar = Layers.frame("Bar", root)
	bar.AnchorPoint = Vector2.new(0, edge)
	bar.Position = UDim2.fromScale(0, edge)
	bar.Size = UDim2.fromScale(1, PLACE.Bar)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = PLACE.Dark
	return bar
end

-- Light that turns, `at` that share of the screen from its top.
local function buildRays(root: Frame, at: number, trove: Trove): ImageLabel
	local rays = Instance.new("ImageLabel")
	rays.Name = "Rays"
	rays.BackgroundTransparency = 1
	rays.Image = Assets.Textures.Sunburst
	rays.ImageColor3 = PLACE.Glow
	rays.ImageTransparency = PLACE.RaysFade
	rays.AnchorPoint = CENTER
	rays.Position = UDim2.fromScale(0.5, at)
	rays.Size = UDim2.fromOffset(PLACE.Rays, PLACE.Rays)
	rays.Parent = root
	local stopSpin = Motion.spin(rays)
	trove:Add(function()
		stopSpin()
	end)
	return rays
end

-- A line of `size` px of letters in `fill`, `down` px under the place of the title.
local function buildLine(
	root: Frame,
	name: string,
	size: number,
	down: number,
	fill: ColorSequence,
	trove: Trove
): BigText.Handle
	local line = BigText.new(root, {
		name = name,
		size = size,
		stroke = PLACE.Stroke,
		fill = fill,
		tint = COLORS.StrokeDark,
	})
	Layers.own(trove, line)
	line.instance.AnchorPoint = CENTER
	line.instance.Position = UDim2.new(0.5, 0, PLACE.Title, down)
	line.instance.Size = UDim2.new(0.9, 0, 0, size + PLACE.Room)
	line.instance.ZIndex = Layers.Z.Text
	return line
end

-- Where the camera is after `share` of a film about `at`: it comes closer and round, always on it.
function Film.cameraAt(at: Vector3, share: number, way: Way): CFrame
	local eased = TweenService:GetValue(share, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	local angle = math.rad(way.From + (way.To - way.From) * eased)
	local away = way.Far + (way.Near - way.Far) * eased
	local from = at + Vector3.new(math.sin(angle) * away, way.Height, math.cos(angle) * away)
	return CFrame.lookAt(from, at + Vector3.yAxis * way.Look)
end

-- The tweens that bring `bars` in from out of the screen.
local function buildSlides(bars: { Frame }, trove: Trove): { Tween }
	local slides: { Tween } = {}
	for index, bar in bars do
		local goal = { Position = UDim2.fromScale(0, index - 1) }
		table.insert(slides, trove:Add(TweenService:Create(bar, Theme.Motion.WindowSlide, goal)))
	end
	return slides
end

-- Brings `bars` in from out of the screen, or has them there at once.
local function slideIn(bars: { Frame }, slides: { Tween }, isStill: boolean)
	for index, tween in slides do
		if isStill then
			bars[index].Position = UDim2.fromScale(0, index - 1)
		else
			bars[index].Position =
				UDim2.fromScale(0, if index == 1 then -PLACE.Bar else 1 + PLACE.Bar)
			tween:Play()
		end
	end
end

-- What a film is made of, hidden.
type View = {
	read root: Frame,
	read rays: ImageLabel,
	read bars: { Frame },
	read slides: { Tween },
	read name: BigText.Handle,
	read line: BigText.Handle,
}

local function build(props: Props, trove: Trove): View
	local root: Frame = trove:Add(Layers.frame(props.name, nil))
	root.Visible = false
	local rays = buildRays(root, props.raysAt, trove)
	local bars = { buildBar(root, 0), buildBar(root, 1) }
	return {
		root = root,
		rays = rays,
		bars = bars,
		slides = buildSlides(bars, trove),
		name = buildLine(root, "Beast", PLACE.Name, 0, Theme.Hud.Counter.Coins, trove),
		line = buildLine(root, "Place", PLACE.Place, PLACE.Down, COLORS.TextFill, trove),
	}
end

-- Shows the film of `view` and hides `hud`, or the other way round.
local function show(view: View, hud: Instance, isOn: boolean)
	view.root.Visible = isOn
	if hud:IsA("GuiObject") then
		hud.Visible = not isOn
	end
end

-- The camera of a film: whether it has it, and what asks for it, moves it and gives it back.
type Camera = {
	read has: () -> boolean,
	read take: (at: CFrame) -> boolean,
	read shoot: (at: CFrame) -> (),
	read free: () -> (),
}

local function cameraOf(ctx: ClientContext): Camera
	local film, isHeld = ctx.deps.film, false
	return {
		has = function(): boolean
			return isHeld
		end,
		take = function(at: CFrame): boolean
			isHeld = isHeld or (film ~= nil and film(at))
			isShooting = isShooting or isHeld
			return isHeld
		end,
		shoot = function(at: CFrame)
			if film and isHeld then
				film(at)
			end
		end,
		free = function()
			if film and isHeld then
				isShooting = false
				film(nil)
			end
			isHeld = false
		end,
	}
end

-- Builds a film under `parent`, the root of the layer that covers the whole screen. `trove` closes it and
-- owns it.
function Film.new(parent: Instance, ctx: ClientContext, props: Props, trove: Trove): Handle
	local camera, view = cameraOf(ctx), build(props, trove)
	local root = view.root
	local function close()
		if playing == root then
			playing = nil
			view.name.say(nil)
			view.line.say(nil)
			show(view, props.hud, false)
			camera.free()
		end
	end
	trove:Add(close)
	root.Parent = parent
	return table.freeze({
		root = root,
		rays = view.rays,
		name = view.name,
		line = view.line,
		open = function(at: CFrame?, still: boolean?): boolean
			if playing ~= nil or not ((at ~= nil and camera.take(at)) or still) then
				return false
			end
			playing = root
			show(view, props.hud, true)
			-- The button of Calm goes with the HUD, and a finger may be on it.
			ctx.Input.release("Calm")
			slideIn(view.bars, view.slides, not camera.has())
			return true
		end,
		hasCamera = camera.has,
		shoot = camera.shoot,
		take = function(at: CFrame): boolean
			return playing == root and camera.take(at)
		end,
		close = close,
		isOpen = function(): boolean
			return playing == root
		end,
	})
end

return Film
