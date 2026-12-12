--!strict
-- The game-project rule: the Rojo project that is published carries nothing the tests need.
-- test.project.json mounts tests/ and DevPackages and enables loadstring for Jest; a published
-- server with any of them ships test code or runs code built from strings.
local Checks = require("./Checks")

type Violation = Checks.Violation

local GameProject = {}

local RULE = "game-project"

local TEST_ONLY: { { pattern: string, message: string } } = {
	{
		pattern = '"LoadStringEnabled"%s*:%s*true',
		message = "LoadStringEnabled is for the test place: a published server would run loadstring",
	},
	{
		pattern = '"%$path"%s*:%s*"tests/?"',
		message = "tests/ is test-only: the published place does not contain it",
	},
	{
		pattern = '"%$path"%s*:%s*"DevPackages/?"',
		message = "DevPackages is test-only: the published place does not contain it",
	},
}
table.freeze(TEST_ONLY)

-- Returns one violation per line of the project `text` at `path` that brings a test-only thing.
function GameProject.check(path: string, text: string): { Violation }
	local found: { Violation } = {}
	for line, content in string.split(text, "\n") do
		for _, entry in TEST_ONLY do
			if string.find(content, entry.pattern) then
				local violation: Violation = {
					path = path,
					line = line,
					rule = RULE,
					message = entry.message,
					severity = "error",
				}
				table.insert(found, violation)
			end
		end
	end
	return found
end

return GameProject
