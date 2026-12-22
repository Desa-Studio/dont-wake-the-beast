--!strict
-- What each step of tools/check reads.

local GateSources = {}

-- Type analysis: what the sourcemap resolves and can run.
GateSources.analyzed = table.freeze({ "src", "tests", "tools" })

-- Format and lint also read the templates and the test runner config. The templates name modules
-- that do not exist, so the analyzer stays out of them.
GateSources.linted =
	table.freeze({ "src", "tests", "tools", "docs/plantillas", "jest.config.luau" })

return GateSources
