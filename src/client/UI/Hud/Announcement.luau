--!strict
-- Announcement: the banner that tells the whole server what happens, one thing at a time: a Legendary
-- that appeared in a biome (decision D81), in gold, and the night of every five minutes (spec 007, J1).
-- It drops in at the top center of the HUD, where the game speaks, under the Sleep bars and the row of the
-- cart, stays a few seconds and takes no input. It stands aside for what goes first there (Hud/Speech).
-- A Legendary that appears goes before the rest, which waits for its turn, but for the greeting of the dawn
-- that brings it, which gives way; it leaves when somebody gets the beast.
-- What happened before the player joined is no news: it says nothing of it, as Audio/Cues.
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
local LegendaryScene = require(script.Parent.LegendaryScene)
local Moon = require(script.Parent.Moon)
local NightNews = require(script.Parent.NightNews)
local Speech = require(script.Parent.Speech)

type ClientContext = ClientContext.ClientContext
type Trove = Packages.Trove

local NAME = "Announcement"
local ICON = "Paw"
local COLORS = Theme.Colors
local GOLD = Theme.ButtonThemes.yellow
local LOOKS = Theme.Night.News
local TIMING = Theme.Motion
local CENTER = Vector2.new(0.5, 0.5)

-- Pixels on the reference screen; as wide as the buttons of the HUD leave.
local SIZE = Vector2.new(440, 88)
local OUTLINE = 3
-- The golden halo that pulses around the banner.
local HALO = { Gap = 5, Stroke = 4, Fade = 0.35 }
table.freeze(HALO)
-- The icon is a tilted sticker that sticks out at the left, over rays that turn.
local STICKER = { Size = 92, Center = 48, Moon = 74, Tilt = -10, Rays = 230, RaysFade = 0.35 }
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
	-- Gives it the colours and the sticker of a piece of news.
	read dress: (look: Theme.NewsLook) -> (),
}

-- What writes the banner, brings it in and takes it out.
type Mover = {
	read write: (news: News) -> (),
	read enter: () -> (),
	read leave: () -> (),
}

type News = NightNews.News

local Announcement = {}

-- What the player reads for the Legendary of `view`, or nil for a species the game lacks.
local function textFor(view: BiomeTypes.LegendaryView): string?
	if not BeastRegistry.has(view.species) then
		return nil
	end
	return string.format(Copy.Hud.Legendary, BeastRegistry.get(view.species).name, view.biome)
end

-- The halo around `root`, pulsing for as long as `trove` lives.
local function buildHalo(root: Frame, trove: Trove): UIStroke
	local halo = Layers.frame("Halo", root)
	halo.AnchorPoint = CENTER
	halo.Position = UDim2.fromScale(0.5, 0.5)
	halo.Size = UDim2.new(1, 2 * HALO.Gap, 1, 2 * HALO.Gap)
	Layers.corner(halo, HALO.Gap)
	local stroke = Layers.stroke(halo, COLORS.Highlight, HALO.Stroke, HALO.Fade)
	local stopPulse = Motion.pulse(stroke)
	trove:Add(function()
		stopPulse()
	end)
	return stroke
end

-- The golden face of the banner with the rays that turn behind its icon and the band of light
-- that crosses it. Returns the gradient that moves the band and what gives it other colors.
local function buildFace(root: Frame, trove: Trove): (UIGradient, (colors: Theme.ButtonTheme) -> ())
	local body = Layers.frame("Body", root)
	local outline = Layers.stroke(body, GOLD.Outline, OUTLINE)
	local parts = Face.new(body, Theme.Sizes.HeaderFace, GOLD)
	local face = parts.group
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
	return gradient,
		function(colors: Theme.ButtonTheme)
			outline.Color = colors.Outline
			Face.recolor(parts, colors)
		end
end

-- The two stickers of the banner in `root`, a paw and the moon, one of which shows. Returns what picks it.
local function buildStickers(root: Frame, trove: Trove): (face: Moon.Face?) -> ()
	local paw = Icon.new(root, { name = ICON, size = STICKER.Size })
	Layers.own(trove, paw)
	paw.instance.Rotation = STICKER.Tilt
	paw.instance.ZIndex = Layers.Z.Sticker
	local moon = Moon.new(root, trove)
	for _, sticker in { paw.instance, moon.instance } do
		sticker.AnchorPoint = CENTER
		sticker.Position = UDim2.new(0, STICKER.Center, 0.5, 0)
	end
	moon.instance.Size = UDim2.fromOffset(STICKER.Moon, STICKER.Moon)
	return function(face: Moon.Face?)
		paw.instance.Visible = face == nil
		moon.instance.Visible = face ~= nil
		if face then
			moon.setFace(face)
		end
	end
