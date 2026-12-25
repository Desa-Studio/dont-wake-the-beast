--!strict
-- TripNews: how a trip ended, large and for a moment, where the game speaks (spec 007, J2): why a beast
-- woke up and then the Speed that comforts its player; one that got home just in time, with its coins;
-- one that a Calm saved; of two players and one beast, who helps, who helped and the thanks (spec 009, B);
-- the mother that runs after them (spec 009, L); and what they got into for the first time (spec 011, AH). One at a time, in the order they came, and after whatever covers that place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local HelpConfig = require(ReplicatedStorage.Shared.Config.Help)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Assets = require(script.Parent.Parent.Assets)
local Motion = require(script.Parent.Parent.Motion)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local Film = require(script.Parent.Film)
local HudLayout = require(script.Parent.HudLayout)
local Speech = require(script.Parent.Speech)

type ClientContext = ClientContext.ClientContext

type Tone =
	"lost"
	| "comfort"
	| "close"
	| "saved"
	| "helping"
	| "thanks"
	| "chased"
	| "outran"
	| "watch"
-- One thing to say, and since when it waits.
type News = { read tone: Tone, read title: string, read line: string, read since: number }

type Look = {
	read Seconds: number,
	-- For how long it is still news, if it is not PLACE.Late.
	read Late: number?,
	read Icon: string,
	read Fill: ColorSequence,
	read Outline: Color3,
	-- The color of the rays behind it; bad news has none.
	read Rays: Color3?,
}

type View = {
	read root: Frame,
	read rays: ImageLabel,
	read title: Layers.Text,
	read titleFill: UIGradient,
	read line: Layers.Text,
	read icons: { [Tone]: Frame },
	read pop: UIScale,
	read popIn: Tween,
}

local NAME = "TripNews"
local PLACE = Theme.Hud.News
local TEXTS = Copy.Trip
local TIMING = Theme.Motion
local CENTER = Vector2.new(0.5, 0.5)
local LOOKS: { [Tone]: Look } = {
	lost = PLACE.Tones.lost,
	comfort = PLACE.Tones.comfort,
	close = PLACE.Tones.close,
	saved = PLACE.Tones.saved,
	chased = PLACE.Tones.chased,
	outran = PLACE.Tones.outran,
	watch = PLACE.Tones.watch,
	helping = PLACE.Tones.helping,
	thanks = PLACE.Tones.thanks,
}
table.freeze(LOOKS)

-- What is said of a mother, by what she did.
local GUARD: { [TripTypes.GuardEvent]: { read Title: string, read Detail: string } } =
	{ first = TEXTS.Guard.First, woke = TEXTS.Guard.Woke, outran = TEXTS.Guard.Outran }
table.freeze(GUARD)

local TripNews = {}

-- What the player reads of one that got home with `seconds` left.
local function closeLine(seconds: number, coins: number): string
	local paid = Format.short(coins)
	if seconds < 1 then
		return string.format(TEXTS.Close.Last, paid)
	elseif seconds < 2 then
		return string.format(TEXTS.Close.One, paid)
	end
	return string.format(TEXTS.Close.Many, seconds, paid)
end

-- What one of the two players reads once a beast is calm: who it was or whose, with what it paid.
local function thanksFor(notice: TripTypes.Notice, now: number): { News }
	local texts = TEXTS.Help
	if notice.kind == "helped" then
		local title = if notice.isLast then TEXTS.Saved else texts.Thanks
		local line = string.format(texts.Helped, Format.name(notice.name))
		return { { tone = "thanks", title = title, line = line, since = now } }
	elseif notice.kind == "thanked" then
		local line = if notice.coins > 0
			then string.format(texts.Paid, Format.name(notice.name), Format.short(notice.coins))
			else string.format(texts.Gave, Format.name(notice.name))
		return { { tone = "thanks", title = texts.Thanks, line = line, since = now } }
	end
	return {}
end

-- What `notice` gives to say, in order; nothing for a bump.
local function newsOf(notice: TripTypes.Notice, now: number): { News }
	if notice.kind == "lost" then
		local why = TEXTS.Why[notice.cause]
		local line = if notice.count > 1 then string.format(why.many, notice.count) else why.one
		local title = string.format(TEXTS.Comfort.Title, Format.short(notice.speed))
		local lost: News = { tone = "lost", title = TEXTS.Lost, line = line, since = now }
		local comfort: News =
			{ tone = "comfort", title = title, line = TEXTS.Comfort.Detail, since = now }
		return if notice.speed > 0 then { lost, comfort } else { lost }
	elseif notice.kind == "close" then
		local line = closeLine(notice.seconds, notice.coins)
		return { { tone = "close", title = TEXTS.Close.Title, line = line, since = now } }
	elseif notice.kind == "watch" then
		local words = TEXTS.Watch[notice.obstacle]
		return { { tone = "watch", title = words.Title, line = words.Detail, since = now } }
	elseif notice.kind == "saved" then
		return { { tone = "saved", title = TEXTS.Saved, line = "", since = now } }
	elseif notice.kind == "guard" then
		local isAwake = notice.event ~= "outran"
		local words = GUARD[notice.event]
		local tone: Tone = if isAwake then "chased" else "outran"
		local paid = notice.coins or 0
		local line = if isAwake or paid <= 0
			then words.Detail
			else string.format(TEXTS.Guard.Paid, Format.short(paid))
		return { { tone = tone, title = words.Title, line = line, since = now } }
	end
	return thanksFor(notice, now)
