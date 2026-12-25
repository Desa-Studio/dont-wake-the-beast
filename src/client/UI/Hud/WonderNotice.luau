--!strict
-- WonderNotice: what the game says to all when a beast worth running for comes (spec 007, J4): a line in
-- the color of a Crystal, a large title for a Shadow, where a star is about to fall and what it made; and, after
-- all of those, who saved the beast of whom at the last moment (spec 010, Q). One thing at a time, where the game speaks (Hud/Speech). A Legendary has its own banner (Announcement).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Wonder = require(ReplicatedStorage.Shared.Types.Wonder)
local BigText = require(script.Parent.Parent.Primitives.BigText)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local Film = require(script.Parent.Film)
local HudLayout = require(script.Parent.HudLayout)
local Speech = require(script.Parent.Speech)

type ClientContext = ClientContext.ClientContext

-- Something to say: in which color, with a title or without, and how long after it is known. The dawn of
-- a Golden Moon may bring a few at once: the lowest `rank` goes first.
type News = {
	read tone: string,
	read title: string?,
	read line: string,
	read delay: number,
	read rank: number,
}
-- One in the queue, how long it has waited for its turn, below 0 when it is not time yet, and what is left to
-- say of one that was cut.
type Waiting = { read news: News, waited: number, read left: number? }
-- The two lines in one color; only one color shows at a time.
type Voice = { read title: BigText.Handle, read line: BigText.Handle }

local NAME = "WonderNotice"
local LOOK = Theme.Wonders
local COPY = Copy.Wonders
local CLOCK = Theme.Night.Clock
local SIZE = Vector2.new(LOOK.Line.X, LOOK.Title + LOOK.Line.Y)
-- One that was cut with fewer seconds left than this was read already.
local READ = 1

local WonderNotice = {}

local function nameOf(species: string): string?
	return if BeastRegistry.has(species) then BeastRegistry.get(species).name else nil
end

-- One of the lines, `tall` px at `top`, in the color of `tone`.
local function buildLine(
	parent: Frame,
	name: string,
	tone: string,
	place: { read top: number, read tall: number, read text: number },
	trove: Packages.Trove
): BigText.Handle
	local look = LOOK.Tones[tone]
	local line = BigText.new(parent, {
		name = name,
		size = place.text,
		stroke = LOOK.Stroke,
		fill = look.Fill,
		tint = look.Outline,
	})
	Layers.own(trove, line)
	line.instance.Position = UDim2.fromOffset(0, place.top)
	line.instance.Size = UDim2.new(1, 0, 0, place.tall)
	return line
end

-- The two lines in each color, hidden, under `parent`.
local function buildVoices(parent: Frame, trove: Packages.Trove): { [string]: Voice }
	local voices: { [string]: Voice } = {}
	for tone in LOOK.Tones do
		local title = { top = 0, tall = LOOK.Title, text = LOOK.TitleText }
		local line = { top = 0, tall = LOOK.Line.Y, text = LOOK.Text }
		voices[tone] = {
			title = buildLine(parent, "Title", tone, title, trove),
			line = buildLine(parent, "Line", tone, line, trove),
		}
	end
	return voices
end

-- What is worth saying of `view`, or nil: a Legendary has its banner, and what a star made, the star says.
local function newsOf(view: Wonder.WonderView): News?
	local name = nameOf(view.species)
	if name == nil or view.fell and view.kind ~= "Shadow" or view.kind == "Legendary" then
		return nil
	elseif view.kind == "Shadow" then
		return {
			tone = view.kind,
			title = string.format(COPY.Title, view.kind, name),
			line = string.format(COPY.Where, view.biome),
			-- The bolt brings it.
			delay = WonderLooks.Omen.StrikeAt,
			rank = 1,
		}
	end
	return {
		tone = view.kind,
		line = string.format(COPY.Sleeps, view.kind, name, view.biome),
		delay = 0,
		rank = 3,
	}
end

-- What a star made, or nil: a Shadow says it itself.
local function madeBy(view: Wonder.StarView): News?
	local name, kind = nameOf(view.species), view.kind
	if name == nil or kind == nil or kind == "Shadow" then
		return nil
	end
	return { tone = kind, line = string.format(COPY.StarMade, kind, name), delay = 0, rank = 2 }
end

-- Who saved the beast of whom, or nil when `notice` is another thing.
local function rescueOf(notice: TripTypes.Notice): News?
	local name = if notice.kind == "rescue" then nameOf(notice.species) else nil
	if notice.kind ~= "rescue" or name == nil then
		return nil
	end
	local helper, carrier = Format.name(notice.helper), Format.name(notice.carrier)
	local line = string.format(Copy.Trip.Help.News, helper, carrier, name)
	return { tone = "Rescue", line = line, delay = 0, rank = 4 }
end

-- Puts `news` in `queue`, after those that are worth as much or more; nil is nothing to say.
local function enqueue(queue: { Waiting }, news: News?)
	if news == nil then
		return
	end
	local at = #queue + 1
	while at > 1 and queue[at - 1].news.rank > news.rank do
		at -= 1
	end
	table.insert(queue, at, { news = news, waited = -news.delay })
end

