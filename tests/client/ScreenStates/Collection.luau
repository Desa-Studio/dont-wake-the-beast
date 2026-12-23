--!strict
-- Collection: the states of the collection panel that Layouts checks. R001-T094 fills it.
local Steps = require(script.Parent.Steps)

local COLLECTION: { Steps.State } = {
	{ name = "Index.Window", seed = function() end, panel = "Index" },
}
table.freeze(COLLECTION)

return COLLECTION
