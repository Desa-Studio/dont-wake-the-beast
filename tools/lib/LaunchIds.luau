--!strict
-- The ids of Roblox in the text of Config/Shop and Config/Badges, for tools/launch.

export type Kind = "pass" | "product" | "badge"

local LaunchIds = {}

-- Matches the row of `key`: what goes before its id, the id and the comma.
local function rowOf(kind: Kind, key: string): string
	return if kind == "badge"
		then `(\n\t{key} = )(%d+)(,)`
		else `(\n\t{key} = table%.freeze%(%\{%s*Id = )(%d+)(,)`
end

-- Returns the id that the source of Config/Shop or Config/Badges has for `key`, or nil without one.
function LaunchIds.idIn(kind: Kind, source: string, key: string): number?
	local _, id = string.match(source, rowOf(kind, key))
	local number = tonumber(id)
	return if number ~= 0 then number else nil
end

-- Returns that source with another id in the row of `key`, or nil when it has no such row.
function LaunchIds.withId(kind: Kind, source: string, key: string, id: number): string?
	local written, count = string.gsub(source, rowOf(kind, key), `%1{id}%3`)
	return if count == 1 then written else nil
end

return LaunchIds