-- Puts `news`, which was cut with `left` seconds to go, back in `queue`: before those that are worth as much.
local function putBack(queue: { Waiting }, news: News, left: number)
	if left < READ then
		return
	end
	local at = 1
	while queue[at] and queue[at].news.rank < news.rank do
		at += 1
	end
	table.insert(queue, at, { news = news, waited = 0, left = left })
end

-- Lets `seconds` go by for `queue`: what waits for longer than WaitSeconds is no news any more.
local function age(queue: { Waiting }, seconds: number)
	for index = #queue, 1, -1 do
		queue[index].waited += seconds
		if queue[index].waited > LOOK.WaitSeconds then
			table.remove(queue, index)
		end
	end
end

-- How far down `root`, which hangs from `layer`, its lines go to be under the clock of the night: 0 on a
-- phone, whose clock is a counter at its side.
local function dropOf(root: Frame, layer: Instance): number
	if HudLayout.isCompact(layer) then
		return 0
	end
	local under = CLOCK.Top + CLOCK.Size.Y + LOOK.Under
	return math.max(0, under - root.Position.Y.Offset) / HudLayout.growth(layer)
end

-- Puts the lines of `voice`, which say `news`, in the middle of `root`. On a phone they are as wide as a hint:
-- the buttons of the thumbs are at both sides; and at its bottom they are lower, to stay under Calm.
local function arrange(voice: Voice, news: News, root: Frame, layer: Instance)
	local isLow = root.AnchorPoint.Y == 1
	local tall = if isLow then LOOK.Low else { Title = LOOK.Title, Line = LOOK.Line.Y }
	local titleTall = if news.title then tall.Title else 0
	local top = if isLow then SIZE.Y - titleTall - tall.Line else dropOf(root, layer)
	local width = if HudLayout.isCompact(layer) then Theme.Hud.Speech.Size.X else LOOK.Line.X
	width = math.min(width, root.Size.X.Offset / HudLayout.growth(layer))
	local title, line = voice.title.instance, voice.line.instance
	title.Size = UDim2.fromOffset(width, titleTall)
	title.Position = UDim2.new(0.5, -width / 2, 0, top)
	line.Size = UDim2.fromOffset(width, tall.Line)
	line.Position = UDim2.new(0.5, -width / 2, 0, top + titleTall)
end

-- Takes away what `voice` says on `root`.
local function hush(voice: Voice, root: Frame)
	voice.title.say(nil)
	voice.line.say(nil)
	root.Visible = false
end

-- The functions that say what waits in `queue`, some seconds on, as what is said stays a while, and that put
-- it in its place again.
local function speaker(
	voices: { [string]: Voice },
	root: Frame,
	layer: Instance,
	queue: { Waiting }
): ((seconds: number, voice: Speech.Voice) -> (), () -> ())
	local now: News?, left = nil :: News?, 0
	local function say(news: News, rest: number?)
		local voice = voices[news.tone]
		now, left = news, rest or if news.title then LOOK.TitleSeconds else LOOK.Seconds
		voice.title.say(news.title)
		voice.line.say(news.line)
		arrange(voice, news, root, layer)
		root.Visible = true
	end
	local function step(seconds: number, voice: Speech.Voice)
		-- A film hides the HUD: no time goes by for what is said nor for what waits.
		if Film.isPlaying() then
			return
		end
		left -= seconds
		age(queue, seconds)
		local first = queue[1]
		voice.want(now ~= nil and left > 0 or first ~= nil and first.waited >= 0)
		if now and (left <= 0 or not voice.may()) then
			putBack(queue, now, left)
			hush(voices[now.tone], root)
			now = nil
		end
		if now == nil and first and first.waited >= 0 and voice.may() then
			table.remove(queue, 1)
			say(first.news, first.left)
		end
	end
	-- Its place moves with the screen and with what the player carries, also while it shows.
	local function settle()
		if now then
			arrange(voices[now.tone], now, root, layer)
		end
	end
	return step, settle
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function WonderNotice.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.Visible = false
	local grower, grow = HudLayout.grower(root)
	local queue: { Waiting } = {}
	local step, settle = speaker(buildVoices(grower, trove), root, parent, queue)
	root.Parent = parent
	HudLayout.followSpeech(root, parent, ctx, SIZE, trove, grow)
	trove:Connect(root:GetPropertyChangedSignal("Position"), settle)
	trove:Connect(root:GetPropertyChangedSignal("Size"), settle)
	HudLayout.follow(parent, trove, function()
		settle()
	end)
	local voice = Speech.join(parent, ctx, "Wonder", trove, function() end)
	trove:Connect(ctx.WonderControls.Appeared, function(view: Wonder.WonderView)
		enqueue(queue, newsOf(view))
	end)
	trove:Connect(ctx.WonderControls.StarCalled, function(view: Wonder.StarView)
		local line = string.format(COPY.StarFalls, view.biome)
		enqueue(queue, { tone = "Star", line = line, delay = 0, rank = 2 })
	end)
	trove:Connect(ctx.WonderControls.StarFell, function(view: Wonder.StarView)
		enqueue(queue, madeBy(view))
	end)
	trove:Connect(ctx.NetClient.Noticed, function(notice: TripTypes.Notice)
		enqueue(queue, rescueOf(notice))
	end)
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function(seconds: number)
			debug.profilebegin(NAME)
			step(seconds, voice)
			debug.profileend()
		end)
	end
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return WonderNotice
