--!strict
-- Cases for lib/RehearsalGuard: nobody publishes over the trial of the saved profiles without being told.
local Harness = require("../Harness")
local RehearsalGuard = require("../../lib/RehearsalGuard")

local expectContains = Harness.expectContains
local expectEqual = Harness.expectEqual
local test = Harness.test

local RULES = "local x = 1\nlocal CURRENT_VERSION = 11\n"

test("the test game waits for the reading of this version of the profile", function()
	expectContains(RehearsalGuard.problem("staging", nil, RULES) or "", "version 12", "never read")
	expectContains(
		RehearsalGuard.problem("staging", "10 passed 2026-12-01", RULES) or "",
		"rehearse",
		"of another"
	)
	expectEqual(RehearsalGuard.problem("staging", "11 read 2026-12-25", RULES), nil, "read")
	expectEqual(RehearsalGuard.problem("staging", "11 passed 2026-12-25", RULES), nil, "passed")
end)

test("the real game waits for the trial to pass", function()
	expectContains(
		RehearsalGuard.problem("production", "11 read 2026-12-25", RULES) or "",
		"has not passed",
		"read"
	)
	expectEqual(RehearsalGuard.problem("production", "11 passed 2026-12-25", RULES), nil, "passed")
end)

test("a version of the profile that cannot be read is a problem, not a pass", function()
	expectContains(
		RehearsalGuard.problem("staging", "11 read 2026-12-25", "nothing") or "",
		"CURRENT_VERSION",
		"problem"
	)
end)

test("a missing trial stops a publication, and only a dry run or the word for it go on", function()
	expectEqual(RehearsalGuard.stops("not read", { "staging" }), true, "staging")
	expectEqual(RehearsalGuard.stops("not read", { "staging", "--dry-run" }), false, "dry run")
	expectEqual(RehearsalGuard.stops("not read", { "staging", RehearsalGuard.SKIP }), false, "said")
	expectEqual(RehearsalGuard.stops(nil, { "staging" }), false, "no problem")
end)

return {}
