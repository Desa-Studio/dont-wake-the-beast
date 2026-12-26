--!strict
-- Cases for the Roblox type definitions of the gate: they are in the repository, for the analyzer rokit.toml pins.
local fs = require("@lune/fs")

local Harness = require("../Harness")
local RobloxTypes = require("../../lib/RobloxTypes")

local test, expectEqual, expectContains = Harness.test, Harness.expectEqual, Harness.expectContains

local function manifestOf(version: string): string
	return `[tools]\nrojo = "rojo-rbx/rojo@7.7.1"\nluau-lsp = "JohnnyMorganz/luau-lsp@{version}"\n`
end

local function onDisk(path: string): (string) -> boolean
	return function(asked: string): boolean
		return asked == path
	end
end

print("tools/lib/RobloxTypes")

test("the definitions are the ones of the pinned analyzer", function()
	local path, problem =
		RobloxTypes.find(manifestOf("1.70.1"), onDisk("types/globalTypes-1.70.1.d.luau"))
	expectEqual(path, "types/globalTypes-1.70.1.d.luau", "path")
	expectEqual(problem, nil, "problem")
end)

test("an analyzer that goes up without its definitions fails and says how to bring them", function()
	local path, problem =
		RobloxTypes.find(manifestOf("1.71.0"), onDisk("types/globalTypes-1.70.1.d.luau"))
	expectEqual(path, nil, "path")
	local said = problem or ""
	expectContains(said, "luau-lsp 1.71.0", "the version")
	expectContains(said, "types/globalTypes-1.71.0.d.luau", "the file that is missing")
	expectContains(said, "/luau-lsp/1.71.0/scripts/globalTypes.d.luau", "where it comes from")
end)

test("a manifest without the analyzer fails and says so", function()
	local path, problem = RobloxTypes.find("[tools]\n", function(): boolean
		return true
	end)
	expectEqual(path, nil, "path")
	expectContains(problem or "", "rokit.toml does not pin luau-lsp", "problem")
end)

test("the repository has the definitions of its analyzer", function()
	local _, problem = RobloxTypes.find(fs.readFile("rokit.toml"), fs.isFile)
	expectEqual(problem, nil, "problem")
end)

return {}