end

-- The dark band behind the words, which fades to its sides, with rays that turn in it.
local function buildBand(body: Frame, trove: Packages.Trove): ImageLabel
	local band = Layers.frame("Band", body)
	band.Size = UDim2.fromScale(1, 1)
	band.ClipsDescendants = true
	local shade = Layers.frame("Shade", band)
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundTransparency = 0
	shade.BackgroundColor3 = PLACE.Dark
	local fade = Instance.new("UIGradient")
	fade.Transparency = PLACE.Band
	fade.Parent = shade
	local rays = Instance.new("ImageLabel")
	rays.Name = "Rays"
	rays.BackgroundTransparency = 1
	rays.Image = Assets.Textures.Sunburst
	rays.ImageTransparency = PLACE.RaysFade
	rays.AnchorPoint = CENTER
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromOffset(PLACE.Rays, PLACE.Rays)
	rays.Parent = band
	local stopSpin = Motion.spin(rays)
	trove:Add(function()
		stopSpin()
	end)
	return rays
end

-- The letters of the title or of the line, in the share of `body` from `top` to `bottom`.
local function write(
	body: Frame,
	name: string,
	look: { read Text: number, read Stroke: number },
	top: number,
	bottom: number
): Layers.Text
	local text = Layers.text(body, {
		name = name,
		text = "",
		font = Theme.Fonts.Heavy,
		size = look.Text,
		stroke = look.Stroke,
		tint = Theme.Colors.StrokeDark,
		extruded = true,
		fill = ColorSequence.new(Theme.Colors.White),
	})
	local side = PLACE.Icon + PLACE.Gap
	text.box.Position = UDim2.new(0, side, top, 0)
	text.box.Size = UDim2.new(1, -2 * side, bottom - top, 0)
	return text
end

-- A sticker for each tone at the left of the title, wherever its letters begin.
local function buildIcons(title: Layers.Text, trove: Packages.Trove): { [Tone]: Frame }
	local holder = Layers.frame("Stickers", title.box)
	holder.AnchorPoint = CENTER
	holder.Size = UDim2.fromOffset(PLACE.Icon, PLACE.Icon)
	local icons: { [Tone]: Frame } = {}
	for tone, look in LOOKS do
		local icon = Icon.new(holder, { name = look.Icon, size = PLACE.Icon })
		Layers.own(trove, icon)
		icon.instance.Rotation = PLACE.Tilt
		icons[tone] = icon.instance
	end
	local function follow()
		local width = title.box.AbsoluteSize.X
		local share = if width > 0 then title.front.TextBounds.X / width else 0
		holder.Position = UDim2.new(0.5 - share / 2, -(PLACE.Icon / 2 + PLACE.Gap), 0.5, 0)
	end
	trove:Connect(title.front:GetPropertyChangedSignal("TextBounds"), follow)
	trove:Connect(title.box:GetPropertyChangedSignal("AbsoluteSize"), follow)
	follow()
	return icons
end

local function build(parent: Instance, trove: Packages.Trove): (View, (times: number) -> ())
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.Visible = false
	local grower, grow = HudLayout.grower(root)
	local body = Layers.frame("Body", grower)
	body.AnchorPoint = CENTER
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.fromScale(1, 1)
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = body
	local rays = buildBand(body, trove)
	local title = write(body, "Title", PLACE.Title, 0, PLACE.Title.Height)
	local line = write(body, "Line", PLACE.Line, PLACE.Title.Height, 1)
	local fill = title.front:FindFirstChildOfClass("UIGradient")
	assert(fill, "TripNews: the title has no fill")
	root.Parent = parent
	local view: View = {
		root = root,
		rays = rays,
		title = title,
		titleFill = fill,
		line = line,
		icons = buildIcons(title, trove),
		pop = pop,
		popIn = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 })),
	}
	return view, grow
end

-- Draws `news`, popping in; nil takes it all away.
local function draw(view: View, news: News?)
	view.root.Visible = news ~= nil
	if news == nil then
		return
	end
	local look = LOOKS[news.tone]
	Layers.write(view.title, news.title)
	Layers.write(view.line, news.line)
	view.titleFill.Color = look.Fill
	Layers.tint(view.title, look.Outline)
	Layers.tint(view.line, look.Outline)
	view.rays.Visible = look.Rays ~= nil
	view.rays.ImageColor3 = look.Rays or Theme.Colors.White
	for tone, icon in view.icons do
		icon.Visible = tone == news.tone
	end
	view.pop.Scale = TIMING.Toast.InScale
	view.popIn:Play()
