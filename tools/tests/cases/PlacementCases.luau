--!strict
-- Files the other rules cannot judge: modules of src/ outside the layer folders and .lua files.
local Checks = require("../../lib/Checks")
local Harness = require("../Harness")

local test, expectEqual, expectContains = Harness.test, Harness.expectEqual, Harness.expectContains
local load, pathsOf = Harness.load, Harness.pathsOf

local MISPLACED = "src/shared/Legacy.lua:1 src/shared/Util.luau:1 tests/shared/Old.spec.lua:1"

test("a module of src/ outside the layer folders and a .lua file are reported", function()
	local failing = Checks.checkPlacement(load("placement/fail"))
	expectEqual(pathsOf(failing), MISPLACED, "violations")
	expectEqual(failing[1].rule, "placement", "rule")
	expectContains(failing[1].message, ".luau", "message of a .lua file")
	expectContains(failing[2].message, "layer folder", "message of a stray module")
	expectEqual(#Checks.checkPlacement(load("placement/pass")), 0, "pass fixture")
end)

test("the placement rule runs with the others", function()
	local placed = {}
	for _, violation in Checks.all(load("placement/fail")) do
		if violation.rule == "placement" then
			table.insert(placed, violation)
		end
	end
	expectEqual(pathsOf(placed), MISPLACED, "violations")
end)

test("a spec file outside tests/, where the runner never looks, is reported", function()
	local lost = Harness.file("src/shared/Rules/Lost.spec.luau", { "--!strict", "return {}" })
	local found = Checks.checkPlacement({ lost })
	expectEqual(pathsOf(found), "src/shared/Rules/Lost.spec.luau:1", "violations")
	expectContains(found[1].message, "tests/", "message")
	local kept = Harness.file("tests/shared/Rules/Kept.spec.luau", { "--!strict", "return {}" })
	expectEqual(#Checks.checkPlacement({ kept }), 0, "a spec in tests/")
end)

return {}
