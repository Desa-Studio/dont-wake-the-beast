--!strict
-- NewsReel: what the banner (Hud/Announcement) tells, one thing at a time, each for its seconds, and what waits
-- for its turn. A Legendary that appears is told whole before the rest.
local NightNews = require(script.Parent.NightNews)
local Theme = require(script.Parent.Parent.Theme)

export type News = NightNews.News

-- What writes the banner, brings it in and takes it out.
export type Mover = {
	read write: (news: News) -> (),
	read enter: () -> (),
	read leave: () -> (),
}

-- What the banner tells, one thing at a time.
export type Reel = {
	-- Whether it is telling something of `look`.
	read isOn: (look: Theme.NewsName) -> boolean,
	-- Tells `news` now, over whatever it was telling.
	read say: (news: News) -> (),
	-- Forgets what it tells if it is of `look`.
	read drop: (look: Theme.NewsName) -> (),
	-- Tells `news` at once or in its turn; over a Legendary that waits somewhere, always in its turn: that
	-- is told only once.
	read take: (news: News, atOnce: boolean) -> (),
	-- Moves on with the time, which does not count for what it tells while `isHeld`, for as long as it is
	-- news; returns whether there is something to tell.
	read turn: (isHeld: boolean) -> boolean,
}

-- What could not be said for this long is no news any more.
local LATE = Theme.Hud.News.Late

local NewsReel = {}

-- Puts `news` in `waiting` ahead of the rest, behind the steps of a story that already wait.
local function hurry(waiting: { News }, news: News)
	local place = 1
	while waiting[place] and waiting[place].look == news.look do
		place += 1
	end
	table.insert(waiting, place, news)
end

-- Builds an empty one that has `mover` write what it tells, by the time of `clock`.
function NewsReel.new(clock: () -> number, mover: Mover): Reel
	-- What it tells, until when, the last time it looked and for how long it was held.
	local current: News?, overAt, seenAt, held = nil, 0, 0, 0
	local waiting: { News } = {}
	local function say(news: News)
		mover.leave()
		mover.write(news)
		seenAt, held = clock(), 0
		current, overAt = news, seenAt + news.seconds
	end
	local function isOn(look: Theme.NewsName): boolean
		return current ~= nil and current.look == look
	end
	return {
		isOn = isOn,
		say = say,
		drop = function(look: Theme.NewsName)
			if isOn(look) then
				current = nil
			end
		end,
		take = function(news: News, atOnce: boolean)
			if not atOnce then
				table.insert(waiting, news)
			elseif isOn("Legendary") then
				hurry(waiting, news)
			else
				say(news)
			end
		end,
		turn = function(isHeld: boolean): boolean
			local now = clock()
			if isHeld then
				overAt += now - seenAt
				held += now - seenAt
			end
			seenAt = now
			if current and (now >= overAt or held > LATE) then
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

return NewsReel
