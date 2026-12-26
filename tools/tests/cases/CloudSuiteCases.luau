--!strict
-- Cases for the suite in groups: how the spec files are shared out among the Open Cloud tasks and
-- what the gate does with the outcome of each one.
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local CloudSuite = require("../../lib/CloudSuite")
local Harness = require("../Harness")

local test, expectEqual, expectContains = Harness.test, Harness.expectEqual, Harness.expectContains

type Call = { arguments: string, startedAt: number }
type Fake = { calls: { Call }, lines: { string }, deps: CloudSuite.Deps }

local function specs(count: number): { string }
	local files = {}
	for index = 1, count do
		files[index] = string.format("tests/Spec%03d.spec.luau", index)
	end
	return files
end

-- What the runner writes for a group: one entry per spec file that ran.
local function reportOf(files: { string }): string
	local results = {}
	for _, path in files do
		table.insert(results, { testFilePath = path })
	end
	return serde.encode("json", { numTotalTests = 10 * #files, testResults = results })
end

-- The spec files among the arguments of a call.
local function specsOf(arguments: { string }): { string }
	local files = {}
	for _, argument in arguments do
		if string.match(argument, "%.spec%.luau$") then
			table.insert(files, argument)
		end
	end
	return files
end

type Answer = (index: number, files: { string }) -> (number, string?)

-- A runner that takes `seconds` per call, or those of the list for each one, and prints the one of `outputs` for
-- it. `answer` gives the exit code and the report of the call `index`; without it every group passes and reports
-- the files it was given.
local function fake(
	seconds: number | { number },
	answer: Answer?,
	outputs: { [number]: string }?
): Fake
	local now = 0
	local calls: { Call } = {}
	local lines: { string } = {}
	local deps: CloudSuite.Deps = {
		run = function(arguments: { string }): (number, string?, string?)
			table.insert(calls, { arguments = table.concat(arguments, " "), startedAt = now })
			now += if type(seconds) == "number" then seconds else seconds[#calls]
			local files = specsOf(arguments)
			local output = if outputs then outputs[#calls] else nil
			if answer then
				local code, report = answer(#calls, files)
				return code, report, output
			end
			return 0, reportOf(files), output
		end,
		clock = function(): number
			return now
		end,
		wait = function(duration: number)
			now += duration
		end,
		say = function(line: string)
			table.insert(lines, line)
		end,
	}
	return { calls = calls, lines = lines, deps = deps }
end

test("the spec files of the cloud are the ones jest.config.luau gives to Studio", function()
	local found = CloudSuite.specsOf({
		Harness.file("tests/smoke.spec.luau", {}),
		Harness.file("tests/shared/Rules/One.spec.luau", {}),
		Harness.file("tests/fakes/FakeClock.luau", {}),
	})
	expectEqual(
		table.concat(found, " "),
		"tests/smoke.spec.luau tests/shared/Rules/One.spec.luau",
		"files"
	)
	expectContains(
		fs.readFile("jest.config.luau"),
		'include = { "tests/**/*.spec.luau" }',
		"what Studio runs"
	)
end)

test("every spec file goes to exactly one group, and no group passes the size", function()
	local files = specs(CloudSuite.FILES_PER_GROUP * 3 + 1)
	local groups = CloudSuite.split(files)
	expectEqual(#groups, 4, "groups")
	local seen: { [string]: number } = {}
	for _, group in groups do
		expectEqual(#group <= CloudSuite.FILES_PER_GROUP, true, "size of a group")
		for _, path in group do
			seen[path] = (seen[path] or 0) + 1
		end
	end
	for _, path in files do
		expectEqual(seen[path], 1, path)
	end
end)

test("neighbouring files go to different groups, so a slow folder is shared out", function()
	local groups = CloudSuite.split(specs(CloudSuite.FILES_PER_GROUP + 1))
	expectEqual(groups[1][1], "tests/Spec001.spec.luau", "first group")
	expectEqual(groups[2][1], "tests/Spec002.spec.luau", "second group")
	expectEqual(groups[1][2], "tests/Spec003.spec.luau", "back to the first")
end)

test("the suite passes when every group passes, with the base arguments in each call", function()
	local runner = fake(60)
	local files = specs(CloudSuite.FILES_PER_GROUP * 2)
	local code = CloudSuite.run(files, { "--backend", "open-cloud" }, runner.deps)
	expectEqual(code, 0, "exit code")
	expectEqual(#runner.calls, 2, "tasks")
	for _, call in runner.calls do
		expectContains(call.arguments, "--backend open-cloud", "arguments")
	end
end)

test("the summary gives the files, the tests and the seconds of each group", function()
	local runner = fake(61)
	CloudSuite.run(specs(2), {}, runner.deps)
	expectContains(table.concat(runner.lines, "\n"), "group 1/1: 2 files, 20 tests, 61 s", "lines")
end)

test("a spec file that no group ran fails the suite, and is named", function()
	local runner = fake(60, function(_, files): (number, string?)
		return 0, reportOf({ files[1] })
	end)
	local code = CloudSuite.run(specs(2), {}, runner.deps)
	expectEqual(code, 1, "exit code")
	expectContains(table.concat(runner.lines, "\n"), "tests/Spec002.spec.luau ran 0 times", "lines")
end)

test("a spec file that ran in two groups fails the suite, and is named", function()
	local all = specs(CloudSuite.FILES_PER_GROUP + 1)
	local runner = fake(60, function(_, files): (number, string?)
		local ran = table.clone(files)
		if ran[1] ~= all[1] then
			table.insert(ran, all[1])
		end
		return 0, reportOf(ran)
	end)
	expectEqual(CloudSuite.run(all, {}, runner.deps), 1, "exit code")
	expectContains(table.concat(runner.lines, "\n"), "tests/Spec001.spec.luau ran 2 times", "lines")
end)

test("a group that passes without a report fails the suite", function()
	local runner = fake(60, function(): (number, string?)
		return 0, nil
	end)
	expectEqual(CloudSuite.run(specs(1), {}, runner.deps), 1, "exit code")
end)

test("a suite without spec files fails", function()
	local runner = fake(60)
	expectEqual(CloudSuite.run({}, {}, runner.deps), 1, "exit code")
	expectEqual(#runner.calls, 0, "tasks")
end)

test("a group with a broken test does not hide the next ones, and its code is kept", function()
	local runner = fake(60, function(index, files): (number, string?)
		return if index == 1 then 1 else 0, reportOf(files)
	end)
	local code = CloudSuite.run(specs(CloudSuite.FILES_PER_GROUP * 3), {}, runner.deps)
	expectEqual(code, 1, "exit code")
	expectEqual(#runner.calls, 3, "tasks")
end)

test("a broken test does not hide a spec file that did not run", function()
	local runner = fake(60, function(_, files): (number, string?)
		return 1, reportOf({ files[1] })
	end)
	expectEqual(CloudSuite.run(specs(2), {}, runner.deps), 1, "exit code")
	expectContains(table.concat(runner.lines, "\n"), "tests/Spec002.spec.luau ran 0 times", "lines")
end)

test("a runner that crashes keeps its code, without a list of files that did not run", function()
	local runner = fake(60, function(): (number, string?)
		return -1, nil
	end)
	expectEqual(CloudSuite.run(specs(2), {}, runner.deps), -1, "exit code")
	expectEqual(#runner.lines, 1, "lines")
end)

test("a report cut short by a failure of the run does not hide its exit code", function()
	local runner = fake(60, function(): (number, string?)
		return 2, '{ "testResults": ['
	end)
	expectEqual(CloudSuite.run(specs(1), {}, runner.deps), 2, "exit code")
	expectContains(table.concat(runner.lines, "\n"), "exit 2", "lines")
end)

test("a failure of Roblox stops the suite: more tasks would only spend the quota", function()
	local runner = fake(60, function(): (number, string?)
		return 3, nil
	end)
	local code = CloudSuite.run(specs(CloudSuite.FILES_PER_GROUP * 3), {}, runner.deps)
	expectEqual(code, 3, "exit code")
	expectEqual(#runner.calls, 1, "tasks")
end)

test("groups that end at once still leave room in the five tasks per minute", function()
	local runner = fake(1)
	CloudSuite.run(specs(CloudSuite.FILES_PER_GROUP * 6), {}, runner.deps)
	expectEqual(#runner.calls, 6, "tasks")
	for index = 4, #runner.calls do
		-- Three starts, with 15 s to spare for an upload that delays the first task, and the check
		-- that the place boots: four of the five.
		local window = runner.calls[index].startedAt - runner.calls[index - 3].startedAt
		expectEqual(window >= 75, true, `three starts before task {index} take 75 s`)
	end
end)

-- What the runner says of a task that Roblox ended because its five minutes were over, as on 2026-12-25.
local TIME_UP = "Error: Roblox task failed (DEADLINE_EXCEEDED): Script execution timed out. The script took "
	.. "longer than the configured timeout.\n  task: universes/1/places/2"

type End = { read code: number, read output: string?, read seconds: number }

-- A suite of three groups whose calls end as `ends` says, and then all pass. Returns its code, its calls, what it
-- said.
local function suiteOf(ends: { End }): (number, { Call }, string)
	local seconds: { number } = table.create(6, 90)
	local outputs: { [number]: string } = {}
	for index, one in ends do
		seconds[index] = one.seconds
		if one.output then
			outputs[index] = one.output
		end
	end
	local runner = fake(seconds, function(index, files): (number, string?)
		local code = if ends[index] then ends[index].code else 0
		return code, if code <= 1 then reportOf(files) else nil
	end, outputs)
	local code = CloudSuite.run(specs(CloudSuite.FILES_PER_GROUP * 3), {}, runner.deps)
	return code, runner.calls, table.concat(runner.lines, "\n")
end

local DIES: End = { code = 2, output = TIME_UP, seconds = 304 }

test("a group that Roblox ends for its time runs once more, and the suite goes on", function()
	local code, calls = suiteOf({ DIES })
	expectEqual(code, 0, "exit code")
	expectEqual(#calls, 4, "tasks")
	expectEqual(calls[2].arguments, calls[1].arguments, "the same files")
	expectEqual(calls[3].arguments ~= calls[1].arguments, true, "then the next group")
end)

test("the output says which group ran twice and how long each try took", function()
	local _, _, said = suiteOf({ DIES, { code = 0, seconds = 96 } })
	expectContains(said, "group 1/3: Roblox ended it for its time after 304 s", "when it dies")
	expectContains(said, "tests, 96 s, SECOND TRY: Roblox ended the first after 304 s", "summary")
	expectContains(said, "cloud suite: 1 group ran twice", "at the end")
end)

test("a group that dies twice ends the suite with the code of the runner", function()
	local code, calls, said = suiteOf({ DIES, { code = 2, output = TIME_UP, seconds = 301 } })
	expectEqual(code, 2, "exit code")
	expectEqual(#calls, 2, "tasks")
	expectContains(said, "301 s, exit 2, SECOND TRY: Roblox ended the first after 304 s", "summary")
end)

test("a broken test in the second try fails the suite", function()
	local code, calls, said = suiteOf({ DIES, { code = 1, seconds = 96 } })
	expectEqual(code, 1, "exit code")
	expectContains(said, "96 s, exit 1, SECOND TRY", "summary")
	expectEqual(#calls, 4, "tasks: that of the second try and the other groups")
end)

test("a second group that dies does not run again: there is no time for it", function()
	local code, calls = suiteOf({ DIES, { code = 0, seconds = 96 }, DIES })
	expectEqual(code, 2, "exit code")
	expectEqual(#calls, 3, "tasks")
end)

test("a group with a broken test never runs again, whatever it printed", function()
	local code, calls = suiteOf({ { code = 1, output = TIME_UP, seconds = 299 } })
	expectEqual(code, 1, "exit code")
	expectEqual(#calls, 3, "tasks")
end)

test("a group that fails for anything else never runs again", function()
	local others = {
		"Error: Roblox task failed (INTERNAL_ERROR): try again later.",
		"Error: Network request failed",
		-- The runner does not know whether that one ran.
		"Execution timed out: Roblox never reported a terminal state for the task within 600s",
		-- What a test prints is not what the runner says.
		"    [ERROR] saw Error: Roblox task failed (DEADLINE_EXCEEDED): in a log",
	}
	for _, output in others do
		local code, calls = suiteOf({ { code = 2, output = output, seconds = 60 } })
		expectEqual(code, 2, `exit code of {output}`)
		expectEqual(#calls, 1, `tasks of {output}`)
	end
	local code, calls = suiteOf({ { code = 2, seconds = 60 } })
	expectEqual(code, 2, "exit code without any output")
	expectEqual(#calls, 1, "tasks without any output")
end)

test("the colors of the runner do not hide what it says", function()
	local colored =
		"\27[31mError:\27[39m Roblox task failed (DEADLINE_EXCEEDED): Script execution timed out."
	local code, calls = suiteOf({ { code = 2, output = `before\r\n{colored}`, seconds = 304 } })
	expectEqual(code, 0, "exit code")
	expectEqual(#calls, 4, "tasks")
end)

test("the two halves of the layouts are both run, for the HUD and for the panels", function()
	local halves: { [string]: string } = {
		["Layouts"] = 'ScreenStates.hud, "first"',
		["LayoutsMore"] = 'ScreenStates.hud, "second"',
		["LayoutsPanels"] = 'ScreenStates.panels, "first"',
		["LayoutsPanelsMore"] = 'ScreenStates.panels, "second"',
	}
	for name, half in halves do
		expectContains(fs.readFile(`tests/client/UI/{name}.spec.luau`), half, name)
	end
end)

test("a suite in which no group ran twice does not speak of it", function()
	local _, _, said = suiteOf({})
	expectEqual(string.find(said, "twice", 1, true), nil, "twice")
	expectEqual(string.find(said, "SECOND TRY", 1, true), nil, "second try")
end)

return {}
