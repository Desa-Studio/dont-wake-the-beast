--!strict
-- Cases for the test step of tools/check: which runner each backend gets.
local Harness = require("../Harness")
local TestRunner = require("../../lib/TestRunner")

local expectContains = Harness.expectContains
local expectEqual = Harness.expectEqual
local test = Harness.test

local DOC = table.concat({
	"| Qué | Valor |",
	"|---|---|",
	"| Universo de pruebas | `111` |",
	"| Lugar de pruebas | `222` |",
	"| Lugar de integración continua | `555` |",
}, "\n")

local function reads(doc: string): () -> string
	return function(): string
		return doc
	end
end

test("studio-cli runs with its own flag and never opens the environment document", function()
	local plan, problem = TestRunner.planFor("studio-cli", function(): string
		error("the environment document was read")
	end)
	expectEqual(problem, nil, "problem")
	assert(plan, "plan")
	expectEqual(table.concat(plan.arguments, " "), "--backend studio-cli", "arguments")
	expectEqual(plan.env.JEST_ROBLOX_PLACE_ID, nil, "place")
	expectEqual(plan.env.JEST_ROBLOX_UNIVERSE_ID, nil, "universe")
	expectEqual(plan.env.JEST_ROBLOX_STUDIO_BOOT_TIMEOUT, "150000", "boot timeout")
	expectEqual(plan.grouped, false, "one run for the whole suite")
end)

test("open-cloud targets the CI place and uses a formatter that does not stream", function()
	local plan, problem = TestRunner.planFor("open-cloud", reads(DOC))
	expectEqual(problem, nil, "problem")
	assert(plan, "plan")
	expectEqual(
		table.concat(plan.arguments, " "),
		"--backend open-cloud --formatters agent",
		"arguments"
	)
	expectEqual(plan.env.JEST_ROBLOX_UNIVERSE_ID, "111", "universe")
	expectEqual(plan.env.JEST_ROBLOX_PLACE_ID, "555", "place: the CI one, not the published one")
	expectEqual(plan.grouped, true, "in groups")
end)

test("open-cloud is refused while the document has no CI place", function()
	local doc = string.gsub(DOC, "`555`", "Por crear")
	local plan, problem = TestRunner.planFor("open-cloud", reads(doc))
	expectEqual(plan, nil, "plan")
	expectContains(problem or "", "docs/entorno.md", "problem")
	expectContains(problem or "", "ci", "problem")
end)

return {}
