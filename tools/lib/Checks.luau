--!strict
-- The architecture rules of docs/guia-de-ingenieria.md that can be checked by reading the code.
local Cycles = require("./Cycles")
local Files = require("./Files")
local Lexer = require("./Lexer")
local Purity = require("./Purity")
local Requires = require("./Requires")

type SourceFile = Files.SourceFile

export type Violation = {
	path: string,
	line: number,
	rule: string,
	message: string,
	severity: "error" | "warning",
}

local Checks = {}

local FILE_WARNING_LINES = 300
local FILE_ERROR_LINES = 400
local FUNCTION_MAX_LINES = 50

local ENTRY_POINTS: { [string]: boolean } = {
	["src/server/Main.server.luau"] = true,
	["src/client/Main.client.luau"] = true,
	["src/first/Main.client.luau"] = true,
}
table.freeze(ENTRY_POINTS)

-- Where the game's code lives: every require there has to name a file of the repository.
local GAME_FOLDERS = table.freeze({ "src/", "tests/" })

-- What the published place does not contain: test.project.json mounts them, the game does not.
local TEST_ONLY_FOLDER = "tests/"
-- What is in it is pasted whole in Studio, and is no module of the place.
local PASTED_FOLDER = "tests/perf/"
local TEST_ONLY_MOUNT = "DevPackages"

-- What the client gets before the rest: what it requires from anywhere else would not be there yet.
local FIRST_FOLDER = "src/first/"

-- Folders whose modules reach their peers through `ctx`, never through `require`.
local PEER_FOLDERS = table.freeze({
	"src/server/Services/",
	"src/client/Controllers/",
	"src/server/CrossCutting/",
})

