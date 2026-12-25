--!strict
-- ShopIds: which id of Roblox a row of Config/Shop has in each game. A product or a pass only sells in the
-- universe it was created in, so each row carries one for the test game and one for the real one.
local DevTools = require(script.Parent.Parent.Config.DevTools)

type Row = { read TestId: number, read LiveId: number }

local ShopIds = {}

-- The universe of a place that was never published, such as a file open in Studio.
local UNPUBLISHED = 0

-- Returns the id of `row` in the universe `gameId`, 0 when it is not for sale there. In a place that was never
-- published nothing is: every purchase there is a trial one (decision D93), with all its modes.
function ShopIds.of(row: Row, gameId: number): number
	if gameId == UNPUBLISHED then
		return 0
	end
	return if gameId == DevTools.TestUniverseId then row.TestId else row.LiveId
end

return ShopIds
