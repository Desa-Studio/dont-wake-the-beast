--!strict
-- Layouts of the panels: each of their states on four devices, as those of the HUD (LayoutRun).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LayoutRun = require(ReplicatedStorage.Tests.client.LayoutRun)
local ScreenStates = require(ReplicatedStorage.Tests.client.ScreenStates)

LayoutRun.of("Layouts of the panels", ScreenStates.panels)
