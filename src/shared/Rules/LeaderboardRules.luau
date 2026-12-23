--!strict
-- LeaderboardRules: the score a Speed is worth in the lists of Roblox (decision D140). The profile
-- holds a Speed with decimals; the store and the list take whole numbers.
local Config = require(script.Parent.Parent.Config.Leaderboard)

local LeaderboardRules = {}

-- The whole number, from 0 to MaxScore, that the lists show for `speed`; 0 for what is not a finite
-- number of 0 or more.
function LeaderboardRules.score(speed: number): number
	-- NaN compares false, so it is refused too.
	if not (speed >= 0 and speed < math.huge) then
		return 0
	end
	return math.min(math.floor(speed), Config.MaxScore)
end

return LeaderboardRules
