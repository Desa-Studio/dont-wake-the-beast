--!strict
-- Cases for the boot order: the suite does not run Main, so the lists its harnesses boot must be
-- those of Main, or the specs would test another game. And the project of the suite must be the one
-- of the tests but for the two Main.
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local Harness = require("../Harness")

local expectEqual = Harness.expectEqual
local test = Harness.test

-- What `pattern` captures in each line of the table that opens with `opening` in the file `path`.
local function listOf(path: string, opening: string, pattern: string): { string }
	local text = string.gsub(fs.readFile(path), "\r", "")
	local _, from = string.find(text, opening, 1, true)
	assert(from, `{path}: expected "{opening}"`)
	local names = {}
	for _, line in string.split(string.sub(text, from + 2), "\n") do
		if string.match(line, "^%s*}") then
			break
		end
		local name = string.match(line, pattern)
		assert(name, `{path}: not a module: "{line}"`)
		table.insert(names, name)
	end
	return names
end

local MAIN_LIST = "local MODULES: { Lifecycle.Module } = {"

test("the server harness boots what Main boots, in its order", function()
	local main = listOf("src/server/Main.server.luau", MAIN_LIST, "^%s*(%w+),$")
	local harness = listOf(
		"tests/server/HarnessModules.luau",
		"HarnessModules.BOOT_ORDER = table.freeze({",
		'^%s*"(%w+)",$'
	)
	table.insert(harness, "DevTools")
	expectEqual(table.concat(harness, " "), table.concat(main, " "), "modules")
end)

test("the client harness boots what Main boots but App, in its order", function()
	local main = listOf("src/client/Main.client.luau", MAIN_LIST, "^%s*(%w+),$")
	local harness = {}
	for _, part in { "controls", "views" } do
		local opening = `local function {part}(): \{ Lifecycle.Module }\n`
			.. "\tlocal Client = StarterPlayer.StarterPlayerScripts.Client\n\treturn {"
		local names =
			listOf("tests/client/HarnessModules.luau", opening, "^%s*require%([%w%.]-(%w+)%),$")
		table.move(names, 1, #names, #harness + 1, harness)
	end
	table.insert(harness, "App")
	expectEqual(table.concat(harness, " "), table.concat(main, " "), "modules")
end)

test("the project of the suite is the test project without the two Main", function()
	local function read(path: string): any
		return serde.decode("json", fs.readFile(path))
	end
	local suite, whole = read("jest.project.json"), read("test.project.json")
	expectEqual(
		table.concat(suite.globIgnorePaths or {}, " "),
		"**/Main.server.luau **/Main.client.luau",
		"ignored"
	)
	-- The only two keys that may differ.
	suite.name, suite.globIgnorePaths = nil, nil
	whole.name, whole.globIgnorePaths = nil, nil
	-- Every value with the way to it, sorted: the order of the keys does not count.
	local function flat(value: any, path: string, into: { string }): string
		if type(value) == "table" and next(value) ~= nil then
			for key, inner in value do
				flat(inner, `{path}/{key}`, into)
			end
		else
			table.insert(into, `{path}={if type(value) == "table" then "empty" else value}`)
		end
		table.sort(into)
		return table.concat(into, "\n")
	end
	expectEqual(flat(suite, "", {}), flat(whole, "", {}), "project")
end)

return {}
