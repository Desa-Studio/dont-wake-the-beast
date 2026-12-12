--!strict
-- Reads `require` calls out of a Luau source and maps them to files and layers of the guide.
local Lexer = require("./Lexer")

type Token = Lexer.Token

export type RequireSite = { line: number, target: string }

local Requires = {}

-- Folder of each layer of docs/guia-de-ingenieria.md.
local LAYERS = table.freeze({
	{ prefix = "src/shared/Types/", layer = 0 },
	{ prefix = "src/shared/Config/", layer = 1 },
	{ prefix = "src/shared/Rules/", layer = 2 },
	{ prefix = "src/shared/Infra/", layer = 3 },
	{ prefix = "src/server/Services/", layer = 4 },
	{ prefix = "src/client/Controllers/", layer = 4 },
	{ prefix = "src/client/State/", layer = 4 },
	{ prefix = "src/client/UI/", layer = 4 },
	{ prefix = "src/server/CrossCutting/", layer = 5 },
})

-- Instance name of each Rojo mount, and the folder it comes from. `false` marks third-party code.
local MOUNTS: { [string]: string | false } = {
	Shared = "src/shared",
	Server = "src/server",
	Client = "src/client",
	Tests = "tests",
	Packages = false,
	DevPackages = false,
	Vendor = false,
}
table.freeze(MOUNTS)

local CHILD_LOOKUPS: { [string]: boolean } =
	{ WaitForChild = true, FindFirstChild = true, GetService = true }
table.freeze(CHILD_LOOKUPS)

local MAX_ALIAS_DEPTH = 8

-- Returns the layer (0 to 5) of a path relative to the repository root, or nil outside the layers.
function Requires.layerOf(path: string): number?
	for _, entry in LAYERS do
		if string.sub(path, 1, #entry.prefix) == entry.prefix then
			return entry.layer
		end
	end
	return nil
end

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
local function expand(names: { string }, aliases: { [string]: { string } }): { string }
	local expanded = names
	for _ = 1, MAX_ALIAS_DEPTH do
		local alias = aliases[expanded[1]]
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

local function readRequire(
	tokens: { Token },
	index: number,
	aliases: { [string]: { string } }
): string?
	local argument = tokens[index + 2]
	if not argument or tokens[index + 1].text ~= "(" then
		return nil
	end
	if argument.kind == "string" then
		return unquote(argument.text)
	end
	local names = readPath(tokens, index + 2)
	if not names then
		return nil
	end
	return table.concat(dropGame(expand(names, aliases)), ".")
end

-- Returns every `require` in `source` with its line and its target, local aliases expanded.
function Requires.sitesOf(source: string): { RequireSite }
	local tokens = Lexer.tokenize(source)
	local aliases: { [string]: { string } } = {}
	local sites: { RequireSite } = {}
	for index, token in tokens do
		local name, equals = tokens[index + 1], tokens[index + 2]
		if token.text == "local" and name and equals and equals.text == "=" then
			local names = readPath(tokens, index + 3)
			if names and names[1] ~= "require" then
				aliases[name.text] = dropGame(expand(names, aliases))
			end
		elseif token.kind == "word" and token.text == "require" and tokens[index + 1] then
			local target = readRequire(tokens, index, aliases)
			if target then
				table.insert(sites, { line = token.line, target = target })
			end
		end
	end
	return sites
end

-- Returns the target of every `require` in `source`, in order.
function Requires.requiresOf(source: string): { string }
	local targets = {}
	for _, site in Requires.sitesOf(source) do
		table.insert(targets, site.target)
	end
	return targets
end

local function findModule(base: string, known: { [string]: boolean }): string?
	for _, suffix in { ".luau", "/init.luau", ".server.luau", ".client.luau" } do
		if known[base .. suffix] then
			return base .. suffix
		end
	end
	return nil
end

-- Folder a script-relative path starts from: the file itself, or its folder for an init file.
local function scriptBase(fromPath: string): { string }
	local parts = string.split(fromPath, "/")
	local file = table.remove(parts) :: string
	if file ~= "init.luau" then
		table.insert(parts, (string.gsub(file, "%.luau$", "")))
	end
	return parts
end

local function resolveRelative(
	fromPath: string,
	names: { string },
	known: { [string]: boolean }
): string?
	local parts = scriptBase(fromPath)
	for index = 2, #names do
		if names[index] == "Parent" then
			table.remove(parts)
		else
			table.insert(parts, names[index])
		end
	end
	return findModule(table.concat(parts, "/"), known)
end

-- Maps a require target to a repository path. Returns the path, or nil and whether the target is
-- third-party code (a package, vendored code or a Lune built-in), which the checks skip.
function Requires.resolve(
	fromPath: string,
	target: string,
	known: { [string]: boolean }
): (string?, boolean)
	if string.find(target, "[/@]") then
		return nil, true
	end
	local names = string.split(target, ".")
	if names[1] == "script" then
		return resolveRelative(fromPath, names, known), false
	end
	for index, name in names do
		local mount = MOUNTS[name]
		if mount == false then
			return nil, true
		elseif mount then
			local rest = table.concat(names, "/", index + 1)
			return findModule(if rest == "" then mount else `{mount}/{rest}`, known), false
		end
	end
	return nil, false
end

return Requires
