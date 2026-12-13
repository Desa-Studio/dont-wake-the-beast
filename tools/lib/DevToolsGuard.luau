--!strict
-- The dev-tools rule: the development shortcuts of Services/DevTools exist in one universe, the
-- test one of docs/entorno.md, and that universe is never the one players join.
local Checks = require("./Checks")
local Publish = require("./Publish")

type Violation = Checks.Violation

local DevToolsGuard = {}

local RULE = "dev-tools"
local FIELD = "TestUniverseId"

local function violation(path: string, line: number, message: string): Violation
	return { path = path, line = line, rule = RULE, message = message, severity = "error" }
end

-- Returns the universe the config names and the line that names it.
local function universeOf(configText: string): (string?, number)
	for line, content in string.split(configText, "\n") do
		local id = string.match(content, `{FIELD}%s*=%s*(%d+)`)
		if id then
			return id, line
		end
	end
	return nil, 1
end

-- Returns what is wrong with the universe of the shortcuts: `configText` is the config at `path`
-- and `doc` the text of the environment document.
function DevToolsGuard.check(path: string, configText: string, doc: string): { Violation }
	local id, line = universeOf(configText)
	if id == nil then
		return { violation(path, line, `{FIELD} is missing: the shortcuts need their one universe`) }
	end
	local staging = Publish.targetOf(doc, "staging")
	if staging == nil or staging.universeId ~= id then
		local expected = if staging then staging.universeId else "none yet"
		return {
			violation(
				path,
				line,
				`{FIELD} must be the test universe of docs/entorno.md ({expected})`
			),
		}
	end
	local production = Publish.targetOf(doc, "production")
	if production and production.universeId == id then
		return {
			violation(
				path,
				line,
				`the production universe is {id} too: players would get the shortcuts`
			),
		}
	end
	return {}
end

return DevToolsGuard
