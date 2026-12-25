--!strict
-- Copy: every text the player reads, short and in US English. Each file is a part of it, owned by
-- one task at a time, so that two tasks never write the same one.
local Collection = require(script.Collection)
local Companions = require(script.Companions)
local Dreams = require(script.Dreams)
local Giant = require(script.Giant)
local Goals = require(script.Goals)
local GoldenHour = require(script.GoldenHour)
local Home = require(script.Home)
local Hud = require(script.Hud)
local Night = require(script.Night)
local Panels = require(script.Panels)
local Peddler = require(script.Peddler)
local Plots = require(script.Plots)
local Refusals = require(script.Refusals)
local Rewards = require(script.Rewards)
local Settings = require(script.Settings)
local Sizes = require(script.Sizes)
local Trip = require(script.Trip)
local Wonders = require(script.Wonders)

return table.freeze({
	Collection = Collection,
	Companions = Companions,
	Dreams = Dreams,
	Goals = Goals,
	GoldenHour = GoldenHour,
	Home = Home,
	Hud = Hud,
	Giant = Giant,
	Night = Night,
	Panels = Panels,
	Peddler = Peddler,
	Plots = Plots,
	Refusals = Refusals,
	Rewards = Rewards,
	Settings = Settings,
	Sizes = Sizes,
	Trip = Trip,
	Wonders = Wonders,
})
