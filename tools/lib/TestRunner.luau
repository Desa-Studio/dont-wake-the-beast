--!strict
-- Which arguments and environment the test runner gets for each backend of tools/check.
local Publish = require("./Publish")

-- `grouped`: the suite goes in groups of spec files, each in a run of its own (CloudSuite).
export type Plan = { arguments: { string }, env: { [string]: string }, grouped: boolean }

local TestRunner = {}

local OPEN_CLOUD = "open-cloud"
-- A cold Studio start can take longer than the runner's default window of 45 s.
local STUDIO_BOOT_TIMEOUT_MS = "150000"

-- Returns the runner plan for `backend`, or nil and why it cannot run. Open Cloud runs upload the
-- test build to the CI place of the environment document, which `readDoc` returns, and need a
-- formatter that does not stream, so the key only has to save places and run Luau sessions.
function TestRunner.planFor(backend: string, readDoc: () -> string): (Plan?, string?)
	local env = { JEST_ROBLOX_STUDIO_BOOT_TIMEOUT = STUDIO_BOOT_TIMEOUT_MS }
	if backend ~= OPEN_CLOUD then
		return { arguments = { "--backend", backend }, env = env, grouped = false }, nil
	end
	local target, problem = Publish.targetOf(readDoc(), "ci")
	if target == nil then
		return nil, problem
	end
	env.JEST_ROBLOX_UNIVERSE_ID = target.universeId
	env.JEST_ROBLOX_PLACE_ID = target.placeId
	local arguments = { "--backend", backend, "--formatters", "agent" }
	return { arguments = arguments, env = env, grouped = true }, nil
end

return TestRunner
