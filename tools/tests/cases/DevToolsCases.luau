--!strict
-- Cases for the dev-tools rule: the development shortcuts stay in the test universe.
local DevToolsGuard = require("../../lib/DevToolsGuard")
local Harness = require("../Harness")

local expectContains = Harness.expectContains
local expectEqual = Harness.expectEqual
local test = Harness.test

local PATH = "src/shared/Config/DevTools.luau"

local function configOf(universeId: string): string
	return table.concat({
		"--!strict",
		"local DevTools = table.freeze({",
		`\tTestUniverseId = {universeId},`,
		'\tTrialSpecies = "meadow_common",',
		"})",
		"return DevTools",
	}, "\n")
end

local function docOf(production: string): string
	return table.concat({
		"| Qué | Valor |",
		"|---|---|",
		"| Universo de pruebas | `111` |",
		"| Lugar de pruebas | `222` |",
		`| Universo de producción | {production} |`,
		`| Lugar de producción | {production} |`,
	}, "\n")
end

test("shortcuts kept to the test universe of the environment document are accepted", function()
	expectEqual(#DevToolsGuard.check(PATH, configOf("111"), docOf("Por crear")), 0, "no production")
	expectEqual(#DevToolsGuard.check(PATH, configOf("111"), docOf("`999`")), 0, "other production")
end)

test("shortcuts for a universe that is not the test one are reported at their line", function()
	local found = DevToolsGuard.check(PATH, configOf("333"), docOf("Por crear"))
	expectEqual(#found, 1, "violations")
	expectEqual(found[1].path, PATH, "path")
	expectEqual(found[1].line, 3, "line")
	expectEqual(found[1].rule, "dev-tools", "rule")
	expectEqual(found[1].severity, "error", "severity")
	expectContains(found[1].message, "111", "names the test universe")
end)

test("a production universe that is the test universe is reported", function()
	local found = DevToolsGuard.check(PATH, configOf("111"), docOf("`111`"))
	expectEqual(#found, 1, "violations")
	expectContains(found[1].message, "production", "message")
end)

test("a config that no longer names its universe is reported", function()
	local found = DevToolsGuard.check(PATH, "--!strict\nreturn {}\n", docOf("Por crear"))
	expectEqual(#found, 1, "violations")
	expectEqual(found[1].line, 1, "line")
	expectContains(found[1].message, "TestUniverseId", "message")
end)

return {}
