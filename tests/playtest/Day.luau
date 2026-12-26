--!strict
-- Day: a server where the kids of tests/playtest play, one or several at once. It moves the clock a tick
-- at a time, looks at what must always hold (WholeServer) and at what the services count as a failure,
-- and notes when each kid got to each thing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)
local AnyRequest = require(ReplicatedStorage.Tests.security.AnyRequest)
local WholeServer = require(ReplicatedStorage.Tests.security.WholeServer)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local Ground = require(script.Parent.Ground)
local Kid = require(script.Parent.Kid)

type Kid = Kid.Kid
export type Act = (kid: Kid) -> ()

-- `saved` over the profile of a new player who has not done the tutorial.
export type Part = {
	read extras: Kid.Extra?,
	read name: string,
	read saved: PenSteps.Saved?,
	read isCareful: boolean?,
	read act: Act,
}

export type Day = {
	read h: ServerHarness.Harness,
	read kids: { Kid },
	read acts: { [Kid]: Act },
	-- What the services counted as a failure (security/Failures).
	read failures: { string },
	-- The second, from the start, when each kid first had each thing.
	read marks: { [string]: { [string]: number } },
	read startedAt: number,
}

local FIRST_ID = 8000000001
-- How many ticks pass between two looks at the server, and between two rests of the thread: Roblox stops a
-- script that runs for long without yielding.
local LOOK_TICKS = 10
local REST_TICKS = 100

local Day = {}

-- A day in the server of `h` where each of `parts` enters with its luck, out of `seed`.
function Day.new(h: ServerHarness.Harness, failures: { string }, parts: { Part }, seed: number): Day
	AnyRequest.openShop(h)
	local kids: { Kid }, acts: { [Kid]: Act }, ids: { number } = {}, {}, {}
	local marks, ground = {}, Ground.of(seed)
	for index in parts do
		table.insert(ids, FIRST_ID + index - 1)
	end
	for index, part in parts do
		local kid = Kid.new(h, {
			id = ids[index],
			name = part.name,
			seed = seed * 100 + index,
			ids = ids,
			ground = ground,
			isCareful = part.isCareful == true,
			extras = part.extras,
		})
		local saved: PenSteps.Saved = { tutorialStep = 0 }
		for field, value in part.saved or {} do
			saved[field] = value
		end
		Kid.enter(kid, saved)
		table.insert(kids, kid)
		acts[kid], marks[part.name] = part.act, {}
	end
	h.ctx.Trip.TripEnded:Connect(function(session: Context.Session, reason: string)
		local kid = kids[session.userId - FIRST_ID + 1]
		if reason == "delivered" then
			kid.delivered += 1
		else
			kid.lost += 1
		end
	end)
	return {
		h = h,
		kids = kids,
		acts = acts,
		failures = failures,
		marks = marks,
		startedAt = h.clock:now(),
	}
end

-- Notes what `kid` has for the first time.
local function mark(day: Day, kid: Kid)
	local session = Kid.sessionOf(kid)
	local profile = if session then session.profile else nil
	if profile == nil then
		return
	end
	local marks, now = day.marks[kid.name], day.h.clock:now() - day.startedAt
	local function note(name: string, has: boolean)
		if has and marks[name] == nil then
			marks[name] = now
		end
	end
	note("beast", next(profile.collection) ~= nil)
	-- Reason: the levels are read by the name of the upgrade.
	for _, level in (profile.upgrades :: any) :: { [string]: number } do
		note("upgrade", level > 0)
	end
	note("tutorial", profile.tutorialStep >= 7)
	for _, biome in profile.biomes do
		note(biome, true)
	end
	for count = 1, profile.rebirths do
		note(`rebirth {count}`, true)
	end
end

-- The pairs of `counts` as text, in order.
local function listed(counts: { [string]: number }): string
	local texts = {}
	for name, count in counts do
		table.insert(texts, `{name} {math.floor(count)}`)
	end
	table.sort(texts)
	return table.concat(texts, ", ")
end

-- What each kid did, what it was refused and when it got to each thing, in lines.
function Day.report(day: Day): string
	local lines = {}
	for _, kid in day.kids do
		table.insert(lines, `{kid.name}: {kid.delivered} home, {kid.lost} lost`)
		table.insert(lines, `  first at: {listed(day.marks[kid.name])}`)
		table.insert(lines, `  taken: {listed(kid.taken)}`)
		table.insert(lines, `  refused: {listed(kid.refused)}`)
	end
	return table.concat(lines, "\n")
end

-- Throws with the story of every kid if something is wrong in the server.
function Day.look(day: Day)
	local problems = WholeServer.problems(day.h)
	table.move(day.failures, 1, #day.failures, #problems + 1, problems)
	for _, kid in day.kids do
		table.move(kid.stuck, 1, #kid.stuck, #problems + 1, problems)
	end
	if #problems > 0 then
		local told = { table.concat(problems, "; ") }
		for _, kid in day.kids do
			table.insert(told, `{kid.name}:\n{table.concat(kid.story, "\n")}`)
		end
		table.insert(told, Day.report(day))
		error(table.concat(told, "\n"), 0)
	end
	for _, kid in day.kids do
		mark(day, kid)
	end
	-- What was sent to the clients is not read again: a long day would keep all of it.
	for _, sent in { day.h.sent, day.h.notices } do
		for _, list in sent do
			table.clear(list)
		end
	end
end

-- Every kid does its part, or `act` when it is given, for `seconds` or until all of them finish. Returns
-- whether they did.
function Day.run(day: Day, seconds: number, act: Act?): boolean
	local threads: { [Kid]: thread } = {}
	for _, kid in day.kids do
		threads[kid] = coroutine.create(act or day.acts[kid])
	end
	local isBusy = true
	for tick = 1, math.ceil(seconds / Kid.TICK) do
		isBusy = false
		for _, kid in day.kids do
			local thread = threads[kid]
			if coroutine.status(thread) == "dead" then
				continue
			end
			isBusy = true
			local ok, failure = coroutine.resume(thread, kid)
			if not ok then
				error(`{kid.name}: {failure}\n{debug.traceback(thread)}`, 0)
			end
		end
		if not isBusy then
			break
		end
		day.h.clock:advance(Kid.TICK)
		day.h.frame:Fire(Kid.TICK)
		if tick % LOOK_TICKS == 0 then
			Day.look(day)
		end
		if tick % REST_TICKS == 0 then
			task.wait()
		end
	end
	for _, thread in threads do
		coroutine.close(thread)
	end
	-- What the last ticks threw is told a moment later.
	task.wait()
	Day.look(day)
	return not isBusy
end

return Day
