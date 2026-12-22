--!strict
-- The dev-tools rule: the development shortcuts of Services/DevTools exist in one universe, the
-- test one of docs/entorno.md, that universe is never the one players join, and Main hands them
-- out only by the rule that reads it (Rules/DevToolsRules.isEnabled).
local Checks = require("./Checks")
local Lexer = require("./Lexer")
local Publish = require("./Publish")

type Violation = Checks.Violation

local DevToolsGuard = {}

local RULE = "dev-tools"
local FIELD = "TestUniverseId"

-- The tokens of the one way Main may set `deps.devTools`, up to the table it then hands.
local CONDITION = table.freeze(
	string.split(
		"devTools = if DevToolsRules . isEnabled ( game . GameId , RunService : IsStudio ( ) ) then {",
		" "
	)
)

local function violation(path: string, line: number, message: string): Violation
	return { path = path, line = line, rule = RULE, message = message, severity = "error" }
end

-- Returns the universe the config names and the line that names it.
local function universeOf(configText: string): (string?, number)
	for line, content in string.split(configText, "\n") do
		local id = string.match(content, `{FIELD}%s*=%s*(%d+)`)
		if id then
			return id, line
		end
	end
	return nil, 1
end

-- Returns what is wrong with the universe of the shortcuts: `configText` is the config at `path`
-- and `doc` the text of the environment document.
function DevToolsGuard.check(path: string, configText: string, doc: string): { Violation }
	local id, line = universeOf(configText)
	if id == nil then
		return { violation(path, line, `{FIELD} is missing: the shortcuts need their one universe`) }
	end
	local staging = Publish.targetOf(doc, "staging")
	if staging == nil or staging.universeId ~= id then
		local expected = if staging then staging.universeId else "none yet"
		return {
			violation(
				path,
				line,
				`{FIELD} must be the test universe of docs/entorno.md ({expected})`
			),
		}
	end
	local production = Publish.targetOf(doc, "production")
	if production and production.universeId == id then
		return {
			violation(
				path,
				line,
				`the production universe is {id} too: players would get the shortcuts`
			),
		}
	end
	return {}
end

local function textAt(tokens: { Lexer.Token }, index: number): string
	local token = tokens[index]
	return if token then token.text else ""
end

-- Whether the assignment at `start` is the condition above, its table and `else nil`.
local function isByTheRule(tokens: { Lexer.Token }, start: number): boolean
	for offset, text in CONDITION do
		if textAt(tokens, start + offset - 1) ~= text then
			return false
		end
	end
	local index = start + #CONDITION
	local depth = 1
	while depth > 0 and index <= #tokens do
		local text = textAt(tokens, index)
		depth += if text == "{" then 1 elseif text == "}" then -1 else 0
		index += 1
	end
	local after = textAt(tokens, index + 2)
	return textAt(tokens, index) == "else"
		and textAt(tokens, index + 1) == "nil"
		and (after == "," or after == "}")
end

-- Returns what is wrong with how `mainText`, the server's Main at `path`, hands the shortcuts
-- out: it must set `devTools` once, by the rule.
function DevToolsGuard.checkWiring(path: string, mainText: string): { Violation }
	local tokens = Lexer.tokenize(mainText)
	local assignments: { number } = {}
	for index, token in tokens do
		if token.text == "devTools" and textAt(tokens, index + 1) == "=" then
			table.insert(assignments, index)
		end
	end
	local first = assignments[1]
	if #assignments == 1 and isByTheRule(tokens, first) then
		return {}
	end
	local line = if first then tokens[first].line else 1
	local message = "set devTools once, `if DevToolsRules.isEnabled(game.GameId, "
		.. "RunService:IsStudio()) then ... else nil`"
	return { violation(path, line, message) }
end

return DevToolsGuard
