--!strict
-- Layouts of the panels: each of their states on four devices, as those of the HUD (LayoutRun).
-- LayoutsPanelsMore.spec has the other half.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LayoutRun = require(ReplicatedStorage.Tests.client.LayoutRun)
local ScreenStates = require(ReplicatedStorage.Tests.client.ScreenStates)

LayoutRun.of("Layouts of the panels, the first half", LayoutRun.half(ScreenStates.panels, "first"))
