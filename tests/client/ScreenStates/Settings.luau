--!strict
-- Settings: the states of the settings panel that Layouts checks. R001-T110 fills it.
local Steps = require(script.Parent.Steps)

local SETTINGS: { Steps.State } = {
	{ name = "Settings.Window", seed = function() end, panel = "Settings" },
}
table.freeze(SETTINGS)

return SETTINGS
