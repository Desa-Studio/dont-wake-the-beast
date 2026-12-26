--!strict
-- TripWords: what each notice of a trip gives Hud/TripNews to say, and where that goes among what waits.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

export type Tone =
	"lost"
	| "comfort"
	| "close"
	| "saved"
	| "helping"
	| "thanks"
	| "chased"
	| "outran"
	| "watch"
-- One thing to say, and since when it waits. `about` is what a player is told of once that it names, if any.
export type News = {
	read tone: Tone,
	read title: string,
	read line: string,
	read since: number,
	read about: TripTypes.Tip?,
}

local TEXTS = Copy.Trip
-- What is said of a mother, by what she did.
local GUARD: { [TripTypes.GuardEvent]: { read Title: string, read Detail: string } } =
	{ first = TEXTS.Guard.First, woke = TEXTS.Guard.Woke, outran = TEXTS.Guard.Outran }
table.freeze(GUARD)
-- What of the ground each cause names.
local ABOUT: { [TripTypes.LossCause]: TripTypes.Obstacle } = { holes = "pothole", rocks = "rock" }
table.freeze(ABOUT)

local TripWords = {}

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
function TripWords.of(notice: TripTypes.Notice, now: number): { News }
	if notice.kind == "lost" then
		local why = TEXTS.Why[notice.cause]
		local line = if notice.count > 1 then string.format(why.many, notice.count) else why.one
		local title = string.format(TEXTS.Comfort.Title, Format.short(notice.speed))
		local about = ABOUT[notice.cause]
		local lost: News =
			{ tone = "lost", title = TEXTS.Lost, line = line, since = now, about = about }
		local comfort: News =
			{ tone = "comfort", title = title, line = TEXTS.Comfort.Detail, since = now }
		return if notice.speed > 0 then { lost, comfort } else { lost }
	elseif notice.kind == "close" then
		local line = closeLine(notice.seconds, notice.coins)
		return { { tone = "close", title = TEXTS.Close.Title, line = line, since = now } }
	elseif notice.kind == "watch" then
		local words = TEXTS.Watch[notice.obstacle]
		local about = notice.obstacle
		return {
			{
				tone = "watch",
				title = words.Title,
				line = words.Detail,
				since = now,
				about = about,
			},
		}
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

-- Puts `news` in `waiting`, the first of which may be on screen. What to watch on the ground is the least urgent
-- and told once in a life: anything else goes before it, and only a lost beast that names the same takes it out.
-- `isUrgent` goes before all, and takes out the order of who helped before, which is no longer true. Returns
-- whether what was first is not any more.
function TripWords.queue(waiting: { News }, news: { News }, isUrgent: boolean): boolean
	local first = waiting[1]
	for _, one in news do
		if one.tone == "lost" and one.about then
			for index = #waiting, 1, -1 do
				if waiting[index].tone == "watch" and waiting[index].about == one.about then
					table.remove(waiting, index)
				end
			end
		end
	end
	if isUrgent and first and first.tone == "helping" then
		table.remove(waiting, 1)
	end
	local place = if isUrgent then 1 else #waiting + 1
	while not isUrgent and news[1] and news[1].tone ~= "watch" and place > 1 do
		if waiting[place - 1].tone ~= "watch" then
			break
		end
		place -= 1
	end
	for offset, one in news do
		table.insert(waiting, place + offset - 1, one)
	end
	return first ~= nil and waiting[1] ~= first
end

return TripWords
