--!strict
-- The second half of the states of LayoutsPanels.spec: see there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LayoutRun = require(ReplicatedStorage.Tests.client.LayoutRun)
local ScreenStates = require(ReplicatedStorage.Tests.client.ScreenStates)

LayoutRun.of(
	"Layouts of the panels, the second half",
	LayoutRun.half(ScreenStates.panels, "second")
)
