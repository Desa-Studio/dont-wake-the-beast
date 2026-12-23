--!strict
-- Refusal: the words the player reads when the server refuses something, from Config/Copy. A code
-- without words of its own still says something, so a button never goes back in silence.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)

local FAILED = "Something went wrong. Try again."
local COMMON = Copy.Refusals.Common

local Refusal = {}

-- The words for the refusal `code` of what `group` of Copy.Refusals asks for.
function Refusal.text(group: string, code: string): string
	local texts = Copy.Refusals[group]
	return if texts and texts[code] then texts[code] else COMMON[code] or FAILED
end

return Refusal
