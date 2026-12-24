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

-- A runner that takes `seconds` per group. `answer` gives the exit code and the report of the
-- group `index`; without it every group passes and reports the files it was given.
local function fake(
	seconds: number,
	answer: ((index: number, files: { string }) -> (number, string?))?
): Fake
	local now = 0
	local calls: { Call } = {}
	local lines: { string } = {}
	local deps: CloudSuite.Deps = {
		run = function(arguments: { string }): (number, string?)
			table.insert(calls, { arguments = table.concat(arguments, " "), startedAt = now })
			now += seconds
			local files = specsOf(arguments)
			if answer then
				return answer(#calls, files)
			end
			return 0, reportOf(files)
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

return {}