end

-- The banner, hidden and without a parent yet; `trove` owns all of it.
local function buildBanner(trove: Trove): Banner
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.Visible = false
	local scale = Instance.new("UIScale")
	scale.Name = "Scale"
	scale.Parent = root
	local halo = buildHalo(root, trove)
	local sweep, recolor = buildFace(root, trove)
	local stick = buildStickers(root, trove)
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
	local function dress(look: Theme.NewsLook)
		halo.Color = look.Halo
		recolor(look.Colors)
		Layers.tint(text, look.Colors.Text)
		stick(look.Face)
	end
	dress(LOOKS.Legendary)
	return table.freeze({ root = root, scale = scale, text = text, sweep = sweep, dress = dress })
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
		banner.sweep.Offset = SWEEP_FROM
		play(scale, TIMING.ToastIn, { Scale = 1 })
		play(banner.sweep, SWEEP_TIME, { Offset = SWEEP_TO })
	end
	local function leave()
		if not isIn then
			return
		end
		isIn = false
		stop()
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

-- What the banner tells, one thing at a time.
type Reel = {
	-- Tells `news` now, over whatever it was telling.
	read say: (news: News) -> (),
	-- Forgets what it tells if it is of `look`.
	read drop: (look: Theme.NewsName) -> (),
	-- Tells `news` at once or in its turn; over a Legendary that waits somewhere, always in its turn: that
	-- is told only once.
	read take: (news: News, atOnce: boolean) -> (),
	-- Moves on with the time; returns whether there is something to tell.
	read turn: () -> boolean,
}

local function reelOf(clock: () -> number, mover: Mover): Reel
	local current: News?, overAt = nil, 0
	local waiting: { News } = {}
	local function say(news: News)
		mover.leave()
		mover.write(news)
		current, overAt = news, clock() + news.seconds
	end
	return {
		say = say,
		drop = function(look: Theme.NewsName)
			if current and current.look == look then
				current = nil
			end
		end,
		take = function(news: News, atOnce: boolean)
			if not atOnce then
				table.insert(waiting, news)
			elseif current and current.look == "Legendary" then
				-- Ahead of the rest, behind the steps of a story that already wait.
				local place = 1
				while waiting[place] and waiting[place].look == news.look do
					place += 1
				end
				table.insert(waiting, place, news)
			else
				say(news)
			end
		end,
		turn = function(): boolean
			if current and clock() >= overAt then
				current = nil
			end
			local next = if current then nil else table.remove(waiting, 1)
			if next then
				say(next)
			end
			return current ~= nil
		end,
	}
end

-- Has `mover` tell the news, following the time and what covers the banner of `layer`. News of the
-- Legendary goes at once over the rest, and the rest waits for its turn.
local function follow(
	ctx: ClientContext,
	layer: Instance,
	banner: Frame,
	trove: Trove,
	mover: Mover
)
	local reel = reelOf(ctx.deps.clock or os.clock, mover)
	local isIn = presence(ctx, trove)
	local isTelling = false
	local voice: Speech.Voice
	local function look()
		isTelling = reel.turn()
		-- The film tells it better, to whom it is shown.
		local isUp = isTelling and not LegendaryScene.tells()
		voice.want(isUp or banner.Visible)
		if isUp and voice.may() then
			mover.enter()
		else
			mover.leave()
		end
	end
	trove:Connect(ctx.BiomeControls.LegendaryChanged, function(view: BiomeTypes.LegendaryView?)
		local text = if view and isIn() then textFor(view) else nil
		-- Somebody got it: nobody should run there for nothing.
		reel.drop("Legendary")
		if text then
			reel.say({ text = text, look = "Legendary", seconds = Config.AnnounceSeconds })
		end
		look()
	end)
	NightNews.follow(ctx, trove, function(news: News, atOnce: boolean)
		if isIn() then
			reel.take(news, atOnce)
			look()
		end
	end)
	voice = Speech.join(layer, ctx, "Banner", trove, look) -- It speaks until it is gone.
	trove:Connect(banner:GetPropertyChangedSignal("Visible"), look)
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function()
			debug.profilebegin(NAME)
			if isTelling then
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
	HudLayout.followSpeech(banner.root, parent, ctx, SIZE, trove)
	follow(ctx, parent, banner.root, trove, {
		write = function(news: News)
			banner.dress(LOOKS[news.look])
			Layers.write(banner.text, news.text)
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
