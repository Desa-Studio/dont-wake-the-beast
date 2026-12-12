--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local SleepRules = require(Shared.Rules.SleepRules)

return { rules = SleepRules }
