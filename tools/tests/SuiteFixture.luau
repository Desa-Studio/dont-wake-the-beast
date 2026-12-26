--!strict
-- SuiteFixture: a runner that answers what the cases of the cloud suite say, on a clock that only moves with it.
local serde = require("@lune/serde")

local CloudSuite = require("../lib/CloudSuite")

local SuiteFixture = {}

export type Call = { arguments: string, startedAt: number }
export type Fake = { calls: { Call }, lines: { string }, deps: CloudSuite.Deps }

function SuiteFixture.specs(count: number): { string }
	local files = {}
	for index = 1, count do
		files[index] = string.format("tests/Spec%03d.spec.luau", index)
	end
	return files
end

-- What the runner writes for a group: one entry per spec file that ran.
function SuiteFixture.reportOf(files: { string }): string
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

export type Answer = (index: number, files: { string }) -> (number, string?)

-- A runner that takes `seconds` per call, or those of the list for each one, and prints the one of `outputs` for
-- it. `answer` gives the exit code and the report of the call `index`; without it every group passes and reports
-- the files it was given.
function SuiteFixture.fake(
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
			return 0, SuiteFixture.reportOf(files), output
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

export type End = {
	read code: number,
	read output: string?,
	read seconds: number,
	-- What it wrote; without one, that of a group that finished.
	read report: string?,
}

-- A suite of three groups whose calls end as `ends` says, and then all pass. Returns its code, its calls, what it
-- said.
function SuiteFixture.suiteOf(ends: { End }): (number, { Call }, string)
	local seconds: { number } = table.create(6, 90)
	local outputs: { [number]: string } = {}
	for index, one in ends do
		seconds[index] = one.seconds
		if one.output then
			outputs[index] = one.output
		end
	end
	local runner = SuiteFixture.fake(seconds, function(index, files): (number, string?)
		local code = if ends[index] then ends[index].code else 0
		local report = if ends[index] then ends[index].report else nil
		return code, report or (if code <= 1 then SuiteFixture.reportOf(files) else nil)
	end, outputs)
	local code = CloudSuite.run(SuiteFixture.specs(CloudSuite.FILES_PER_GROUP * 3), {}, runner.deps)
	return code, runner.calls, table.concat(runner.lines, "\n")
end

return SuiteFixture
