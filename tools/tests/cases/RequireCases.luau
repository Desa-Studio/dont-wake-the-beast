--!strict
-- Requires that used to slip past the layer, peer and cycle rules: by string, not static, or
-- from src/ into test-only code.
local Checks = require("../../lib/Checks")
local Harness = require("../Harness")
local Requires = require("../../lib/Requires")

local test, expectEqual, expectContains = Harness.test, Harness.expectEqual, Harness.expectContains
local file, pathsOf = Harness.file, Harness.pathsOf

local LOG = file("src/shared/Infra/Log.luau", { "--!strict", "return {}" })

test("a relative require by string is held to the layer rule", function()
	local rules = file("src/shared/Rules/A.luau", {
		"--!strict",
		'local Sibling = require("./B")',
		'local Log = require("../Infra/Log")',
		"return { Sibling, Log }",
	})
	local sibling = file("src/shared/Rules/B.luau", { "--!strict", "return {}" })
	local found = Checks.checkLayers({ rules, sibling, LOG })
	expectEqual(pathsOf(found), "src/shared/Rules/A.luau:3", "violations")
	expectContains(found[1].message, "layer 2 may not require layer 3", "message")
end)

test("a require by string that names no file of the repository is reported", function()
	local rules = file("src/shared/Rules/A.luau", {
		"--!strict",
		'local Log = require("@game/ReplicatedStorage/Shared/Infra/Log")',
		'local Missing = require("./Missing")',
		'local fs = require("@lune/fs")',
		"return { Log, Missing, fs }",
	})
	local found = Checks.checkLayers({ rules, LOG })
	expectEqual(pathsOf(found), "src/shared/Rules/A.luau:2 src/shared/Rules/A.luau:3", "violations")
	expectContains(found[1].message, "cannot resolve require(@game/", "message")
end)

test("in an init file `./` is the sibling of its folder and `@self` is the folder", function()
	local trip = file("src/server/Services/Trip/init.luau", {
		"--!strict",
		'local Steps = require("@self/Steps")',
		'local World = require("./World")',
		"return { Steps, World }",
	})
	local steps = file("src/server/Services/Trip/Steps.luau", { "--!strict", "return {}" })
	local world = file("src/server/Services/World.luau", { "--!strict", "return {}" })
	local found = Checks.checkLayers({ trip, steps, world })
	expectEqual(pathsOf(found), "src/server/Services/Trip/init.luau:3", "violations")
	expectContains(found[1].message, "peer module", "message")
end)

test("a require cycle written with strings is reported", function()
	local alpha =
		file("src/shared/Infra/A.luau", { "--!strict", 'local B = require("./B")', "return B" })
	local beta =
		file("src/shared/Infra/B.luau", { "--!strict", 'local A = require("./A")', "return A" })
	local found = Checks.checkCycles({ alpha, beta })
	expectEqual(#found, 1, "cycles")
	expectContains(found[1].message, "src/shared/Infra/A.luau -> src/shared/Infra/B.luau", "chain")
end)

test("sitesOf tells string, static and dynamic requires apart", function()
	local source = table.concat({
		'local Lexer = require "./Lexer"',
		"local Sibling = require(script.Parent.Sibling)",
		"local Cast = require((script.Parent :: any).Sibling)",
		'local Found = require(script:FindFirstAncestor("Shared").Infra.Log)',
		"local load = require",
	}, "\n")
	local seen = {}
	for _, site in Requires.sitesOf(source) do
		table.insert(seen, `{site.line} {site.kind} {site.target}`)
	end
	expectEqual(seen[1], "1 string ./Lexer", "string call")
	expectEqual(seen[2], "2 path script.Parent.Sibling", "static path")
	expectEqual(seen[3], "3 dynamic (script.Parent::any).Sibling", "cast")
	expectEqual(seen[4], '4 dynamic script:FindFirstAncestor("Shared").Infra.Log', "method call")
	expectEqual(seen[5], "5 dynamic <as a value>", "require passed around")
	expectEqual(#seen, 5, "sites")
end)

test("a require that is not a static path is reported as unresolved and is no cycle", function()
	local rules = file("src/shared/Rules/A.luau", {
		"--!strict",
		"local Log = require((script.Parent.Parent :: any).Infra.Log)",
		'local Net = require(script:FindFirstAncestor("Shared").Infra.Net)',
		"return { Log, Net }",
	})
	local found = Checks.checkLayers({ rules, LOG })
	expectEqual(pathsOf(found), "src/shared/Rules/A.luau:2 src/shared/Rules/A.luau:3", "violations")
	expectContains(found[1].message, "cannot resolve require(", "message")
	expectEqual(#Checks.checkCycles({ rules, LOG }), 0, "cycles")
end)

test("a script pasted in Studio may take a library of Studio as a value", function()
	local source = { "--!strict", 'local LibMP = (require :: any)("@rbx/LibMP")', "return LibMP" }
	local pasted, spec =
		file("tests/perf/measure.luau", source), file("tests/shared/A.luau", source)
	expectEqual(
		pathsOf(Checks.checkLayers({ pasted, spec })),
		"tests/shared/A.luau:2",
		"violations"
	)
end)

test("a local that is not a whole static path does not stand for one", function()
	local rules = file("src/shared/Rules/A.luau", {
		"--!strict",
		'local Rules = script:FindFirstAncestor("Rules")',
		"local Self = require(Rules.Parent.A)",
		"return Self",
	})
	expectEqual(#Checks.checkCycles({ rules }), 0, "cycles")
	expectEqual(pathsOf(Checks.checkLayers({ rules })), "src/shared/Rules/A.luau:3", "violations")
end)

test("src may not require tests/ or DevPackages, and tests/ may", function()
	local service = file("src/server/Services/A.luau", {
		"--!strict",
		'local ReplicatedStorage = game:GetService("ReplicatedStorage")',
		"local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)",
		"local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)",
		"local Trove = require(ReplicatedStorage.Packages.Trove)",
		"return { FakeClock, JestGlobals, Trove }",
	})
	local main = file("src/server/Main.server.luau", {
		"--!strict",
		'local ReplicatedStorage = game:GetService("ReplicatedStorage")',
		"require(ReplicatedStorage.Tests.fakes.FakeClock)",
	})
	local fake = file("tests/fakes/FakeClock.luau", { "--!strict", "return {}" })
	local spec = file("tests/fakes/FakeClock.spec.luau", {
		"--!strict",
		'local ReplicatedStorage = game:GetService("ReplicatedStorage")',
		"local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)",
		"local FakeClock = require(script.Parent.FakeClock)",
		"return { JestGlobals, FakeClock }",
	})
	local found = Checks.checkLayers({ service, main, fake, spec })
	local expected =
		"src/server/Main.server.luau:3 src/server/Services/A.luau:3 src/server/Services/A.luau:4"
	expectEqual(pathsOf(found), expected, "violations")
	expectContains(found[1].message, "published place", "message")
end)

return {}
