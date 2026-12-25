--!strict
-- Loads modules of the game that use no engine, such as src/shared/Rules, outside Roblox: `script` is a
-- stand-in that walks the folders of the repository.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
-- Reason: its type definitions do not name the values of the engine it has.
local roblox = require("@lune/roblox") :: any

local GameModules = {}

-- Reason: a stand-in for an Instance; only its path matters.
type Node = any

local PATH = "__path"
-- It only gives the types of the packages, and asks the engine for them.
local TYPES_ONLY = "src/shared/Types/Packages"

local function nodeOf(path: string): Node
	return setmetatable({ [PATH] = path }, {
		__index = function(_, name: string): Node
			if name == "Parent" then
				return nodeOf(string.match(path, "^(.*)/[^/]+$") or "")
			end
			return nodeOf(`{path}/{name}`)
		end,
	})
end

-- Returns what the module at `path` returns, `path` without its extension and from the root of the
-- repository. Every module is loaded once per call.
-- Reason: a module may return anything.
function GameModules.load(path: string): any
	local loaded: { [string]: { value: any } } = {}
	local function load(node: Node): any
		local name: string = rawget(node, PATH)
		local done = loaded[name]
		if name == TYPES_ONLY then
			return {}
		elseif done then
			return done.value
		end
		local file = if fs.isFile(`{name}.luau`) then `{name}.luau` else `{name}/init.luau`
		local chunk = luau.load(fs.readFile(file), {
			debugName = file,
			-- The values of the engine that the configuration is written with.
			environment = {
				script = node,
				require = load,
				Color3 = roblox.Color3,
				Vector3 = roblox.Vector3,
				Vector2 = roblox.Vector2,
				CFrame = roblox.CFrame,
				Enum = roblox.Enum,
			},
		})
		local value = chunk()
		loaded[name] = { value = value }
		return value
	end
	return load(nodeOf(path))
end

return GameModules
