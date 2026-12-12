--!strict
-- Finds what makes a module of Rules or Config depend on the clock, on chance or on the engine.
local Files = require("./Files")
local Lexer = require("./Lexer")

type SourceFile = Files.SourceFile

export type Finding = { path: string, line: number, name: string }

local Purity = {}

local PURE_FOLDERS = table.freeze({ "src/shared/Rules/", "src/shared/Config/" })

-- Token sequences that make a module depend on the clock, on chance or on the engine.
local BANNED = table.freeze({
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

local function isPure(path: string): boolean
	for _, folder in PURE_FOLDERS do
		if string.sub(path, 1, #folder) == folder then
			return true
		end
	end
	return false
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
	for _, sequence in BANNED do
		if matchesAt(tokens, index, sequence) then
			return table.concat(sequence)
		end
	end
	return nil
end

-- Returns every banned name used by the files of Rules and Config, with its line.
function Purity.find(files: { SourceFile }): { Finding }
	local found: { Finding } = {}
	for _, file in files do
		local tokens = if isPure(file.path) then Lexer.tokenize(file.source) else {}
		for index, token in tokens do
			local name = bannedAt(tokens, index)
			if name then
				table.insert(found, { path = file.path, line = token.line, name = name })
			end
		end
	end
	return found
end

return Purity
