--!strict
-- Maps the `require` calls of a Luau source to files and layers of the guide.
local RequireSites = require("./RequireSites")

export type RequireSite = RequireSites.RequireSite

local Requires = {}

-- Folder of each layer of docs/guia-de-ingenieria.md.
local LAYERS = table.freeze({
	{ prefix = "src/first/", layer = 0 },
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
	First = "src/first",
	Shared = "src/shared",
	Server = "src/server",
	Client = "src/client",
	Tests = "tests",
	Packages = false,
	DevPackages = false,
	Vendor = false,
}
table.freeze(MOUNTS)

-- Where a relative require by string starts, as the instance path it means: `./X` is the
-- sibling `script.Parent.X`, in a module and in an init file alike.
local STRING_HEADS: { [string]: { string } } = {
	["@self"] = { "script" },
	["."] = { "script", "Parent" },
	[".."] = { "script", "Parent", "Parent" },
}
table.freeze(STRING_HEADS)

local LUNE_PREFIX = "@lune/"
local TOOLS_PREFIX = "tools/"

-- Returns the layer (0 to 5) of a path relative to the repository root, or nil outside the layers.
function Requires.layerOf(path: string): number?
	for _, entry in LAYERS do
		if string.sub(path, 1, #entry.prefix) == entry.prefix then
			return entry.layer
		end
	end
	return nil
end

-- Returns every `require` in `source` with its line, its kind and its target, aliases expanded.
function Requires.sitesOf(source: string): { RequireSite }
	return RequireSites.read(source)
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

-- Resolves a require by string. A relative one names a file like the instance path it means.
-- Anything else (`@game/...`, a bare name) names nothing the checks can follow, except in tools/,
-- which runs on Lune and keeps Lune's own resolution.
local function resolveString(
	fromPath: string,
	target: string,
	known: { [string]: boolean }
): (string?, string?)
	if string.sub(target, 1, #LUNE_PREFIX) == LUNE_PREFIX then
		return nil, "@lune"
	end
	local segments = string.split(target, "/")
	local head = STRING_HEADS[segments[1]]
	local found: string? = nil
	if head then
		local names = table.clone(head)
		for index = 2, #segments do
			table.insert(names, if segments[index] == ".." then "Parent" else segments[index])
		end
		found = resolveRelative(fromPath, names, known)
	end
	local isTool = string.sub(fromPath, 1, #TOOLS_PREFIX) == TOOLS_PREFIX
	return found, if not found and isTool then "tools" else nil
end

-- Maps a require to a repository path. Returns the path; or nil and the name of the outside code
-- it reaches (`Packages`, `DevPackages`, `Vendor`, `@lune` or `tools`), which is not a file to
-- check; or nil and nil when it names no file that the checks can follow.
function Requires.resolve(
	fromPath: string,
	site: RequireSite,
	known: { [string]: boolean }
): (string?, string?)
	if site.kind == "dynamic" then
		return nil, nil
	elseif site.kind == "string" then
		return resolveString(fromPath, site.target, known)
	end
	local names = string.split(site.target, ".")
	if names[1] == "script" then
		return resolveRelative(fromPath, names, known), nil
	end
	for index, name in names do
		local mount = MOUNTS[name]
		if mount == false then
			return nil, name
		elseif mount then
			local rest = table.concat(names, "/", index + 1)
			return findModule(if rest == "" then mount else `{mount}/{rest}`, known), nil
		end
	end
	return nil, nil
end

return Requires
