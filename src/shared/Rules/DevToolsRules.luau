--!strict
-- DevToolsRules: where the development shortcuts exist and what their board says.
local Config = require(script.Parent.Parent.Config.DevTools)

export type BoardEntry = { read name: string, read beasts: number }

local DevToolsRules = {}

local EMPTY_BOARD = "No profiles loaded"

-- Whether a server of the universe `gameId` has the development shortcuts: every Studio session
-- does, and of the published servers only those of the test universe.
function DevToolsRules.isEnabled(gameId: number, isStudio: boolean): boolean
	return isStudio or gameId == Config.TestUniverseId
end

-- The text of the board: one line per loaded profile, ordered by the player's name.
function DevToolsRules.boardText(entries: { BoardEntry }): string
	if #entries == 0 then
		return EMPTY_BOARD
	end
	local sorted = table.clone(entries)
	table.sort(sorted, function(first: BoardEntry, second: BoardEntry): boolean
		return first.name < second.name
	end)
	local lines = {}
	for _, entry in sorted do
		local noun = if entry.beasts == 1 then "beast" else "beasts"
		table.insert(lines, `{entry.name}: {entry.beasts} {noun}`)
	end
	return table.concat(lines, "\n")
end

return DevToolsRules
