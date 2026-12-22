--!strict
-- Announcement: the golden banner that tells the whole server a Legendary appeared in a biome
-- (decision D81). It springs up at the bottom center of the HUD, between the thumbs and under the
-- character, so it covers neither the Sleep bars nor what the player walks towards; it stays
-- Config/Legendary.AnnounceSeconds, or until somebody gets the beast, and takes no input.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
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
	return `A Legendary {BeastRegistry.get(view.species).name} appeared in {view.biome}!`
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

-- The functions that bring the banner in and take it out, with tweens made once.
local function moverOf(banner: Banner, trove: Trove): (() -> (), () -> ())
	local root, scale = banner.root, banner.scale
	local function tween(target: Instance, info: TweenInfo, goal: { [string]: unknown }): Tween
		-- Reason: TweenService types its goals as `any`.
		return trove:Add(TweenService:Create(target, info, goal :: any))
	end
	local growIn = tween(scale, TIMING.ToastIn, { Scale = 1 })
	local slideIn = tween(root, TIMING.WindowSlide, { Position = REST })
	local shrinkOut = tween(scale, TIMING.ToastOut, { Scale = TIMING.Toast.OutScale })
	local slideOut = tween(root, TIMING.ToastOut, { Position = AWAY })
	local sweep = tween(banner.sweep, SWEEP_TIME, { Offset = SWEEP_TO })
	local isIn = false
	trove:Connect(shrinkOut.Completed, function(playback: Enum.PlaybackState)
		-- A banner that came back while it was leaving stays.
		if playback == Enum.PlaybackState.Completed and not isIn then
			root.Visible = false
			sweep:Cancel()
		end
	end)
	local function enter()
		isIn = true
		root.Visible = true
		scale.Scale = TIMING.Toast.InScale
		root.Position = AWAY
		banner.sweep.Offset = SWEEP_FROM
		growIn:Play()
		slideIn:Play()
		sweep:Play()
	end
	local function leave()
		if isIn then
			isIn = false
			shrinkOut:Play()
			slideOut:Play()
		end
	end
	return enter, leave
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function Announcement.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local banner = buildBanner(trove)
	local enter, leave = moverOf(banner, trove)
	local clock = ctx.deps.clock or os.clock
	-- When the banner on screen leaves; nil while none is.
	local leavesAt: number? = nil

	local function announce(view: BiomeTypes.LegendaryView?)
		local text = if view then textFor(view) else nil
		if text then
			Layers.write(banner.text, text)
			leavesAt = clock() + Config.AnnounceSeconds
			enter()
		else
			-- Somebody got it: nobody should run there for nothing.
			leavesAt = nil
			leave()
		end
	end
	trove:Connect(ctx.BiomeControls.LegendaryChanged, announce)
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function()
			if leavesAt and clock() >= leavesAt then
				leavesAt = nil
				leave()
			end
		end)
	end
	-- One that was already there when the player joined.
	announce(ctx.BiomeControls.legendary())
	banner.root.Parent = parent
	return table.freeze({
		instance = banner.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return Announcement
