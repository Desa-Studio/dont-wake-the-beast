--!strict
-- The suite in groups of spec files, each in a run of its own, one after the other. An Open Cloud
-- task lives five minutes at most and the whole suite takes longer; and one Studio runs out of
-- memory before the end of it: on 2026-12-25, with 4,535 tests, it said `not enough memory` and
-- hung until its time was over. The groups come from the files on disk: a new spec file needs no
-- list, and the number of groups grows with the suite.
local serde = require("@lune/serde")

local Files = require("./Files")
local RunnerErrors = require("./RunnerErrors")

export type Deps = {
	-- Runs one group and returns its exit code, the JSON report it wrote, if any, and what it printed.
	run: (arguments: { string }) -> (number, string?, string?),
	clock: () -> number,
	wait: (seconds: number) -> (),
	say: (line: string) -> (),
}

type Report = { files: { string }, tests: number }

-- What came of one run of a group.
type Outcome = {
	code: number,
	report: Report,
	seconds: number,
	finished: boolean,
	-- Why it was lost, when it may run again.
	loss: RunnerErrors.Loss?,
}
-- What the runs lost so far have used up, in the whole suite.
type Spent = { time: number, service: number, seconds: number }

local CloudSuite = {}

-- A task lives 300 s, and a slow machine of Roblox may take over three times as long as the others: on 2026-12-25
-- a group that takes 96 s died there. With 70 the slowest took up to 206 s; with 50, 109 s, and the whole suite
-- 16 minutes. The slowest can still die on such a machine: that is what the second try is for. Smaller groups
-- would leave it no room in the job of GitHub, since each one costs 10 to 15 s to start.
CloudSuite.FILES_PER_GROUP = 50

-- Open Cloud creates five tasks per minute for all the runs of a key owner. With this gap a run
-- creates three at most, and one more after an upload, to check that the place boots.
local SECONDS_BETWEEN_STARTS = 25
-- Exit code of the runner when a test failed. Any other failure is of the run itself.
local TESTS_FAILED = 1
-- How many groups of a suite may run again because their time was over. A slow machine of Roblox takes one; a
-- second one is something else, and has to be seen.
local MOST_AGAIN = 1
-- Seconds before each new try when apis.roblox.com fails: as many tries as waits, in the whole suite. The runner
-- has already asked for some seconds when it gives up; an outage longer than this has to be seen.
local SERVICE_WAITS: { number } = table.freeze({ 30, 60, 120 })
-- The job of GitHub lasts 35 minutes and the suite takes 16: no group runs again once the lost runs and the waits
-- after them add up to more than this. The last try is on top: if it hangs too, GitHub may end the job first.
CloudSuite.MOST_LOST_SECONDS = 720
local ORDINALS: { string } = table.freeze({ "first", "second", "third", "fourth", "fifth" })

-- The spec files among `files`: the same ones `include` of jest.config.luau gives to Studio.
function CloudSuite.specsOf(files: { Files.SourceFile }): { string }
	local specs = {}
	for _, file in files do
		if string.match(file.path, "^tests/.*%.spec%.luau$") then
			table.insert(specs, file.path)
		end
	end
	return specs
end

