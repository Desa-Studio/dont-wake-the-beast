--!strict
-- Layouts of the HUD: each of its states on four devices (LayoutRun): every button is whole, apart from the
-- others and large enough for a finger, and every text can be read.
-- LayoutsMore.spec has the other half.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LayoutRun = require(ReplicatedStorage.Tests.client.LayoutRun)
local ScreenStates = require(ReplicatedStorage.Tests.client.ScreenStates)

LayoutRun.of("Layouts of the HUD, the first half", LayoutRun.half(ScreenStates.hud, "first"))
