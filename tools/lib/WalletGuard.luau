--!strict
-- The wallet rule (invariant 3 of the spec): on the server only Services/Wallet writes the coins of a
-- player, so no balance changes without its check and its event. It reads tokens, not types, so it does
-- not see: a field that is not the last of an assignment to several (`a.coins, b = 1, 2`); a name kept
-- in a variable (`profile[key] = 0`) or passed to a function (`rawset`); a whole profile put in the
-- place of another; and anything in src/shared, whose rules write the profile a service hands them.
local Checks = require("./Checks")
local Files = require("./Files")
local Lexer = require("./Lexer")

type Token = Lexer.Token
type Violation = Checks.Violation

local WalletGuard = {}

local SERVER = "src/server/"
local WALLET = "src/server/Services/Wallet.luau"
-- What may stand between a field and the `=` of a compound assignment.
local OPERATORS: { [string]: boolean } =
	{ ["+"] = true, ["-"] = true, ["*"] = true, ["/"] = true, ["%"] = true, ["^"] = true }
table.freeze(OPERATORS)

local function textAt(tokens: { Token }, index: number): string
	local token = tokens[index]
	return if token then token.text else ""
end

-- The index just past a `.coins` or a `["coins"]` that starts at `index`, or nil.
local function fieldEnd(tokens: { Token }, index: number): number?
	if textAt(tokens, index) == "." and textAt(tokens, index + 1) == "coins" then
		return index + 2
	end
	local name = textAt(tokens, index + 1)
	local isKey = name == '"coins"' or name == "'coins'"
	if textAt(tokens, index) == "[" and isKey and textAt(tokens, index + 2) == "]" then
		return index + 3
	end
	return nil
end

-- Whether an assignment starts at `index`, compound or not. The lexer gives `//` as two tokens.
local function assigns(tokens: { Token }, index: number): boolean
	local first = index
	while OPERATORS[textAt(tokens, first)] do
		first += 1
	end
	return textAt(tokens, first) == "=" and textAt(tokens, first + 1) ~= "="
end

local function violation(path: string, line: number): Violation
	local message = "only Services/Wallet writes coins: call Wallet.change"
	return { path = path, line = line, rule = "wallet", message = message, severity = "error" }
end

-- Returns every place of the server outside the wallet that writes a `coins` field.
function WalletGuard.check(files: { Files.SourceFile }): { Violation }
	local found: { Violation } = {}
	for _, file in files do
		if string.sub(file.path, 1, #SERVER) ~= SERVER or file.path == WALLET then
			continue
		end
		local tokens = Lexer.tokenize(file.source)
		for index, token in tokens do
			local past = fieldEnd(tokens, index)
			if past and assigns(tokens, past) then
				table.insert(found, violation(file.path, token.line))
			end
		end
	end
	return found
end

return WalletGuard
