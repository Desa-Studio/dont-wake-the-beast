--!strict
-- Architecture gate: prints one line per broken rule and exits 1 when any is an error.
-- Run with `lune run tools/arch` from the repository root.
local fs = require("@lune/fs")
local process = require("@lune/process")

local Checks = require("./lib/Checks")
local DevToolsGuard = require("./lib/DevToolsGuard")
local Files = require("./lib/Files")
local GameProject = require("./lib/GameProject")
local ReceiptGuard = require("./lib/ReceiptGuard")
local WalletGuard = require("./lib/WalletGuard")

local SCANNED = { "src", "tests", "tools" }
-- Fixtures break the rules on purpose.
local EXCLUDED = { "tools/tests/fixtures" }
-- The Rojo project that tools/publish builds and uploads.
local GAME_PROJECT = "default.project.json"
-- Where the development shortcuts say which universe has them, and the document they answer to.
local DEV_TOOLS_CONFIG = "src/shared/Config/DevTools.luau"
local ENVIRONMENT_DOC = "docs/entorno.md"
local SERVER_MAIN = "src/server/Main.server.luau"
local RECEIPT_DESK = "src/shared/Infra/ReceiptDesk.luau"

local files = Files.collect(".", SCANNED, EXCLUDED)
local errors = 0
local warnings = 0

local violations = Checks.all(files)
for _, found in GameProject.check(GAME_PROJECT, fs.readFile(GAME_PROJECT)) do
	table.insert(violations, found)
end
local devTools = DevToolsGuard.check(
	DEV_TOOLS_CONFIG,
	fs.readFile(DEV_TOOLS_CONFIG),
	fs.readFile(ENVIRONMENT_DOC)
)
for _, found in devTools do
	table.insert(violations, found)
end
for _, found in DevToolsGuard.checkWiring(SERVER_MAIN, fs.readFile(SERVER_MAIN)) do
	table.insert(violations, found)
end
local receipts =
	ReceiptGuard.check(SERVER_MAIN, fs.readFile(SERVER_MAIN), fs.readFile(RECEIPT_DESK))
for _, found in receipts do
	table.insert(violations, found)
end
for _, found in ReceiptGuard.checkCallbacks(files) do
	table.insert(violations, found)
end
for _, found in WalletGuard.check(files) do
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
