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

local WIRED = "devTools = if DevToolsRules.isEnabled(game.GameId, RunService:IsStudio())\n"
	.. "\t\tthen { stage = workspace }\n\t\telse nil,"

local SIMULATED = "if DevToolsRules.isEnabled(game.GameId, RunService:IsStudio())\n"
	.. "\tthen MarketplaceSim.new(live, delay)\n\telse nil"

local function mainOf(wiring: string, trial: string?): string
	return `--!strict\nlocal trial = {trial or SIMULATED}\nlocal deps = \{\n\t{wiring}\n}\n`
end

test("a Main that hands the shortcuts only by the rule is accepted", function()
	expectEqual(#DevToolsGuard.checkWiring("Main", mainOf(WIRED)), 0, "violations")
end)

test("a Main that hands the shortcuts any other way is reported", function()
	for _, wiring in
		{
			"devTools = { stage = workspace },",
			"devTools = if true then { stage = workspace } else nil,",
			(string.gsub(WIRED, "else nil", "else { stage = workspace }")),
			(string.gsub(WIRED, "IsStudio%(%)", "IsServer()")),
			"-- no shortcuts here",
		}
	do
		local found = DevToolsGuard.checkWiring("Main", mainOf(wiring))
		expectEqual(#found, 1, wiring)
		expectEqual(found[1].rule, "dev-tools", "rule")
	end
end)

test("a Main that builds the trial marketplace any other way is reported", function()
	for _, trial in
		{
			"MarketplaceSim.new(live, delay)",
			"if true then MarketplaceSim.new(live, delay) else nil",
			"if isTrialServer then MarketplaceSim.new(live, delay) else nil",
			(string.gsub(SIMULATED, "if Dev", "if not Dev")),
			(string.gsub(SIMULATED, "IsStudio%(%)", "IsServer()")),
			(string.gsub(SIMULATED, "%(%)%)", "()) or true")),
			(string.gsub(SIMULATED, "else nil", "else MarketplaceSim.new(live, delay)")),
			"nil -- no trial purchases here",
		}
	do
		local found = DevToolsGuard.checkWiring("Main", mainOf(WIRED, trial))
		expectEqual(#found, 1, trial)
		expectEqual(found[1].rule, "dev-tools", "rule")
		expectContains(found[1].message, "MarketplaceSim.new", "message")
	end
end)

return {}
