--!strict
-- Architecture gate: prints one line per broken rule and exits 1 when any is an error.
-- Run with `lune run tools/arch` from the repository root.
local fs = require("@lune/fs")
local process = require("@lune/process")

local Checks = require("./lib/Checks")
local Files = require("./lib/Files")
local GameProject = require("./lib/GameProject")

local SCANNED = { "src", "tests", "tools" }
-- Fixtures break the rules on purpose.
local EXCLUDED = { "tools/tests/fixtures" }
-- The Rojo project that tools/publish builds and uploads.
local GAME_PROJECT = "default.project.json"

local files = Files.collect(".", SCANNED, EXCLUDED)
local errors = 0
local warnings = 0

local violations = Checks.all(files)
for _, found in GameProject.check(GAME_PROJECT, fs.readFile(GAME_PROJECT)) do
	table.insert(violations, found)
end

for _, found in violations do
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
