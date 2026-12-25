--!strict
-- Cases for what only shows after publishing: the guard of tools/publish and the reach of the gate.
local Checks = require("../../lib/Checks")
local Files = require("../../lib/Files")
local GateSources = require("../../lib/GateSources")
local Harness = require("../Harness")
local ReleaseGuard = require("../../lib/ReleaseGuard")

local expectContains = Harness.expectContains
local expectEqual = Harness.expectEqual
local test = Harness.test

local CLEAN = '{ "tree": { "Shared": { "$path": "src/shared" } } }\n'
local LOADSTRING = '{\n\t"$properties": { "LoadStringEnabled": true }\n}\n'

local function shopOf(rows: { string }): string
	local lines = { "--!strict", "-- A new row starts with LiveId = 0 until its product exists." }
	table.insert(lines, "export type Product = { read LiveId: number, read DisplayName: string }")
	for _, row in rows do
		table.insert(lines, row)
	end
	return table.concat(lines, "\n") .. "\n"
end

local SOLD = shopOf({ 'local X2 = { LiveId = 101, DisplayName = "x2 Speed" }' })
local UNSOLD = shopOf({
	'local X2 = { LiveId = 101, DisplayName = "x2 Speed" }',
	'local X4 = { LiveId = 0, DisplayName = "x4 Speed" }',
})

test("a project that enables loadstring is refused in both environments", function()
	for _, environment in { "staging", "production" } do
		local problems = ReleaseGuard.problems(environment :: any, LOADSTRING, SOLD)
		expectEqual(#problems, 1, `{environment} problems`)
		expectContains(problems[1], "LoadStringEnabled", environment)
		expectContains(problems[1], "line 2", environment)
	end
end)

test("a product id of 0 is refused in production and accepted in staging", function()
	local problems = ReleaseGuard.problems("production", CLEAN, UNSOLD)
	expectEqual(#problems, 1, "production problems")
	expectContains(problems[1], "LiveId = 0", "message")
	expectContains(problems[1], "line 5", "line")
	expectEqual(#ReleaseGuard.problems("staging", CLEAN, UNSOLD), 0, "staging problems")
end)

test("an id of the test game in the place of the real one is refused in production", function()
	local shop =
		shopOf({ "local X2 = { TestId = 7, LiveId = 7 }", "local X4 = { TestId = 0, LiveId = 8 }" })
	local problems = ReleaseGuard.problems("production", CLEAN, shop)
	expectEqual(#problems, 1, "problems")
	expectContains(problems[1], "test game", "message")
	expectContains(problems[1], "line 4", "line")
end)

test("a row without its id of the real game is refused in production", function()
	local shop = shopOf({ "local X2 = { TestId = 7, LiveId = 9 }", "local X4 = { TestId = 8 }" })
	local problems = ReleaseGuard.problems("production", CLEAN, shop)
	expectEqual(#problems, 1, "problems")
	expectContains(problems[1], "LiveId", "message")
end)

test("a shop with every id filled is accepted in production", function()
	expectEqual(#ReleaseGuard.problems("production", CLEAN, SOLD), 0, "problems")
end)

test("an id the guard cannot read is refused in production", function()
	local shop = shopOf({ "local X2 = { LiveId = UNSET }", "local X4 = { LiveId = 7 }" })
	local problems = ReleaseGuard.problems("production", CLEAN, shop)
	expectEqual(#problems, 1, "problems")
	expectContains(problems[1], "line 4", "line")
end)

test("comparing an id is not reading one", function()
	local shop = shopOf({ "local X2 = { LiveId = 7 }", "local sells = X2.LiveId == 0" })
	expectEqual(#ReleaseGuard.problems("production", CLEAN, shop), 0, "problems")
end)

test("a shop that names no id, or no shop at all, is refused in production", function()
	for _, shop in { "", shopOf({ 'local X2 = product(0, "x2 Speed")' }) } do
		local problems = ReleaseGuard.problems("production", CLEAN, shop)
		expectEqual(#problems, 1, "problems")
		expectContains(problems[1], "Config/Shop", "message")
	end
	expectEqual(#ReleaseGuard.problems("staging", CLEAN, ""), 0, "staging")
end)

test("a 51-line function is reported in tests/ and in State/ too", function()
	local body = { "--!strict", "local function long()" }
	for index = 1, 49 do
		table.insert(body, `\tprint({index})`)
	end
	table.insert(body, "end")
	local source = table.concat(body, "\n") .. "\n"
	local found = Checks.checkSize({
		Files.fromSource("tests/client/State/Store.spec.luau", source),
		Files.fromSource("src/client/State/Store.luau", source),
	})
	expectEqual(#found, 2, "violations")
end)

test("format and lint reach the templates and the test runner config", function()
	for _, path in { "src", "tests", "tools", "docs/plantillas", "jest.config.luau" } do
		expectEqual(table.find(GateSources.linted, path) ~= nil, true, path)
	end
	-- The templates name modules that do not exist: the analyzer stays out of them.
	expectEqual(table.find(GateSources.analyzed, "docs/plantillas"), nil, "analyzed")
end)

return {}
