--!strict
-- Token scanner for Luau sources: skips comments, keeps strings whole and pairs block keywords.

export type TokenKind = "word" | "number" | "string" | "symbol"

export type Token = {
	kind: TokenKind,
	text: string,
	line: number,
}

export type Span = { first: number, last: number }

type Frame = { isFunction: boolean, line: number, pendingIfExpressions: number }

local Lexer = {}

-- Words that are followed by an expression, so an `if` right after them is an if-expression.
local EXPRESSION_LEADERS: { [string]: boolean } = {
	["return"] = true,
	["and"] = true,
	["or"] = true,
	["not"] = true,
	["in"] = true,
	["until"] = true,
	["while"] = true,
	["if"] = true,
	["elseif"] = true,
}
table.freeze(EXPRESSION_LEADERS)

-- Symbols that can end a statement, so an `if` right after them starts a new statement. `?` only
-- closes an optional type (`): number?`, `local best: Beast?`), and no expression can follow one.
local STATEMENT_ENDERS: { [string]: boolean } = {
	[")"] = true,
	["]"] = true,
	["}"] = true,
	[";"] = true,
	["..."] = true,
	["?"] = true,
}
table.freeze(STATEMENT_ENDERS)

local function countNewlines(text: string): number
	local _, count = string.gsub(text, "\n", "")
	return count
end

-- Returns the index just past a long bracket (`[[ ]]`, `[=[ ]=]`) opening at `start`, or nil.
local function longBracketEnd(source: string, start: number): number?
	local equals = string.match(source, "^%[(=*)%[", start)
	if not equals then
		return nil
	end
	local closing = "]" .. equals .. "]"
	local _, last = string.find(source, closing, start, true)
	return (last or #source) + 1
end

-- Returns the index just past a quoted string opening at `start`.
local function quotedEnd(source: string, start: number, quote: string): number
	local index = start + 1
	while index <= #source do
		local char = string.sub(source, index, index)
		if char == "\\" then
			index += 2
		elseif char == quote or (char == "\n" and quote ~= "`") then
			return index + 1
		else
			index += 1
		end
	end
	return index
end

-- Returns the index just past the comment that opens at `start`.
local function commentEnd(source: string, start: number): number
	local long = longBracketEnd(source, start + 2)
	if long then
		return long
	end
	local newline = string.find(source, "\n", start, true)
	return newline or #source + 1
end

-- Returns the kind and the end index (exclusive) of the token that opens at `start`.
local function scanToken(source: string, start: number): (TokenKind, number)
	local char = string.sub(source, start, start)
	if char == '"' or char == "'" or char == "`" then
		return "string", quotedEnd(source, start, char)
	end
	local long = if char == "[" then longBracketEnd(source, start) else nil
	if long then
		return "string", long
	end
	local _, wordEnd = string.find(source, "^[%a_][%w_]*", start)
	if wordEnd then
		return "word", wordEnd + 1
	end
	local _, numberEnd = string.find(source, "^%d[%w_]*%.?[%w_]*", start)
	if numberEnd then
		return "number", numberEnd + 1
	end
	if string.sub(source, start, start + 2) == "..." then
		return "symbol", start + 3
	end
	return "symbol", start + 1
end

-- Splits `source` into tokens, dropping comments and whitespace.
function Lexer.tokenize(source: string): { Token }
	local tokens: { Token } = {}
	local index = 1
	local line = 1
	while index <= #source do
		local char = string.sub(source, index, index)
		if char == "\n" then
			line += 1
			index += 1
		elseif string.match(char, "%s") then
			index += 1
		elseif string.sub(source, index, index + 1) == "--" then
			local finish = commentEnd(source, index)
			line += countNewlines(string.sub(source, index, finish - 1))
			index = finish
		else
			local kind, finish = scanToken(source, index)
			local text = string.sub(source, index, finish - 1)
			table.insert(tokens, { kind = kind, text = text, line = line })
			line += countNewlines(text)
			index = finish
		end
	end
	return tokens
end

-- True when a word that follows `previous` opens a statement rather than an if-expression.
local function opensStatement(
	token: Token,
	previous: Token?,
	previousWasExpression: boolean
): boolean
	if not previous then
		return true
	end
	if previous.text == ">" and previous.kind == "symbol" then
		-- `>` closes a generic type (`): Array<T>`) or compares. A comparison goes on with its
		-- right-hand side on the same line; a type is followed by the next statement on a new one.
		return token.line > previous.line
	end
	if previous.kind == "symbol" then
		return STATEMENT_ENDERS[previous.text] == true
	end
	if previous.kind ~= "word" then
		return true
	end
	if previous.text == "then" or previous.text == "else" then
		return not previousWasExpression
	end
	return not EXPRESSION_LEADERS[previous.text]
end

local function push(stack: { Frame }, token: Token, isFunction: boolean)
	table.insert(stack, { isFunction = isFunction, line = token.line, pendingIfExpressions = 0 })
end

-- Applies one keyword to the block stack. Returns true when the keyword belongs to an if-expression.
local function applyWord(
	stack: { Frame },
	spans: { Span },
	token: Token,
	startsStatement: boolean
): boolean
	local top = stack[#stack]
	local word = token.text
	if word == "function" or word == "do" or word == "repeat" then
		push(stack, token, word == "function")
	elseif word == "if" and startsStatement then
		push(stack, token, false)
	elseif word == "if" then
		top.pendingIfExpressions += 1
	elseif word == "then" then
		return top.pendingIfExpressions > 0
	elseif word == "else" and top.pendingIfExpressions > 0 then
		top.pendingIfExpressions -= 1
		return true
	elseif (word == "end" or word == "until") and #stack > 1 then
		table.remove(stack)
		if top.isFunction then
			table.insert(spans, { first = top.line, last = token.line })
		end
	end
	return false
end

-- Returns the first and last line of every function in `source`, innermost first.
function Lexer.functionSpans(source: string): { Span }
	local spans: { Span } = {}
	local stack: { Frame } = { { isFunction = false, line = 1, pendingIfExpressions = 0 } }
	local previous: Token? = nil
	local previousWasExpression = false

	for _, token in Lexer.tokenize(source) do
		local isExpression = false
		if token.kind == "word" then
			local startsStatement = opensStatement(token, previous, previousWasExpression)
			isExpression = applyWord(stack, spans, token, startsStatement)
		end
		previous = token
		previousWasExpression = isExpression
	end
	return spans
end

return Lexer
