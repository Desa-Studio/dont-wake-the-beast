--!strict
-- The receipts rule: Main opens the ReceiptDesk before anything that can throw, and the desk
-- requires nothing. With no ProcessReceipt Roblox acknowledges what players paid by itself
-- (decision D86), so a boot that stops earlier would lose their purchases. Nothing else in the game
-- names a receipt callback: a second one would replace the desk.
local Checks = require("./Checks")
local Files = require("./Files")
local Lexer = require("./Lexer")

type Violation = Checks.Violation

local ReceiptGuard = {}

local DESK_PATH = "src/shared/Infra/ReceiptDesk.luau"

local GAME = "src/"
local CALLBACKS = table.freeze({ "ProcessReceipt", "BindReceiptHandler" })

-- All that Main may do before it opens the desk, as tokens; `*` is any one token.
local SERVICE = table.freeze(string.split("local * = game : GetService ( * )", " "))
local OPENING = table.freeze(
	string.split(
		"local ReceiptDesk = require ( ReplicatedStorage . Shared . Infra . ReceiptDesk ) "
			.. "local * = ReceiptDesk . open ( MarketplaceService )",
		" "
	)
)
local OPEN = table.freeze(string.split("ReceiptDesk . open", " "))

-- Whether the tokens from `start` on are those of `expected`.
local function matches(tokens: { Lexer.Token }, start: number, expected: { string }): boolean
	for offset, text in expected do
		local token = tokens[start + offset - 1]
		if token == nil or (text ~= "*" and token.text ~= text) then
			return false
		end
	end
	return true
end

local function violation(path: string, line: number, message: string): Violation
	return { path = path, line = line, rule = "receipts", message = message, severity = "error" }
end

-- Returns what is wrong with where `mainText`, the server's Main at `path`, opens the desk, and
-- with `deskText`, the module it opens.
function ReceiptGuard.check(path: string, mainText: string, deskText: string): { Violation }
	local found: { Violation } = {}
	local tokens = Lexer.tokenize(mainText)
	local start = 1
	while matches(tokens, start, SERVICE) do
		start += #SERVICE
	end
	local opens = 0
	for index in tokens do
		opens += if matches(tokens, index, OPEN) then 1 else 0
	end
	if opens ~= 1 or not matches(tokens, start, OPENING) then
		local line = if tokens[start] then tokens[start].line else 1
		local message = "right after the GetService lines, and only there, require ReceiptDesk and "
			.. "call ReceiptDesk.open(MarketplaceService): nothing that can throw goes before"
		table.insert(found, violation(path, line, message))
	end
	for _, token in Lexer.tokenize(deskText) do
		if token.text == "require" then
			local message = "ReceiptDesk requires nothing: a module that fails would take it down"
			table.insert(found, violation(DESK_PATH, token.line, message))
		end
	end
	return found
end

-- Returns every receipt callback that the game names outside the desk, by its name or in a string;
-- comments may.
function ReceiptGuard.checkCallbacks(files: { Files.SourceFile }): { Violation }
	local found: { Violation } = {}
	for _, file in files do
		if string.sub(file.path, 1, #GAME) ~= GAME or file.path == DESK_PATH then
			continue
		end
		for _, token in Lexer.tokenize(file.source) do
			for _, name in CALLBACKS do
				if string.find(token.text, name, 1, true) then
					local message = `only {DESK_PATH} may name {name}: take the receipts from it`
					table.insert(found, violation(file.path, token.line, message))
				end
			end
		end
	end
	return found
end

return ReceiptGuard
