--!strict
-- Announcement: the golden banner that tells the whole server a Legendary appeared in a biome
-- (decision D81). It springs up at the bottom center of the HUD, between the thumbs and under the
-- character, so it covers neither the Sleep bars nor what the player walks towards; it stays
-- Config/Legendary.AnnounceSeconds, or until somebody gets the beast, and takes no input. It stands
-- aside while a panel or, on a phone, the offer of a Second Chance is there. One that waited since
-- before the player joined is no news: it says nothing of it, as Audio/Cues.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Config = require(ReplicatedStorage.Shared.Config.Legendary)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local BiomeTypes = require(ReplicatedStorage.Shared.Types.Biome)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Assets = require(script.Parent.Parent.Assets)
local Motion = require(script.Parent.Parent.Motion)
local Face = require(script.Parent.Parent.Primitives.Face)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)

type ClientContext = ClientContext.ClientContext
type Trove = Packages.Trove

local NAME = "Announcement"
local ICON = "Paw"
local COLORS = Theme.Colors
local GOLD = Theme.ButtonThemes.yellow
local TIMING = Theme.Motion
local CENTER = Vector2.new(0.5, 0.5)

-- Pixels on the reference screen. The banner fits under the Train button (PromptBottom) and
-- between the thumbstick and the jump button of the smallest phone.
local SIZE = Vector2.new(440, 88)
local MARGIN = 16
-- How far below its place the banner starts and ends.
local SLIDE = 60
local REST = UDim2.new(0.5, 0, 1, -MARGIN)
local AWAY = UDim2.new(0.5, 0, 1, SLIDE)
local OUTLINE = 3
-- The golden halo that pulses around the banner.
local HALO = { Gap = 5, Stroke = 4, Fade = 0.35 }
table.freeze(HALO)
-- The icon is a tilted sticker that sticks out at the left, over rays that turn.
local STICKER = { Size = 92, Center = 48, Tilt = -10, Rays = 230, RaysFade = 0.35 }
table.freeze(STICKER)
local TEXT = { Start = 104, Padding = 16, Size = 30, Stroke = 3 }
table.freeze(TEXT)
-- A band of light that crosses the banner three times while it stays.
local SWEEP: Theme.Shine = { Turn = 20, Bands = { 0.42, 0.5, 0.45, 0.53, 0.56, 0.6 } }
table.freeze(SWEEP)
local SWEEP_FROM, SWEEP_TO = Vector2.new(-1, 0), Vector2.new(1, 0)
local SWEEP_TIME =
	TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 2, false, 0.8)

-- The parts of the banner that change or move.
type Banner = {
	read root: Frame,
	read scale: UIScale,
	read text: Layers.Text,
	read sweep: UIGradient,
}

local Announcement = {}

-- What the player reads for the Legendary of `view`, or nil for a species the game lacks.
local function textFor(view: BiomeTypes.LegendaryView): string?
	if not BeastRegistry.has(view.species) then
		return nil
	end
	return string.format(Copy.Hud.Legendary, BeastRegistry.get(view.species).name, view.biome)
end

-- The halo around `root`, pulsing for as long as `trove` lives.
local function buildHalo(root: Frame, trove: Trove)
	local halo = Layers.frame("Halo", root)
	halo.AnchorPoint = CENTER
	halo.Position = UDim2.fromScale(0.5, 0.5)
	halo.Size = UDim2.new(1, 2 * HALO.Gap, 1, 2 * HALO.Gap)
	Layers.corner(halo, HALO.Gap)
	local stopPulse = Motion.pulse(Layers.stroke(halo, COLORS.Highlight, HALO.Stroke, HALO.Fade))
	trove:Add(function()
		stopPulse()
	end)
end

-- The golden face of the banner with the rays that turn behind its icon and the band of light
-- that crosses it. Returns the gradient that moves the band.
local function buildFace(root: Frame, trove: Trove): UIGradient
	local body = Layers.frame("Body", root)
	Layers.stroke(body, GOLD.Outline, OUTLINE)
	local face = Face.new(body, Theme.Sizes.HeaderFace, GOLD).group
	face.Size = UDim2.fromScale(1, 1)
	local rays = Instance.new("ImageLabel")
	rays.Name = "Rays"
	rays.BackgroundTransparency = 1
	rays.Image = Assets.Textures.Sunburst
	rays.ImageTransparency = STICKER.RaysFade
	rays.AnchorPoint = CENTER
	rays.Position = UDim2.new(0, STICKER.Center, 0.5, 0)
	rays.Size = UDim2.fromOffset(STICKER.Rays, STICKER.Rays)
	rays.ZIndex = Layers.Z.Gloss
	rays.Parent = face
	local stopSpin = Motion.spin(rays)
	trove:Add(function()
		stopSpin()
	end)
	local band = Layers.shine(face, SWEEP, COLORS.White)
	band.Name = "Sweep"
	local gradient = band:FindFirstChildOfClass("UIGradient")
	assert(gradient, "Announcement: the band of light has no gradient")
	gradient.Offset = SWEEP_FROM
	return gradient
end

