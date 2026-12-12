--!strict
-- Tests for tools/arch: each rule against a fixture that passes and one that fails.
-- Run with `lune run tools/tests/arch.test`.
local process = require("@lune/process")

local Checks = require("../lib/Checks")
local Files = require("../lib/Files")
local Lexer = require("../lib/Lexer")
local Requires = require("../lib/Requires")

type Violation = Checks.Violation

local FIXTURES = "tools/tests/fixtures"

local failures: { string } = {}
local passed = 0

local function test(name: string, body: () -> ())
	local ok, message = pcall(body)
	if ok then
		passed += 1
		print(`  ok    {name}`)
	else
		table.insert(failures, name)
		print(`  FAIL  {name}\n        {message}`)
	end
end

local function expectEqual(actual: any, expected: any, label: string)
	if actual ~= expected then
		error(`{label}: expected {expected}, got {actual}`, 2)
	end
end

local function load(case: string): { Files.SourceFile }
	return Files.collect(`{FIXTURES}/{case}`, { "src", "tests" })
end

local function pathsOf(violations: { Violation }): string
	local paths = {}
	for _, violation in violations do
		table.insert(paths, `{violation.path}:{violation.line}`)
	end
	table.sort(paths)
	return table.concat(paths, " ")
end

local function linesOf(count: number, first: string): string
	local lines = { first }
	for index = 2, count do
		lines[index] = `local _line{index} = {index}`
	end
	return table.concat(lines, "\n") .. "\n"
end

local function functionOf(length: number): string
	local lines = { "--!strict", "local function long()" }
	for index = 1, length - 2 do
		table.insert(lines, `\tprint({index})`)
	end
	table.insert(lines, "end")
	table.insert(lines, "return long")
	return table.concat(lines, "\n") .. "\n"
end

print("tools/arch")

