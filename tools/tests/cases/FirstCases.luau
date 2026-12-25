--!strict
-- Cases for src/first, which the client gets before anything else: its script is an entry point, its modules
-- require only one another, and the script waits for each of them.
local fs = require("@lune/fs")

local Checks = require("../../lib/Checks")
local Harness = require("../Harness")

local test, expectEqual, expectContains = Harness.test, Harness.expectEqual, Harness.expectContains
local file, pathsOf = Harness.file, Harness.pathsOf

local LOOK = file("src/first/CoverLook.luau", { "--!strict", "return {}" })
local KINDS = file("src/shared/Types/Kinds.luau", { "--!strict", "return {}" })

test("the script of src/first is an entry point, and the only one there", function()
	local main = file("src/first/Main.client.luau", { "--!strict" })
	local other = file("src/first/Other.client.luau", { "--!strict" })
	local found = Checks.checkEntryPoints({ main, other })
	expectEqual(pathsOf(found), "src/first/Other.client.luau:1", "violations")
	expectEqual(#Checks.checkPlacement({ main, LOOK }), 0, "placement")
end)

test("src/first requires nothing that comes later, not even a type", function()
	local cover = file("src/first/FirstCover.luau", {
		"--!strict",
		"local Look = require(script.Parent.CoverLook)",
		"local Kinds = require(ReplicatedStorage.Shared.Types.Kinds)",
		"local Trove = require(ReplicatedStorage.Packages.Trove)",
		"return { Look, Kinds, Trove }",
	})
	local found = Checks.checkLayers({ cover, LOOK, KINDS })
	expectEqual(
		pathsOf(found),
		"src/first/FirstCover.luau:3 src/first/FirstCover.luau:4",
		"violations"
	)
	expectContains(found[1].message, "src/first", "message")
end)

test("the interface may require src/first, which is there before it", function()
	local theme = file("src/client/UI/Theme.luau", {
		"--!strict",
		"local Look = require(ReplicatedFirst.First.CoverLook)",
		"return Look",
	})
	expectEqual(#Checks.checkLayers({ theme, LOOK }), 0, "violations")
end)

test("the script of src/first waits for every module beside it", function()
	local text = fs.readFile("src/first/Main.client.luau")
	local list = string.match(text, "local PIECES = (%b{})")
	assert(list, 'src/first/Main.client.luau: expected "local PIECES = {"')
	local waited, there = {}, {}
	for name in string.gmatch(list, '"(%w+)"') do
		table.insert(waited, name)
	end
	for _, entry in fs.readDir("src/first") do
		local name = string.match(entry, "^(%w+)%.luau$")
		if name then
			table.insert(there, name)
		end
	end
	table.sort(waited)
	table.sort(there)
	expectEqual(table.concat(waited, " "), table.concat(there, " "), "modules")
end)

return {}