-- Shares `files` out among groups of FILES_PER_GROUP at most. Neighbours go to different groups:
-- the slow specs come together in a few folders.
function CloudSuite.split(files: { string }): { { string } }
	local count = math.ceil(#files / CloudSuite.FILES_PER_GROUP)
	local groups: { { string } } = {}
	for index = 1, count do
		groups[index] = {}
	end
	for index, path in files do
		table.insert(groups[(index - 1) % count + 1], path)
	end
	return groups
end

-- Reads which spec files a JSON report of the runner says it ran.
local function readReport(text: string?): Report
	local report: Report = { files = {}, tests = 0 }
	if text == nil then
		return report
	end
	-- Reason: external JSON of the pinned runner; a report of another shape is an error to see.
	local decoded: any = serde.decode("json", text)
	report.tests = decoded.numTotalTests
	for _, result in decoded.testResults do
		table.insert(report.files, (string.gsub(result.testFilePath, "\\", "/")))
	end
	return report
end

-- Names every file of `expected` that did not run exactly once.
local function problemsOf(expected: { string }, ran: { [string]: number }): { string }
	local problems = {}
	for _, path in expected do
		local times = ran[path] or 0
		if times ~= 1 then
			table.insert(problems, `{path} ran {times} times, not once`)
		end
	end
	return problems
end

-- Why a run that did not finish may be tried again, or nil. One that wrote anything of its tests is not lost to the
-- service: what it says has to be seen.
local function lossOf(report: string?, output: string?): RunnerErrors.Loss?
	local loss = RunnerErrors.lossOf(output)
	return if loss and loss.kind == "service" and report ~= nil then nil else loss
end

-- Runs one group, whose files are already among `arguments`.
local function runGroup(arguments: { string }, deps: Deps): Outcome
	local started = deps.clock()
	local code, text, output = deps.run(arguments)
	-- A run that failed may leave half a report, which says nothing its exit code does not.
	local finished = code == 0 or code == TESTS_FAILED
	return {
		code = code,
		report = readReport(if finished then text else nil),
		seconds = deps.clock() - started,
		finished = finished,
		loss = if finished then nil else lossOf(text, output),
	}
end

local function secondsText(seconds: number): string
	return string.format("%.0f s", seconds)
end

-- How long to wait before trying again a group lost as `outcome` says, or nil when there are no tries left.
local function waitBefore(loss: RunnerErrors.Loss, outcome: Outcome, spent: Spent): number?
	local wait: number? = if loss.kind == "service"
		then SERVICE_WAITS[spent.service + 1]
		elseif spent.time < MOST_AGAIN then math.max(
			0,
			SECONDS_BETWEEN_STARTS - outcome.seconds
		)
		else nil
	if wait == nil or spent.seconds + outcome.seconds + wait > CloudSuite.MOST_LOST_SECONDS then
		return nil
	end
	return wait
end

-- What to say of a group that was just lost: `wait` is nil when it does not run again.
local function newsOf(name: string, loss: RunnerErrors.Loss, seconds: number, wait: number?): string
	if loss.kind == "time" then
		return `{name}: Roblox ended it for its time after {secondsText(seconds)}. `
			.. (if wait then "Once more." else "No tries left.")
	end
	return `{name}: {loss.who} from apis.roblox.com after {secondsText(seconds)}, without a result of any test. `
		.. (if wait then `Again in {secondsText(wait)}.` else "No tries left.")
end

-- Runs a group until it finishes, fails for good or has no tries left. Returns its last run and the lost ones.
local function runUntilDone(
	name: string,
	call: { string },
	deps: Deps,
	spent: Spent
): (Outcome, { Outcome })
	local lost: { Outcome } = {}
	while true do
		local outcome = runGroup(call, deps)
		local loss = outcome.loss
		if loss == nil then
			return outcome, lost
		end
		local wait = waitBefore(loss, outcome, spent)
		deps.say(newsOf(name, loss, outcome.seconds, wait))
		if wait == nil then
			return outcome, lost
		end
		table.insert(lost, outcome)
		if loss.kind == "time" then
			spent.time += 1
		else
			spent.service += 1
		end
		spent.seconds += outcome.seconds + wait
		deps.wait(wait)
	end
end

-- The line of the summary for a group: `name`, how many files it has, what came of it and, when it ran more than
-- once, who ended each run before and after how long.
local function lineOf(name: string, files: number, outcome: Outcome, lost: { Outcome }): string
	local line =
		`{name}: {files} files, {outcome.report.tests} tests, {secondsText(outcome.seconds)}`
	if outcome.code ~= 0 then
		line ..= `, exit {outcome.code}`
	end
	for index, one in lost do
		local who = if one.loss then one.loss.who else "Roblox"
		line ..= `, {string.upper(ORDINALS[index + 1])} TRY: {who} ended the {ORDINALS[index]} after ` .. secondsText(
			one.seconds
		)
	end
	return line
end

-- Says how the suite went and returns its exit code: `failure` when a run failed, or `worst`, that of its tests,
-- once every one of `files` ran.
local function finish(
	files: { string },
	ran: { [string]: number },
	deps: Deps,
	worst: number,
	failure: number?
): number
	if failure then
		return failure
	end
	local problems = problemsOf(files, ran)
	for _, problem in problems do
		deps.say(`cloud suite: {problem}`)
	end
	return if #problems > 0 then TESTS_FAILED else worst
end

-- Runs `files` in groups with `arguments` in front of each and returns the exit code of the suite.
-- A broken test does not hide the groups after it; a failure of the run itself ends the suite, but for a group
-- that Roblox ended for its time or whose calls it did not answer, which runs again.
function CloudSuite.run(files: { string }, arguments: { string }, deps: Deps): number
	if #files == 0 then
		deps.say("cloud suite: there are no spec files to run")
		return 1
	end
	local groups = CloudSuite.split(files)
	local ran: { [string]: number } = {}
	local summary: { string } = {}
	local worst = 0
	local spent: Spent = { time = 0, service = 0, seconds = 0 }
	local failure: number? = nil
	for index, group in groups do
		local name = `group {index}/{#groups}`
		local call = table.move(group, 1, #group, #arguments + 1, table.clone(arguments))
		local outcome, lost = runUntilDone(name, call, deps, spent)
		for _, path in outcome.report.files do
			ran[path] = (ran[path] or 0) + 1
		end
		table.insert(summary, lineOf(name, #group, outcome, lost))
		if not outcome.finished then
			failure = outcome.code
			break
		end
		worst = math.max(worst, outcome.code)
		if index < #groups then
			deps.wait(math.max(0, SECONDS_BETWEEN_STARTS - outcome.seconds))
		end
	end
	for _, line in summary do
		deps.say(line)
	end
	if spent.time > 0 then
		deps.say(`cloud suite: {spent.time} group ran again, because Roblox ended it for its time`)
	end
	if spent.service > 0 then
		local tries = if spent.service == 1 then "try" else "tries"
		deps.say(`cloud suite: {spent.service} {tries} lost to apis.roblox.com, and run again`)
	end
	return finish(files, ran, deps, worst, failure)
end

return CloudSuite