local function startsWith(text: string, prefix: string): boolean
	return string.sub(text, 1, #prefix) == prefix
end

local function inAny(path: string, folders: { string }): boolean
	for _, folder in folders do
		if startsWith(path, folder) then
			return true
		end
	end
	return false
end

local function violation(path: string, line: number, rule: string, message: string): Violation
	return { path = path, line = line, rule = rule, message = message, severity = "error" }
end

local function knownPaths(files: { SourceFile }): { [string]: boolean }
	local known = {}
	for _, file in files do
		known[file.path] = true
	end
	return known
end

-- One `Script` in the server, one `LocalScript` in the client and the one that covers the screen before that;
-- everything else is a module.
function Checks.checkEntryPoints(files: { SourceFile }): { Violation }
	local found = {}
	for _, file in files do
		local isScript = string.match(file.path, "%.server%.luau$")
			or string.match(file.path, "%.client%.luau$")
		if startsWith(file.path, "src/") and isScript and not ENTRY_POINTS[file.path] then
			local message =
				"only the Main of src/server, of src/client and of src/first may be scripts"
			table.insert(found, violation(file.path, 1, "entry-points", message))
		end
	end
	return found
end

-- The module a peer folder file belongs to: `src/server/Services/Trip` for Trip.luau or Trip/*.
local function peerUnit(path: string): string?
	for _, folder in PEER_FOLDERS do
		if startsWith(path, folder) then
			local name = string.match(string.sub(path, #folder + 1), "^[^/.]+")
			return folder .. (name or "")
		end
	end
	return nil
end

local function layerProblem(fromPath: string, toPath: string): string?
	local fromLayer, toLayer = Requires.layerOf(fromPath), Requires.layerOf(toPath)
	if not fromLayer or not toLayer then
		return nil
	end
	if toLayer > fromLayer then
		return `layer {fromLayer} may not require layer {toLayer} ({toPath})`
	end
	local fromUnit, toUnit = peerUnit(fromPath), peerUnit(toPath)
	if fromUnit and toUnit and fromUnit ~= toUnit then
		return `{toPath} is a peer module: receive it through ctx instead of require`
	end
	return nil
end

-- What is wrong with one require of `fromPath`, if anything. A script pasted in Studio may take, as a
-- value, a library that comes with Studio.
local function requireProblem(
	fromPath: string,
	site: Requires.RequireSite,
	known: { [string]: boolean }
): string?
	local target, outside = Requires.resolve(fromPath, site, known)
	local isStudios = site.kind == "dynamic" and startsWith(fromPath, PASTED_FOLDER)
	if not target and not outside and not isStudios then
		return `cannot resolve require({site.target}): use a static path to a module of this repository`
	end
	local isTestOnly = outside == TEST_ONLY_MOUNT
		or (target ~= nil and startsWith(target, TEST_ONLY_FOLDER))
	if isTestOnly and startsWith(fromPath, "src/") then
		return `{target or outside} is test-only: the published place does not contain it`
	end
	local comesLater = outside ~= nil or (target ~= nil and not startsWith(target, FIRST_FOLDER))
	if startsWith(fromPath, FIRST_FOLDER) and comesLater then
		return `{target or outside} comes after src/first: it may require only what is beside it`
	end
	return if target then layerProblem(fromPath, target) else nil
end

-- A layer requires only lower layers, peers of the same layer go through `ctx`, src/ stays out
-- of test-only code, and every require of the game's code names a file of the repository.
function Checks.checkLayers(files: { SourceFile }): { Violation }
	local found = {}
	local known = knownPaths(files)
	for _, file in files do
		local sites = if inAny(file.path, GAME_FOLDERS) then Requires.sitesOf(file.source) else {}
		for _, site in sites do
			local problem = requireProblem(file.path, site, known)
			if problem then
				table.insert(found, violation(file.path, site.line, "layers", problem))
			end
		end
	end
	return found
end

-- What is wrong with where a file is or with how it is named, if anything.
local function placementProblem(path: string): string?
	if not inAny(path, GAME_FOLDERS) then
		return nil
	end
	if string.match(path, "%.lua$") then
		return "rename it to .luau: the sources of this repository are .luau files"
	end
	if string.match(path, "%.spec%.luau$") and not startsWith(path, "tests/") then
		return "move it into tests/: the test runner looks nowhere else, so this one never runs"
	end
	local isPlaced = ENTRY_POINTS[path] or Requires.layerOf(path) ~= nil
	if startsWith(path, "src/") and not isPlaced then
		return "module outside the layer folders: move it into the layer folder it belongs to"
	end
	return nil
end

-- Every module of src/ lives in a layer folder and every source is a .luau file. The layer rule
-- has nothing to say about a module anywhere else, so one there could carry any require.
function Checks.checkPlacement(files: { SourceFile }): { Violation }
	local found = {}
	for _, file in files do
		local problem = placementProblem(file.path)
		if problem then
			table.insert(found, violation(file.path, 1, "placement", problem))
		end
	end
	return found
end

-- No module reaches itself by following requires.
function Checks.checkCycles(files: { SourceFile }): { Violation }
	local found = {}
	for _, cycle in Cycles.find(files) do
		table.insert(
			found,
			violation(cycle.path, cycle.line, "cycles", `require cycle: {cycle.chain}`)
		)
	end
	return found
end

-- Files warn past 300 lines and fail past 400; a function fails past 50 lines.
function Checks.checkSize(files: { SourceFile }): { Violation }
	local found = {}
	for _, file in files do
		local count = #file.lines
		if count > FILE_ERROR_LINES then
			local message = `file has {count} lines (limit {FILE_ERROR_LINES})`
			table.insert(found, violation(file.path, 1, "size", message))
		elseif count > FILE_WARNING_LINES then
			local message = `file has {count} lines (warning past {FILE_WARNING_LINES})`
			local warning = violation(file.path, 1, "size", message)
			warning.severity = "warning"
			table.insert(found, warning)
		end
		for _, span in Lexer.functionSpans(file.source) do
			local length = span.last - span.first + 1
			if length > FUNCTION_MAX_LINES then
				local message = `function has {length} lines (limit {FUNCTION_MAX_LINES})`
				table.insert(found, violation(file.path, span.first, "size", message))
			end
		end
	end
	return found
end

-- Every file starts with `--!strict`, or with another mode and a `-- Reason:` line under it.
function Checks.checkStrict(files: { SourceFile }): { Violation }
	local found = {}
	for _, file in files do
		local first, second = file.lines[1] or "", file.lines[2] or ""
		local isExcused = startsWith(first, "--!") and startsWith(second, "-- Reason:")
		if first ~= "--!strict" and not isExcused then
			local message =
				"first line must be --!strict (or another mode with a `-- Reason:` line under it)"
			table.insert(found, violation(file.path, 1, "strict", message))
		end
	end
	return found
end

-- Rules and Config take time and randomness as parameters and never touch the engine.
function Checks.checkPureFolders(files: { SourceFile }): { Violation }
	local found = {}
	for _, use in Purity.find(files) do
		local message =
			`{use.name} is not allowed in Rules or Config: take time, randomness and engine values as parameters`
		table.insert(found, violation(use.path, use.line, "pure-folders", message))
	end
	return found
end

-- Every module of Rules has its spec file in tests/, at the mirrored path.
function Checks.checkRuleTests(files: { SourceFile }): { Violation }
	local found = {}
	local known = knownPaths(files)
	local folder = "src/shared/Rules/"
	for _, file in files do
		if not startsWith(file.path, folder) then
			continue
		end
		local name = string.gsub(string.sub(file.path, #folder + 1), "%.luau$", "")
		local spec = `tests/shared/Rules/{name}.spec.luau`
		if not known[spec] then
			table.insert(found, violation(file.path, 1, "rule-tests", `missing test file {spec}`))
		end
	end
	return found
end

-- Runs every rule over `files`.
function Checks.all(files: { SourceFile }): { Violation }
	local found: { Violation } = {}
	local rules: { (files: { SourceFile }) -> { Violation } } = {
		Checks.checkEntryPoints,
		Checks.checkLayers,
		Checks.checkPlacement,
		Checks.checkCycles,
		Checks.checkSize,
		Checks.checkStrict,
		Checks.checkPureFolders,
		Checks.checkRuleTests,
	}
	for _, rule in rules do
		for _, item in rule(files) do
			table.insert(found, item)
		end
	end
	return found
end

return Checks
