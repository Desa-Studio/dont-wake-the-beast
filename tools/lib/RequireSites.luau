--!strict
-- Reads the `require` calls of a Luau source: what each one names and whether a rule can follow it.
local Lexer = require("./Lexer")

type Token = Lexer.Token

-- `path` is a static instance path and `string` a require by string. `dynamic` is everything
-- else (a cast, a method call, a variable, `require` passed around): no rule can follow it.
export type RequireKind = "path" | "string" | "dynamic"

export type RequireSite = { line: number, target: string, kind: RequireKind }

-- What each local stands for: an instance path, or false when it holds anything else.
type Aliases = { [string]: { string } | false }

local RequireSites = {}

local CHILD_LOOKUPS: { [string]: boolean } =
	{ WaitForChild = true, FindFirstChild = true, GetService = true }
table.freeze(CHILD_LOOKUPS)

local MAX_ALIAS_DEPTH = 8
-- Tokens of a dynamic argument that the message quotes before it cuts.
local MAX_QUOTED_TOKENS = 16
local NOT_CALLED = "<as a value>"

local function unquote(text: string): string
	return (string.gsub(text, "^[\"'`](.*)[\"'`]$", "%1"))
end

-- Reads one link of an instance path at `index`: `.Name`, `["Name"]` or `:WaitForChild("Name")`.
local function readLink(tokens: { Token }, index: number): (string?, number)
	local first, second, third = tokens[index], tokens[index + 1], tokens[index + 2]
	if not first or not second then
		return nil, index
	end
	if first.text == "." and second.kind == "word" then
		return second.text, index + 2
	end
	if first.text == "[" and second.kind == "string" and third and third.text == "]" then
		return unquote(second.text), index + 3
	end
	local name, close = tokens[index + 3], tokens[index + 4]
	local isLookup = first.text == ":"
		and CHILD_LOOKUPS[second.text]
		and third
		and third.text == "("
	if isLookup and name and name.kind == "string" and close and close.text == ")" then
		return unquote(name.text), index + 5
	end
	return nil, index
end

-- Reads a dotted instance path that starts at `index`. Returns its names and the next index.
local function readPath(tokens: { Token }, index: number): ({ string }?, number)
	local head = tokens[index]
	if not head or head.kind ~= "word" then
		return nil, index
	end
	local names = { head.text }
	local cursor = index + 1
	while true do
		local name, nextIndex = readLink(tokens, cursor)
		if not name then
			break
		end
		table.insert(names, name)
		cursor = nextIndex
	end
	return names, cursor
end

-- Replaces a leading local alias (`local Shared = ReplicatedStorage.Shared`) by what it names.
-- Returns nil when the path starts at a local that does not hold a static path.
local function expand(names: { string }, aliases: Aliases): { string }?
	local expanded = names
	for _ = 1, MAX_ALIAS_DEPTH do
		local alias = aliases[expanded[1]]
		if alias == false then
			return nil
		end
		if not alias or alias[1] == expanded[1] then
			break
		end
		local joined = table.clone(alias)
		table.move(expanded, 2, #expanded, #joined + 1, joined)
		expanded = joined
	end
	return expanded
end

-- `game:GetService("X")` reads as the path `game.X`; the service is what matters.
local function dropGame(names: { string }): { string }
	if names[1] == "game" and #names > 1 then
		return table.move(names, 2, #names, 1, {})
	end
	return names
end

-- True when the path that ends just before `cursor` is the whole right-hand side of its
-- statement: what follows opens a statement of its own, on a later line.
local function endsStatement(tokens: { Token }, cursor: number): boolean
	local last, following = tokens[cursor - 1], tokens[cursor]
	if not following or following.text == ";" then
		return true
	end
	local isOperator = following.text == "and" or following.text == "or"
	return following.line > last.line and following.kind == "word" and not isOperator
end

-- Remembers what `local Name = <path>` stands for. A local that holds anything else (a call, a
-- cast, a path cut short by a method) is remembered as such: reading only the start of its value
-- would point its requires at the wrong module.
local function recordAlias(tokens: { Token }, index: number, aliases: Aliases)
	local name, equals = tokens[index + 1], tokens[index + 2]
	if not name or not equals or equals.text ~= "=" then
		return
	end
	local names, cursor = readPath(tokens, index + 3)
	local path = if names and endsStatement(tokens, cursor) then expand(names, aliases) else nil
	aliases[name.text] = if path then dropGame(path) else false
end

-- Returns the text between the parenthesis at `open` and the one that closes it, for a message.
local function argumentText(tokens: { Token }, open: number): string
	local text = ""
	local depth = 1
	for index = open + 1, #tokens do
		local token, before = tokens[index], tokens[index - 1]
		depth += if token.text == "(" then 1 elseif token.text == ")" then -1 else 0
		if depth == 0 then
			break
		elseif index - open > MAX_QUOTED_TOKENS then
			return text .. "..."
		end
		local needsSpace = token.kind ~= "symbol" and before.kind ~= "symbol"
		text ..= if needsSpace then " " .. token.text else token.text
	end
	return text
end

-- Reads the argument of the call whose parenthesis is at `open`.
local function readArgument(
	tokens: { Token },
	open: number,
	aliases: Aliases
): (RequireKind, string)
	local argument, close = tokens[open + 1], tokens[open + 2]
	if argument and argument.kind == "string" and close and close.text == ")" then
		return "string", unquote(argument.text)
	end
	local names, cursor = readPath(tokens, open + 1)
	local path = if names then expand(names, aliases) else nil
	local closing = tokens[cursor]
	-- A path cut short (`script:FindFirstAncestor("Shared").Infra.Log` stops at `script`) names
	-- another module, so only a path that runs up to the closing parenthesis counts.
	if path and closing and closing.text == ")" then
		return "path", table.concat(dropGame(path), ".")
	end
	return "dynamic", argumentText(tokens, open)
end

-- True when the word at `index` is a field of something else (`loader.require`), not the global.
local function isField(tokens: { Token }, index: number): boolean
	local before, twoBefore = tokens[index - 1], tokens[index - 2]
	if not before or (before.text ~= "." and before.text ~= ":") then
		return false
	end
	-- `..` is two tokens: `name .. require(module)` still calls the global.
	return not (twoBefore and twoBefore.text == "." and before.text == ".")
end

-- Reads the `require` at `index`, or returns nil when the word is not the global function.
local function readRequire(tokens: { Token }, index: number, aliases: Aliases): RequireSite?
	if isField(tokens, index) then
		return nil
	end
	local line = tokens[index].line
	local after = tokens[index + 1]
	if after and after.kind == "string" then
		return { line = line, target = unquote(after.text), kind = "string" }
	end
	if not after or after.text ~= "(" then
		-- `local load = require` hands the function to code that no rule can read.
		return { line = line, target = NOT_CALLED, kind = "dynamic" }
	end
	local kind, target = readArgument(tokens, index + 1, aliases)
	return { line = line, target = target, kind = kind }
end

-- Returns every `require` in `source` with its line, its kind and its target, aliases expanded.
function RequireSites.read(source: string): { RequireSite }
	local tokens = Lexer.tokenize(source)
	local aliases: Aliases = {}
	local sites: { RequireSite } = {}
	for index, token in tokens do
		if token.kind ~= "word" then
			continue
		end
		if token.text == "local" then
			recordAlias(tokens, index, aliases)
		elseif token.text == "require" then
			local site = readRequire(tokens, index, aliases)
			if site then
				table.insert(sites, site)
			end
		end
	end
	return sites
end

return RequireSites
