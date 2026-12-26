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
	-- Gives what it tells all its seconds again, from now on, if it is of `look`.
	read renew: (look: Theme.NewsName) -> (),
	-- Forgets what it tells if it is of `look`.
	read drop: (look: Theme.NewsName) -> (),
	-- Tells `news` at once or in its turn; over a Legendary that waits somewhere, always in its turn: that
	-- is told only once.
	read take: (news: News, atOnce: boolean) -> (),
	-- Moves on with the time, which does not count for what it tells while `isHeld`; with `ages` that makes it,
	-- and what waits, old news in the end. Returns whether there is something to tell.
	read turn: (isHeld: boolean, ages: boolean) -> boolean,
}

-- What another voice covered for this long is no news any more.
local LATE = Theme.Hud.News.Late

-- What waits for its turn, and how long the banner had been covered in all when it came.
type Waiting = { read news: News, read since: number }

-- What a reel tells, until when, and the last time it looked. `covered` is for how long other voices have covered
-- it in all, and `since`, how long that was when what it tells came.
type State = {
	current: News?,
	overAt: number,
	seenAt: number,
	covered: number,
	since: number,
	read waiting: { Waiting },
}

local NewsReel = {}

-- Puts `one` in `waiting` ahead of the rest, behind the steps of a story that already wait.
local function hurry(waiting: { Waiting }, one: Waiting)
	local place = 1
	while waiting[place] and waiting[place].news.look == one.news.look do
		place += 1
	end
	table.insert(waiting, place, one)
end

-- Takes out of what waits in `state` the next one that is still news.
local function nextOf(state: State): Waiting?
	local one = table.remove(state.waiting, 1)
	while one and state.covered - one.since > LATE do
		one = table.remove(state.waiting, 1)
	end
	return one
end

-- Has `state` get to `now`; what the time does not count for and what gets old, as Reel.turn says it.
local function pass(state: State, now: number, isHeld: boolean, ages: boolean)
	local seconds = now - state.seenAt
	state.seenAt = now
	-- With nothing to tell nobody looks: that time covered nothing.
	if state.current == nil then
		return
	end
	state.overAt += if isHeld then seconds else 0
	state.covered += if ages then seconds else 0
	if now >= state.overAt or state.covered - state.since > LATE then
		state.current = nil
	end
end

-- Builds an empty one that has `mover` write what it tells, by the time of `clock`.
function NewsReel.new(clock: () -> number, mover: Mover): Reel
	local state: State =
		{ current = nil, overAt = 0, seenAt = 0, covered = 0, since = 0, waiting = {} }
	local function tell(news: News, since: number)
		mover.leave()
		mover.write(news)
		state.current, state.since, state.seenAt = news, since, clock()
		state.overAt = state.seenAt + news.seconds
	end
	local function isOn(look: Theme.NewsName): boolean
		local current = state.current
		return current ~= nil and current.look == look
	end
	return {
		isOn = isOn,
		say = function(news: News)
			tell(news, state.covered)
		end,
		renew = function(look: Theme.NewsName)
			local current = state.current
			if current and isOn(look) then
				state.overAt = clock() + current.seconds
			end
		end,
		drop = function(look: Theme.NewsName)
			if isOn(look) then
				state.current = nil
			end
		end,
		take = function(news: News, atOnce: boolean)
			local one = { news = news, since = state.covered }
			if not atOnce then
				table.insert(state.waiting, one)
			elseif isOn("Legendary") then
				hurry(state.waiting, one)
			else
				tell(news, one.since)
			end
		end,
		turn = function(isHeld: boolean, ages: boolean): boolean
			pass(state, clock(), isHeld, ages)
			local one = if state.current then nil else nextOf(state)
			if one then
				tell(one.news, one.since)
			end
			return state.current ~= nil
		end,
	}
end

return NewsReel
