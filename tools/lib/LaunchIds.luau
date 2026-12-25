--!strict
-- The ids of Roblox in the text of Config/Shop and Config/Badges, for tools/launch.
local ReleaseGuard = require("./ReleaseGuard")

export type Kind = "pass" | "product" | "badge"
type Environment = ReleaseGuard.Environment

local LaunchIds = {}

-- Matches the row of `key`: what goes before its id in that game, the id and the comma. The badges only
-- exist in the real game and have one.
local function rowOf(kind: Kind, environment: Environment, key: string): string
	if kind == "badge" then
		return `(\n\t{key} = )(%d+)(,)`
	end
	local field = if environment == "production" then "LiveId" else "TestId"
	return `(\n\t{key} = table%.freeze%(%\{[^}]-\n\t\t{field} = )(%d+)(,)`
end

-- Returns the id that the source of Config/Shop or Config/Badges has for `key` in that game, or nil
-- without one.
function LaunchIds.idIn(kind: Kind, environment: Environment, source: string, key: string): number?
	local _, id = string.match(source, rowOf(kind, environment, key))
	local number = tonumber(id)
	return if number ~= 0 then number else nil
end

-- Returns that source with another id in the row of `key`, or nil when it has no such row.
function LaunchIds.withId(
	kind: Kind,
	environment: Environment,
	source: string,
	key: string,
	id: number
): string?
	local written, count = string.gsub(source, rowOf(kind, environment, key), `%1{id}%3`)
	return if count == 1 then written else nil
end

return LaunchIds
