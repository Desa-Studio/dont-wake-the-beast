--!strict
-- Sizes: how each size of a beast is called: `Name` goes before the name of the beast, and `Tag` is
-- what its sticker says. A normal one has neither.
local Beast = require(script.Parent.Parent.Parent.Types.Beast)

export type SizeCopy = { read Name: string, read Tag: string }

local Sizes: { [Beast.Size]: SizeCopy } = {
	Large = table.freeze({ Name = "Big", Tag = "BIG" }),
	Small = table.freeze({ Name = "Tiny", Tag = "TINY" }),
}
table.freeze(Sizes)

return Sizes
