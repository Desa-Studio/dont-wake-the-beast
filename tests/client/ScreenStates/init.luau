--!strict
-- ScreenStates: every state of every screen that Layouts checks on each device: "Hud.Carrying",
-- "Pen.Empty"… Each file is of the task that fills it, so that two tasks never write the same one.
local Collection = require(script.Collection)
local Gifts = require(script.Gifts)
local Hud = require(script.Hud)
local HudHelp = require(script.HudHelp)
local HudMoments = require(script.HudMoments)
local Panels = require(script.Panels)
local Peddler = require(script.Peddler)
local Settings = require(script.Settings)
local Shop = require(script.Shop)
local Steps = require(script.Steps)
local Together = require(script.Together)

export type State = Steps.State

-- The states of `parts`, one after another.
local function joined(parts: { { State } }): { State }
	local states: { State } = {}
	for _, part in parts do
		table.move(part, 1, #part, #states + 1, states)
	end
	return table.freeze(states)
end

return table.freeze({
	-- Those of the HUD and those of the panels over it.
	hud = joined({ Hud, HudMoments, HudHelp, Together }),
	panels = joined({ Panels, Collection, Settings, Shop, Gifts, Peddler }),
})
