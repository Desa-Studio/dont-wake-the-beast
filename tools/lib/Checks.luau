--!strict
-- The architecture rules of docs/guia-de-ingenieria.md that can be checked by reading the code.
local Cycles = require("./Cycles")
local Files = require("./Files")
local Lexer = require("./Lexer")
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
}
table.freeze(ENTRY_POINTS)

local PURE_FOLDERS = table.freeze({ "src/shared/Rules/", "src/shared/Config/" })

-- Folders whose modules reach their peers through `ctx`, never through `require`.
local PEER_FOLDERS = table.freeze({
	"src/server/Services/",
	"src/client/Controllers/",
	"src/server/CrossCutting/",
})

-- Token sequences that make a module depend on the clock, on chance or on the engine.
local BANNED_IN_PURE = table.freeze({
	{ "os", ".", "clock" },
	{ "os", ".", "time" },
	{ "os", ".", "date" },
	{ "tick", "(" },
	{ "time", "(" },
	{ "DateTime", ".", "now" },
	{ "math", ".", "random" },
	{ "math", ".", "randomseed" },
	{ "Random", ".", "new", "(", ")" },
	{ "Instance", ".", "new" },
	{ "task", ".", "wait" },
	{ "task", ".", "delay" },
	{ "task", ".", "spawn" },
	{ "task", ".", "defer" },
	{ "game" },
	{ "workspace" },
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

-- One `Script` in the server and one `LocalScript` in the client; everything else is a module.
function Checks.checkEntryPoints(files: { SourceFile }): { Violation }
	local found = {}
	for _, file in files do
		local isScript = string.match(file.path, "%.server%.luau$")
			or string.match(file.path, "%.client%.luau$")
		if startsWith(file.path, "src/") and isScript and not ENTRY_POINTS[file.path] then
			local message =
				"only src/server/Main.server.luau and src/client/Main.client.luau may be scripts"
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

-- A layer requires only lower layers, and peers of the same layer go through `ctx`.
function Checks.checkLayers(files: { SourceFile }): { Violation }
	local found = {}
	local known = knownPaths(files)
	for _, file in files do
		if not Requires.layerOf(file.path) then
			continue
		end
		for _, site in Requires.sitesOf(file.source) do
			local target, isExternal = Requires.resolve(file.path, site.target, known)
			local problem = if target then layerProblem(file.path, target) else nil
			if not target and not isExternal then
				problem =
					`cannot resolve require({site.target}): use a static path to a module of this repository`
			end
			if problem then
				table.insert(found, violation(file.path, site.line, "layers", problem))
			end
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

local function matchesAt(tokens: { Lexer.Token }, index: number, sequence: { string }): boolean
	local before = tokens[index - 1]
	if before and (before.text == "." or before.text == ":") then
		return false
	end
	for offset, text in sequence do
		local token = tokens[index + offset - 1]
		if not token or token.kind == "string" or token.text ~= text then
			return false
		end
	end
	return true
end

-- Returns the banned name that starts at `index`, if any.
local function bannedAt(tokens: { Lexer.Token }, index: number): string?
	for _, sequence in BANNED_IN_PURE do
		if matchesAt(tokens, index, sequence) then
			return table.concat(sequence)
		end
	end
	return nil
end

-- Rules and Config take time and randomness as parameters and never touch the engine.
function Checks.checkPureFolders(files: { SourceFile }): { Violation }
	local found = {}
	for _, file in files do
		local tokens = if inAny(file.path, PURE_FOLDERS) then Lexer.tokenize(file.source) else {}
		for index, token in tokens do
			local name = bannedAt(tokens, index)
			if name then
				local message =
					`{name} is not allowed in Rules or Config: take time, randomness and engine values as parameters`
				table.insert(found, violation(file.path, token.line, "pure-folders", message))
			end
		end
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