test("two server entry points are reported", function()
	local failing = Checks.checkEntryPoints(load("entry-points/fail"))
	expectEqual(pathsOf(failing), "src/server/Services/Extra.server.luau:1", "violations")
	expectEqual(failing[1].rule, "entry-points", "rule")
	expectEqual(#Checks.checkEntryPoints(load("entry-points/pass")), 0, "pass fixture")
end)

test("a Rules module requiring Infra is reported, and Infra requiring Rules is not", function()
	local failing = Checks.checkLayers(load("layers/fail"))
	expectEqual(pathsOf(failing), "src/shared/Rules/SleepRules.luau:2", "violations")
	expectEqual(failing[1].rule, "layers", "rule")
	expectEqual(#Checks.checkLayers(load("layers/pass")), 0, "pass fixture")
end)

test("a require cycle between two services is reported", function()
	local failing = Checks.checkCycles(load("cycles/fail"))
	expectEqual(#failing, 1, "one violation per cycle")
	expectEqual(failing[1].path, "src/server/Services/Alpha.luau", "path")
	expectEqual(failing[1].rule, "cycles", "rule")
	expectEqual(#Checks.checkCycles(load("cycles/pass")), 0, "pass fixture")
end)

test("a 401-line file is an error and a 301-line file is a warning", function()
	local files = {
		Files.fromSource("src/shared/Infra/Huge.luau", linesOf(401, "--!strict")),
		Files.fromSource("src/shared/Infra/Big.luau", linesOf(301, "--!strict")),
		Files.fromSource("src/shared/Infra/Fine.luau", linesOf(300, "--!strict")),
	}
	local found = Checks.checkSize(files)
	expectEqual(#found, 2, "violations")
	expectEqual(found[1].path, "src/shared/Infra/Huge.luau", "error path")
	expectEqual(found[1].severity, "error", "401 lines")
	expectEqual(found[2].path, "src/shared/Infra/Big.luau", "warning path")
	expectEqual(found[2].severity, "warning", "301 lines")
end)

test("a 51-line function is reported", function()
	local files = {
		Files.fromSource("src/shared/Infra/Long.luau", functionOf(51)),
		Files.fromSource("src/shared/Infra/Short.luau", functionOf(50)),
	}
	local found = Checks.checkSize(files)
	expectEqual(pathsOf(found), "src/shared/Infra/Long.luau:2", "violations")
	expectEqual(found[1].severity, "error", "severity")
end)

test("function length ignores if-expressions, strings and comments", function()
	local source = table.concat({
		"--!strict",
		"local function pick(flag: boolean): string",
		'\tlocal word = if flag then "end" else "function"',
		"\t-- end of the story",
		"\tlocal text = `{if flag then 1 else 2} end`",
		"\tif flag then",
		"\t\treturn word",
		"\telseif text then",
		"\t\treturn text",
		"\tend",
		"\treturn word",
		"end",
		"return pick",
	}, "\n")
	local spans = Lexer.functionSpans(source)
	expectEqual(#spans, 1, "functions found")
	expectEqual(spans[1].first, 2, "first line")
	expectEqual(spans[1].last, 12, "last line")
end)

test("a file without --!strict on its first line is reported", function()
	local failing = Checks.checkStrict(load("strict/fail"))
	expectEqual(pathsOf(failing), "src/shared/Infra/Loose.luau:1", "violations")
	expectEqual(failing[1].rule, "strict", "rule")
	expectEqual(#Checks.checkStrict(load("strict/pass")), 0, "pass fixture")
end)

test("os.clock inside Rules is reported, and inside Services is not", function()
	local failing = Checks.checkPureFolders(load("pure/fail"))
	local timed = {}
	for _, violation in failing do
		if violation.path == "src/shared/Rules/Timed.luau" then
			table.insert(timed, violation)
		end
	end
	expectEqual(pathsOf(timed), "src/shared/Rules/Timed.luau:5", "violations")
	expectEqual(timed[1].rule, "pure-folders", "rule")
	expectEqual(#Checks.checkPureFolders(load("pure/pass")), 0, "pass fixture")
end)

test("Random.new() without a seed inside Rules is reported, and Random.new(seed) is not", function()
	local failing = Checks.checkPureFolders(load("pure/fail"))
	local lucky = {}
	for _, violation in failing do
		if violation.path == "src/shared/Rules/Lucky.luau" then
			table.insert(lucky, violation)
		end
	end
	expectEqual(pathsOf(lucky), "src/shared/Rules/Lucky.luau:5", "violations")
	expectEqual(#Checks.checkPureFolders(load("pure/pass")), 0, "pass fixture")
end)

test("a Rules module without its spec file is reported", function()
	local failing = Checks.checkRuleTests(load("rule-tests/fail"))
	expectEqual(pathsOf(failing), "src/shared/Rules/Lonely.luau:1", "violations")
	expectEqual(failing[1].rule, "rule-tests", "rule")
	expectEqual(#Checks.checkRuleTests(load("rule-tests/pass")), 0, "pass fixture")
end)

test("layerOf maps the guide's folders to layers 0 to 5", function()
	expectEqual(Requires.layerOf("src/shared/Types/Beast.luau"), 0, "Types")
	expectEqual(Requires.layerOf("src/shared/Config/Game.luau"), 1, "Config")
	expectEqual(Requires.layerOf("src/shared/Rules/SleepRules.luau"), 2, "Rules")
	expectEqual(Requires.layerOf("src/shared/Infra/Net/init.luau"), 3, "Infra")
	expectEqual(Requires.layerOf("src/server/Services/Trip.luau"), 4, "Services")
	expectEqual(Requires.layerOf("src/client/Controllers/Input.luau"), 4, "Controllers")
	expectEqual(Requires.layerOf("src/client/UI/App.luau"), 4, "UI")
	expectEqual(Requires.layerOf("src/server/CrossCutting/Tutorial.luau"), 5, "CrossCutting")
	expectEqual(Requires.layerOf("src/server/Main.server.luau"), nil, "Main")
	expectEqual(Requires.layerOf("tests/smoke.spec.luau"), nil, "tests")
end)

test("requiresOf expands local aliases and WaitForChild", function()
	local source = table.concat({
		'local ReplicatedStorage = game:GetService("ReplicatedStorage")',
		"local Shared = ReplicatedStorage.Shared",
		"local Rules = Shared.Rules",
		"local SleepRules = require(Rules.SleepRules)",
		'local Log = require(ReplicatedStorage:WaitForChild("Shared").Infra.Log)',
		"local Sibling = require(script.Parent.Sibling)",
		'-- require(Shared.Rules.Commented) and "require(Shared.Rules.Quoted)"',
	}, "\n")
	local targets = Requires.requiresOf(source)
	expectEqual(
		table.concat(targets, " "),
		"ReplicatedStorage.Shared.Rules.SleepRules ReplicatedStorage.Shared.Infra.Log script.Parent.Sibling",
		"targets"
	)
end)

test("a service requiring another service is reported", function()
	local found = Checks.checkLayers(load("cycles/fail"))
	expectEqual(#found, 2, "violations")
	expectEqual(found[1].rule, "layers", "rule")
end)

print(`\n{passed} passed, {#failures} failed`)
if #failures > 0 then
	process.exit(1)
end
