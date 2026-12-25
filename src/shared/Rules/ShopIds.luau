--!strict
-- ShopIds: which id of Roblox a row of Config/Shop has in each game. A product or a pass only sells in the
-- universe it was created in, so each row carries one for the test game and one for the real one.
local DevTools = require(script.Parent.Parent.Config.DevTools)

type Row = { read TestId: number, read LiveId: number }

local ShopIds = {}

-- Returns the id of `row` in the universe `gameId`, 0 when it is not for sale there. A place that was never
-- published, such as a file open in Studio, has universe 0 and counts as the test game.
function ShopIds.of(row: Row, gameId: number): number
	return if gameId == DevTools.TestUniverseId or gameId == 0 then row.TestId else row.LiveId
end

return ShopIds
