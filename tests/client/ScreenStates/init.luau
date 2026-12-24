--!strict
-- ScreenStates: every state of every screen that Layouts checks on each device: "Hud.Carrying",
-- "Pen.Empty"… Each file is of the task that fills it, so that two tasks never write the same one.
local Collection = require(script.Collection)
local Gifts = require(script.Gifts)
local Hud = require(script.Hud)
local HudMoments = require(script.HudMoments)
local Panels = require(script.Panels)
local Settings = require(script.Settings)
local Shop = require(script.Shop)
local Steps = require(script.Steps)

export type State = Steps.State

local all: { State } = {}
for _, states in { Hud, HudMoments, Panels, Collection, Settings, Shop, Gifts } do
	for _, state in states do
		table.insert(all, state)
	end
end
table.freeze(all)

return table.freeze({ all = all })
