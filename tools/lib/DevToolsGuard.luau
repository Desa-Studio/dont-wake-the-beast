--!strict
-- The dev-tools rule: the development shortcuts of Services/DevTools exist in one universe, the
-- test one of docs/entorno.md, that universe is never the one players join, and Main hands them
-- out, and builds the marketplace that gives paid things for free, only by the rule that reads it
-- (Rules/DevToolsRules.isEnabled).
local Checks = require("./Checks")
local Lexer = require("./Lexer")
local Publish = require("./Publish")

type Violation = Checks.Violation

local DevToolsGuard = {}

local RULE = "dev-tools"
local FIELD = "TestUniverseId"

-- The tokens of the only condition Main may ask, the way it may set `deps.devTools` with it, up to
-- the table it then hands, and the way it may build the trial marketplace (decision D93).
local IF_TRIALS = "if DevToolsRules . isEnabled ( game . GameId , RunService : IsStudio ( ) ) then"
local CONDITION = table.freeze(string.split(`devTools = {IF_TRIALS} \{`, " "))
local SIMULATOR = table.freeze(string.split("MarketplaceSim . new", " "))
local SIMULATED = table.freeze(string.split(`{IF_TRIALS} MarketplaceSim . new (`, " "))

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

-- Whether the tokens from `start` on are those of `expected`.
local function matches(tokens: { Lexer.Token }, start: number, expected: { string }): boolean
	for offset, text in expected do
		if textAt(tokens, start + offset - 1) ~= text then
			return false
		end
	end
	return true
end

-- Whether the assignment at `start` is the condition above, its table and `else nil`.
local function isByTheRule(tokens: { Lexer.Token }, start: number): boolean
	if not matches(tokens, start, CONDITION) then
		return false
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

-- Main must build the trial marketplace once, right behind the rule. Without the rule a published
-- server would stop at boot, since the simulator throws there, and nobody would hear the receipts.
local function checkSimulator(path: string, tokens: { Lexer.Token }): { Violation }
	local uses: { number } = {}
	for index in tokens do
		if matches(tokens, index, SIMULATOR) then
			table.insert(uses, index)
		end
	end
	local first = uses[1]
	-- SIMULATED ends in the call and its parenthesis, one token more than SIMULATOR.
	local start = if first then first + #SIMULATOR + 1 - #SIMULATED else 0
	if #uses == 1 and matches(tokens, start, SIMULATED) then
		return {}
	end
	local line = if first then tokens[first].line else 1
	local message = "call MarketplaceSim.new once, right after `if DevToolsRules.isEnabled("
		.. "game.GameId, RunService:IsStudio()) then`"
	return { violation(path, line, message) }
end

-- Main must set `devTools` once, by the rule.
local function checkShortcuts(path: string, tokens: { Lexer.Token }): { Violation }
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

-- Returns what is wrong with how `mainText`, the server's Main at `path`, hands out what only a
-- trial server may have: the shortcuts and the trial marketplace.
function DevToolsGuard.checkWiring(path: string, mainText: string): { Violation }
	local tokens = Lexer.tokenize(mainText)
	local found = checkShortcuts(path, tokens)
	local simulator = checkSimulator(path, tokens)
	return table.move(simulator, 1, #simulator, #found + 1, found)
end

return DevToolsGuard
