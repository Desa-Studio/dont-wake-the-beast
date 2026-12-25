--!strict
-- What the steps of tools/launch share: the calls, which change nothing unless it was ordered, and
-- the record of the pictures already uploaded.
local serde = require("@lune/serde")

local LaunchCalls = require("./LaunchCalls")
local LaunchHttp = require("./LaunchHttp")
local LaunchPlan = require("./LaunchPlan")

-- Everything a run touches comes in here, so the cases run it against a Roblox in memory.
export type World = {
	plan: LaunchPlan.Plan,
	target: LaunchCalls.Target,
	steps: { string },
	-- Without it, a run only reads and says what it would do.
	mayWrite: boolean,
	send: (LaunchHttp.Request) -> LaunchHttp.Response,
	read: (path: string) -> string,
	exists: (path: string) -> boolean,
	write: (path: string, text: string) -> (),
	say: (line: string) -> (),
	wait: (seconds: number) -> (),
	-- The date in Greenwich, as 2026-12-25.
	today: () -> string,
}

-- Reason: answers of Roblox; each step checks the fields it reads.
export type Json = { [string]: any }

-- By the content of the picture: its asset, and its id on the home page of each game.
export type Record = { images: { [string]: string }, home: { [string]: string } }

local LaunchIo = {}

local RECORD = "assets/page/uploads.json"
-- Roblox takes three creations a second of the slowest kind.
local PAUSE = 0.4
local POLL_SECONDS = 2
local POLL_ATTEMPTS = 60

local HINTS: { [number]: string } = {
	[401] = `the key in {LaunchCalls.KEY_VARIABLE} was rejected: it is wrong, it expired or the VPN changed the IP`,
	[409] = "close the place in Studio and run it again",
	[429] = "too many calls: wait a minute and run it again",
}
table.freeze(HINTS)

local function decode(body: string): Json
	local ok, decoded = pcall(function(): unknown
		return serde.decode("json", body)
	end)
	-- Reason: external JSON, narrowed to a table here.
	return if ok and type(decoded) == "table" then decoded :: Json else {}
end

-- Returns the object in a field of an answer, or an empty one.
function LaunchIo.object(answer: Json, field: string): Json
	local value = answer[field]
	-- Reason: external JSON, narrowed to a table on this line.
	return if type(value) == "table" then value :: Json else {}
end

-- Returns the list in a field of an answer, or an empty one.
function LaunchIo.list(answer: Json, field: string): { Json }
	local value = answer[field]
	-- Reason: external JSON, narrowed to a table on this line.
	return if type(value) == "table" then value :: any else {}
end

local function explain(request: LaunchHttp.Request, response: LaunchHttp.Response): string
	local hint = if response.statusCode == 403
		then `the key needs {request.needs} on this game`
		else HINTS[response.statusCode] or ""
	return `HTTP {response.statusCode} in {request.method} {request.url}. {hint} Roblox said: {string.sub(
		response.body,
		1,
		400
	)}`
end

-- Sends a call and returns its answer and nil, or nothing and the refusal.
function LaunchIo.try(world: World, request: LaunchHttp.Request): (Json?, string?, Json?)
	local isWrite = request.method ~= "GET"
	assert(world.mayWrite or not isWrite, "a run that only looks tried to change something")
	assert(LaunchHttp.isRoblox(request.url), "the key only travels to Roblox")
	local response = world.send(request)
	if isWrite then
		world.wait(PAUSE)
	end
	if not response.ok then
		return nil, explain(request, response), decode(response.body)
	end
	return decode(response.body), nil, nil
end

-- Sends a call and returns its answer; a refusal ends the step.
function LaunchIo.call(world: World, request: LaunchHttp.Request): Json
	local answer, problem = LaunchIo.try(world, request)
	if answer == nil then
		error(problem, 0)
	end
	return answer
end

-- Says a change and does it, or only says it when nothing was ordered.
function LaunchIo.act(world: World, change: string, doIt: () -> ())
	world.say(`  {if world.mayWrite then "" else "would "}{change}`)
	if world.mayWrite then
		doIt()
	end
end

-- Asks until `answer` gives something.
function LaunchIo.poll<T>(world: World, what: string, answer: () -> T?): T
	for _ = 1, POLL_ATTEMPTS do
		local found = answer()
		if found ~= nil then
			return found
		end
		world.wait(POLL_SECONDS)
	end
	return error(`{what} did not finish in {POLL_ATTEMPTS * POLL_SECONDS} s; run it again`, 0)
end

function LaunchIo.record(world: World): Record
	local saved: Json = if world.exists(RECORD) then decode(world.read(RECORD)) else {}
	return { images = LaunchIo.object(saved, "images"), home = LaunchIo.object(saved, "home") }
end

function LaunchIo.saveRecord(world: World, record: Record)
	world.write(RECORD, serde.encode("json", record, true) .. "\n")
end

-- What tells a picture from another, whatever its name.
function LaunchIo.mark(picture: string): string
	return serde.hash("sha256", picture)
end

return LaunchIo