end

-- What waits to be said, the first of it on screen since when it may, and until when.
type Queue = { waiting: { News }, shown: News?, endsAt: number }

-- Takes out of `queue` what was said and what is old news by `now`, as is the order to stand still for who
-- nobody helps any more, and what to watch once a beast is lost, which says it too; returns what comes next.
local function nextOf(queue: Queue, now: number, isHelped: boolean): News?
	local isLost = false
	for _, news in queue.waiting do
		isLost = isLost or news.tone == "lost"
	end
	local function isOver(news: News): boolean
		return (news.tone == "helping" and not isHelped) or (news.tone == "watch" and isLost)
	end
	local function isOld(news: News): boolean
		return now - news.since > (LOOKS[news.tone].Late or PLACE.Late)
	end
	if queue.shown and (now >= queue.endsAt or isOver(queue.shown)) then
		table.remove(queue.waiting, 1)
		queue.shown = nil
	end
	local first = queue.waiting[1]
	while queue.shown == nil and first and (isOld(first) or isOver(first)) do
		table.remove(queue.waiting, 1)
		first = queue.waiting[1]
	end
	return first
end

-- Shows `news` of `queue` on `view` from `now`, unless it already does; nil takes away what shows, which
-- is said whole once it may be again.
local function turnTo(view: View, queue: Queue, news: News?, now: number)
	if news ~= queue.shown then
		queue.shown = news
		queue.endsAt = if news then now + LOOKS[news.tone].Seconds else 0
		draw(view, news)
	elseif news == nil then
		view.root.Visible = false
	end
end

-- Says each news in its turn on the frames of `ctx`, which it follows only while there is any. Returns
-- what adds more; what `isUrgent` goes first, over what is being said, which is said whole after it.
local function teller(
	parent: Instance,
	view: View,
	ctx: ClientContext,
	trove: Packages.Trove
): (news: { News }, isUrgent: boolean?) -> ()
	local clock, frame = ctx.deps.clock or os.clock, ctx.deps.frame
	local queue: Queue = { waiting = {}, shown = nil, endsAt = 0 }
	local telling, isTelling = trove:Extend(), false
	local voice: Speech.Voice
	local function look()
		local now = clock()
		local news = nextOf(queue, now, ctx.TripControls.helper() ~= nil)
		if news == nil then
			isTelling = false
			telling:Clean()
		end
		voice.want(news ~= nil)
		-- A film hides the HUD: it waits for its end.
		local says: News? = if voice.may() and not Film.isPlaying() then news else nil
		turnTo(view, queue, says, now)
	end
	voice = Speech.join(parent, ctx, "Trip", trove, function()
		if isTelling then
			look()
		end
	end)
	return function(news: { News }, isUrgent: boolean?)
		if isUrgent then
			table.move(queue.waiting, 1, #queue.waiting, #news + 1)
			queue.shown = nil
		end
		table.move(news, 1, #news, if isUrgent then 1 else #queue.waiting + 1, queue.waiting)
		local signal = frame
		if signal and #queue.waiting > 0 and not isTelling then
			isTelling = true
			telling:Connect(signal, function()
				debug.profilebegin(NAME)
				look()
				debug.profileend()
			end)
			look()
		elseif isTelling and isUrgent then
			look()
		end
	end
end

-- Has `say` ask who is helped to stand still, at once: a Calm takes two seconds. Not again for a while, for
-- who starts and stops to bother.
local function followHelp(
	ctx: ClientContext,
	trove: Packages.Trove,
	say: (news: { News }, isUrgent: boolean?) -> ()
)
	local clock = ctx.deps.clock or os.clock
	local askedAt = -math.huge
	trove:Connect(ctx.TripControls.HelperChanged, function(helper: TripTypes.HelperView?)
		local now = clock()
		if helper and now - askedAt >= HelpConfig.SayAgainSeconds then
			askedAt = now
			local line = string.format(TEXTS.Help.By, Format.name(helper.name))
			say({ { tone = "helping", title = TEXTS.Help.Stay, line = line, since = now } }, true)
		end
	end)
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function TripNews.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local view, grow = build(parent, trove)
	HudLayout.followSpeech(view.root, parent, ctx, PLACE.Size, trove, grow)
	local say = teller(parent, view, ctx, trove)
	local clock = ctx.deps.clock or os.clock
	trove:Connect(ctx.NetClient.Noticed, function(notice: TripTypes.Notice)
		say(newsOf(notice, clock()))
	end)
	followHelp(ctx, trove, say)
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return TripNews
