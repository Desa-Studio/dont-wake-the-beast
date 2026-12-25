--!strict
-- The suite in groups of spec files, each in a run of its own, one after the other. An Open Cloud
-- task lives five minutes at most and the whole suite takes longer; and one Studio runs out of
-- memory before the end of it: on 2026-12-25, with 4,535 tests, it said `not enough memory` and
-- hung until its time was over. The groups come from the files on disk: a new spec file needs no
-- list, and the number of groups grows with the suite.
local serde = require("@lune/serde")

local Files = require("./Files")

export type Deps = {
	-- Runs one group and returns its exit code and the JSON report it wrote, if any.
	run: (arguments: { string }) -> (number, string?),
	clock: () -> number,
	wait: (seconds: number) -> (),
	say: (line: string) -> (),
}

type Report = { files: { string }, tests: number }

local CloudSuite = {}

-- A task lives 300 s. The first run in groups of 70, on 2026-12-23, took 40 to 62 s in four of them
-- and 155 s in the one with UI/Layouts.spec, which takes 84 s by itself in Studio.
CloudSuite.FILES_PER_GROUP = 70

-- Open Cloud creates five tasks per minute for all the runs of a key owner. With this gap a run
-- creates three at most, and one more after an upload, to check that the place boots.
local SECONDS_BETWEEN_STARTS = 25
-- Exit code of the runner when a test failed. Any other failure is of the run itself.
local TESTS_FAILED = 1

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

-- Runs `files` in groups with `arguments` in front of each and returns the exit code of the suite.
-- A broken test does not hide the groups after it; a failure of the run itself ends the suite.
function CloudSuite.run(files: { string }, arguments: { string }, deps: Deps): number
	if #files == 0 then
		deps.say("cloud suite: there are no spec files to run")
		return 1
	end
	local groups = CloudSuite.split(files)
	local ran: { [string]: number } = {}
	local summary: { string } = {}
	local worst = 0
	local failure: number? = nil
	for index, group in groups do
		local started = deps.clock()
		local call = table.move(group, 1, #group, #arguments + 1, table.clone(arguments))
		local code, text = deps.run(call)
		local seconds = deps.clock() - started
		-- A run that failed may leave half a report, which says nothing its exit code does not.
		local finished = code == 0 or code == TESTS_FAILED
		local report = readReport(if finished then text else nil)
		for _, path in report.files do
			ran[path] = (ran[path] or 0) + 1
		end
		local line = `group {index}/{#groups}: {#group} files, {report.tests} tests, `
			.. string.format("%.0f s", seconds)
		table.insert(summary, if code == 0 then line else `{line}, exit {code}`)
		if not finished then
			failure = code
			break
		end
		worst = math.max(worst, code)
		if index < #groups then
			deps.wait(math.max(0, SECONDS_BETWEEN_STARTS - seconds))
		end
	end
	for _, line in summary do
		deps.say(line)
	end
	if failure then
		return failure
	end
	local problems = problemsOf(files, ran)
	for _, problem in problems do
		deps.say(`cloud suite: {problem}`)
	end
	return if #problems > 0 then TESTS_FAILED else worst
end

return CloudSuite
