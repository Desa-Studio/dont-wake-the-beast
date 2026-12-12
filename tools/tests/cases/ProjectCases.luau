--!strict
-- Cases for the game-project rule: what only the test place may carry.
local GameProject = require("../../lib/GameProject")
local Harness = require("../Harness")

local expectContains = Harness.expectContains
local expectEqual = Harness.expectEqual
local test = Harness.test

local function projectOf(lines: { string }): string
	return table.concat(lines, "\n") .. "\n"
end

local CLEAN = projectOf({
	"{",
	'\t"tree": {',
	'\t\t"ReplicatedStorage": { "Shared": { "$path": "src/shared" } },',
	'\t\t"ServerScriptService": { "Server": { "$path": "src/server" } }',
	"\t}",
	"}",
})

test("a game project with only the game's folders is accepted", function()
	expectEqual(#GameProject.check("default.project.json", CLEAN), 0, "violations")
end)

test("a game project that enables loadstring is reported at its line", function()
	local found = GameProject.check(
		"default.project.json",
		projectOf({
			"{",
			'\t"ServerScriptService": {',
			'\t\t"$properties": {',
			'\t\t\t"LoadStringEnabled": true',
			"\t\t}",
			"\t}",
			"}",
		})
	)
	expectEqual(#found, 1, "violations")
	expectEqual(found[1].path, "default.project.json", "path")
	expectEqual(found[1].line, 4, "line")
	expectEqual(found[1].rule, "game-project", "rule")
	expectEqual(found[1].severity, "error", "severity")
	expectContains(found[1].message, "LoadStringEnabled", "message")
end)

test("loadstring switched off in the game project is accepted", function()
	local found =
		GameProject.check("default.project.json", projectOf({ '\t"LoadStringEnabled": false' }))
	expectEqual(#found, 0, "violations")
end)

test("a game project that mounts tests or DevPackages is reported", function()
	local found = GameProject.check(
		"default.project.json",
		projectOf({
			'"Tests": { "$path": "tests" },',
			'"DevPackages": {',
			'\t"$path":"DevPackages"',
			"}",
			'"Shared": { "$path": "src/shared/tests-of-nothing" }',
		})
	)
	expectEqual(#found, 2, "violations")
	expectEqual(found[1].line, 1, "tests line")
	expectEqual(found[2].line, 3, "DevPackages line")
end)

return {}
