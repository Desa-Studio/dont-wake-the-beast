--!strict
-- Shared pieces of the Lune tests of tools/arch: named cases, checks, fixtures and the summary.
local process = require("@lune/process")

local Checks = require("../lib/Checks")
local Files = require("../lib/Files")

type Violation = Checks.Violation

local FIXTURES = "tools/tests/fixtures"

local Harness = {}

local failures: { string } = {}
local passed = 0

-- Runs one named case and records whether it passed.
function Harness.test(name: string, body: () -> ())
	local ok, message = pcall(body)
	if ok then
		passed += 1
		print(`  ok    {name}`)
	else
		table.insert(failures, name)
		print(`  FAIL  {name}\n        {message}`)
	end
end

-- Fails the running case when `actual` is not `expected`.
function Harness.expectEqual(actual: any, expected: any, label: string)
	if actual ~= expected then
		error(`{label}: expected {expected}, got {actual}`, 2)
	end
end

-- Fails the running case when `text` does not contain `piece`.
function Harness.expectContains(text: string, piece: string, label: string)
	if not string.find(text, piece, 1, true) then
		error(`{label}: expected "{piece}" inside "{text}"`, 2)
	end
end

-- Reads the fixture folder `case` the way tools/arch reads the repository.
function Harness.load(case: string): { Files.SourceFile }
	return Files.collect(`{FIXTURES}/{case}`, { "src", "tests" })
end

-- Builds a file that exists only in memory; `path` is relative to the repository root.
function Harness.file(path: string, lines: { string }): Files.SourceFile
	return Files.fromSource(path, table.concat(lines, "\n") .. "\n")
end

-- Describes violations as sorted `path:line` pairs.
function Harness.pathsOf(violations: { Violation }): string
	local paths = {}
	for _, violation in violations do
		table.insert(paths, `{violation.path}:{violation.line}`)
	end
	table.sort(paths)
	return table.concat(paths, " ")
end

-- Prints the totals and exits 1 when a case failed.
function Harness.finish()
	print(`\n{passed} passed, {#failures} failed`)
	if #failures > 0 then
		process.exit(1)
	end
end

return Harness
