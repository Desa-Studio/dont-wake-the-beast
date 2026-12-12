--!strict
-- Reads the repository's Luau sources for the architecture checks.
local fs = require("@lune/fs")

export type SourceFile = {
	path: string,
	source: string,
	lines: { string },
}

local Files = {}

-- Builds a SourceFile from text already in memory; `path` is relative to the repository root.
function Files.fromSource(path: string, source: string): SourceFile
	local lines = string.split(source, "\n")
	if lines[#lines] == "" then
		table.remove(lines)
	end
	for index, line in lines do
		lines[index] = (string.gsub(line, "\r$", ""))
	end
	return { path = path, source = source, lines = lines }
end

local function isExcluded(path: string, exclude: { string }): boolean
	for _, prefix in exclude do
		if string.sub(path, 1, #prefix) == prefix then
			return true
		end
	end
	return false
end

local function walk(root: string, relative: string, exclude: { string }, found: { SourceFile })
	local names = fs.readDir(`{root}/{relative}`)
	table.sort(names)
	for _, name in names do
		local path = `{relative}/{name}`
		if isExcluded(path, exclude) then
			continue
		end
		if fs.isDir(`{root}/{path}`) then
			walk(root, path, exclude, found)
		elseif string.match(name, "%.luau?$") then
			table.insert(found, Files.fromSource(path, fs.readFile(`{root}/{path}`)))
		end
	end
end

-- Collects every Luau file under `root`/`dirs`, sorted by path, skipping the `exclude` prefixes.
-- A .lua file is read too, so that it reaches the rules: the placement rule asks to rename it.
function Files.collect(root: string, dirs: { string }, exclude: { string }?): { SourceFile }
	local found: { SourceFile } = {}
	for _, dir in dirs do
		if fs.isDir(`{root}/{dir}`) then
			walk(root, dir, exclude or {}, found)
		end
	end
	return found
end

return Files