-- The banner, hidden and without a parent yet; `trove` owns all of it.
local function buildBanner(trove: Trove): Banner
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Position = AWAY
	root.Size = UDim2.fromOffset(SIZE.X, SIZE.Y)
	root.Visible = false
	local scale = Instance.new("UIScale")
	scale.Name = "Scale"
	scale.Parent = root
	buildHalo(root, trove)
	local sweep = buildFace(root, trove)
	local icon = Icon.new(root, { name = ICON, size = STICKER.Size })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = CENTER
	icon.instance.Position = UDim2.new(0, STICKER.Center, 0.5, 0)
	icon.instance.Rotation = STICKER.Tilt
	icon.instance.ZIndex = Layers.Z.Sticker
	local text = Layers.text(root, {
		name = "Text",
		text = "",
		font = Theme.Fonts.Heavy,
		size = TEXT.Size,
		stroke = TEXT.Stroke,
		tint = GOLD.Text,
		extruded = true,
	})
	text.box.AnchorPoint = Vector2.new(0, 0.5)
	text.box.Position = UDim2.new(0, TEXT.Start, 0.5, 0)
	text.box.Size = UDim2.new(1, -TEXT.Start - TEXT.Padding, 1, -TEXT.Padding)
	return table.freeze({ root = root, scale = scale, text = text, sweep = sweep })
end

-- The functions that bring the banner in and take it out. Each way has tweens of its own: one that was
-- overridden, or canceled in the frame it started, does not always play again.
local function moverOf(banner: Banner, trove: Trove): (() -> (), () -> ())
	local root, scale = banner.root, banner.scale
	local playing: { Tween } = {}
	local function stop()
		for _, tween in playing do
			tween:Cancel()
			tween:Destroy()
		end
		table.clear(playing)
	end
	trove:Add(stop)
	local function play(target: Instance, info: TweenInfo, goal: { [string]: unknown }): Tween
		-- Reason: TweenService types its goals as `any`.
		local tween = TweenService:Create(target, info, goal :: any)
		table.insert(playing, tween)
		tween:Play()
		return tween
	end
	local isIn = false
	local function enter()
		if isIn then
			return
		end
		isIn = true
		stop()
		root.Visible = true
		scale.Scale = TIMING.Toast.InScale
		root.Position = AWAY
		banner.sweep.Offset = SWEEP_FROM
		play(scale, TIMING.ToastIn, { Scale = 1 })
		play(root, TIMING.WindowSlide, { Position = REST })
		play(banner.sweep, SWEEP_TIME, { Offset = SWEEP_TO })
	end
	local function leave()
		if not isIn then
			return
		end
		isIn = false
		stop()
		play(root, TIMING.ToastOut, { Position = AWAY })
		local shrink = play(scale, TIMING.ToastOut, { Scale = TIMING.Toast.OutScale })
		shrink.Completed:Connect(function(playback: Enum.PlaybackState)
			-- A banner that came back while it was leaving stays.
			if playback == Enum.PlaybackState.Completed and not isIn then
				root.Visible = false
			end
		end)
	end
	return enter, leave
end

-- Whether something the player has to see first is over the place of the banner in `layer`.
local function isCovered(ctx: ClientContext, layer: Instance): boolean
	return ctx.PanelControls.current() ~= nil
		or (HudLayout.isCompact(layer) and HudLayout.offerShows(layer))
end

-- A function that says whether the player was already in the game at the last look: their pen arrived.
local function presence(ctx: ClientContext, trove: Trove): () -> boolean
	local isIn, sinceCheck = false, 0
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function(seconds: number)
			debug.profilebegin(NAME)
			sinceCheck += seconds
			if sinceCheck >= BeastLook.ViewCheckSeconds then
				sinceCheck = 0
				isIn = ctx.ClientState.get("pen") ~= nil
			end
			debug.profileend()
		end)
	end
	return function()
		return isIn
	end
end

-- Has `enter` and `leave` follow the Legendary, the time and what covers the banner of `layer`, which
-- says what `write` gets.
local function follow(
	ctx: ClientContext,
	layer: Instance,
	trove: Trove,
	mover: {
		read write: (text: string) -> (),
		read enter: () -> (),
		read leave: () -> (),
	}
)
	local clock = ctx.deps.clock or os.clock
	-- When the news on the banner is over; nil while there is none.
	local overAt: number? = nil
	local isIn = presence(ctx, trove)
	local function look()
		if overAt and clock() >= overAt then
			overAt = nil
		end
		if overAt and not isCovered(ctx, layer) then
			mover.enter()
		else
			mover.leave()
		end
	end
	trove:Connect(ctx.BiomeControls.LegendaryChanged, function(view: BiomeTypes.LegendaryView?)
		local text = if view and isIn() then textFor(view) else nil
		-- Somebody got it: nobody should run there for nothing.
		overAt = nil
		if text then
			mover.leave()
			mover.write(text)
			overAt = clock() + Config.AnnounceSeconds
		end
		look()
	end)
	trove:Connect(ctx.PanelControls.Changed, look)
	trove:Connect(ctx.ShopControls.EscapeChanged, look)
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function()
			debug.profilebegin(NAME)
			if overAt then
				look()
			end
			debug.profileend()
		end)
	end
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function Announcement.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local banner = buildBanner(trove)
	local enter, leave = moverOf(banner, trove)
	follow(ctx, parent, trove, {
		write = function(text: string)
			Layers.write(banner.text, text)
		end,
		enter = enter,
		leave = leave,
	})
	banner.root.Parent = parent
	return table.freeze({
		instance = banner.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return Announcement
