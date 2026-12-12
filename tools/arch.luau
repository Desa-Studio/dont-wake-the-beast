--!strict
-- Architecture gate: prints one line per broken rule and exits 1 when any is an error.
-- Run with `lune run tools/arch` from the repository root.
local process = require("@lune/process")

local Checks = require("./lib/Checks")
local Files = require("./lib/Files")

local SCANNED = { "src", "tests", "tools" }
-- Fixtures break the rules on purpose.
local EXCLUDED = { "tools/tests/fixtures" }

local files = Files.collect(".", SCANNED, EXCLUDED)
local errors = 0
local warnings = 0

for _, found in Checks.all(files) do
	if found.severity == "warning" then
		warnings += 1
		print(`{found.path}:{found.line}: warning [{found.rule}] {found.message}`)
	else
		errors += 1
		print(`{found.path}:{found.line}: [{found.rule}] {found.message}`)
	end
end

print(`arch: {#files} files, {errors} errors, {warnings} warnings`)
if errors > 0 then
	process.exit(1)
end
