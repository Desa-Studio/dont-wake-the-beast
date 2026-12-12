--!strict
-- Finds require cycles between the repository's modules.
local Files = require("./Files")
local Requires = require("./Requires")

type SourceFile = Files.SourceFile
type Edge = { to: string, line: number }
type Graph = { [string]: { Edge } }

export type Cycle = { path: string, line: number, chain: string }

local Cycles = {}

local function buildGraph(files: { SourceFile }): Graph
	local known = {}
	for _, file in files do
		known[file.path] = true
	end
	local graph: Graph = {}
	for _, file in files do
		local edges = {}
		for _, site in Requires.sitesOf(file.source) do
			local target = Requires.resolve(file.path, site.target, known)
			if target then
				table.insert(edges, { to = target, line = site.line })
			end
		end
		graph[file.path] = edges
	end
	return graph
end

-- Rotates the cycle so that it starts at its alphabetically first member.
local function rotate(members: { string }): { string }
	local anchor = 1
	for index, member in members do
		if member < members[anchor] then
			anchor = index
		end
	end
	local ordered = {}
	for offset = 0, #members - 1 do
		table.insert(ordered, members[(anchor + offset - 1) % #members + 1])
	end
	return ordered
end

-- Describes the cycle that closes at `path`, the last module of `trail` requires.
local function describe(trail: { string }, path: string, graph: Graph): Cycle
	local start = table.find(trail, path) :: number
	local ordered = rotate(table.move(trail, start, #trail, 1, {}))
	local line = 1
	for _, edge in graph[ordered[1]] do
		if edge.to == (ordered[2] or ordered[1]) then
			line = edge.line
			break
		end
	end
	local chain = table.concat(ordered, " -> ") .. " -> " .. ordered[1]
	return { path = ordered[1], line = line, chain = chain }
end

-- Returns each require cycle once, anchored at the require that leaves its first member.
function Cycles.find(files: { SourceFile }): { Cycle }
	local graph = buildGraph(files)
	local found: { Cycle } = {}
	local reported: { [string]: boolean } = {}
	local state: { [string]: "open" | "done" } = {}
	local trail: { string } = {}

	local function visit(path: string)
		state[path] = "open"
		table.insert(trail, path)
		for _, edge in graph[path] or {} do
			local cycle = if state[edge.to] == "open" then describe(trail, edge.to, graph) else nil
			if cycle and not reported[cycle.chain] then
				reported[cycle.chain] = true
				table.insert(found, cycle)
			elseif state[edge.to] == nil then
				visit(edge.to)
			end
		end
		table.remove(trail)
		state[path] = "done"
	end

	for _, file in files do
		if state[file.path] == nil then
			visit(file.path)
		end
	end
	return found
end

return Cycles
