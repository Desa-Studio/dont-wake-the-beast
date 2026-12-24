--!strict
-- GiantTrial: the shortcut that wakes up a giant of the map now (spec 007, G1), each time the one after the
-- last, so that all six are seen without waiting three hours.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.DevTools)
local Giant = require(ReplicatedStorage.Shared.Config.Giant)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local Stage = require(script.Parent.Stage)

local GiantTrial = {}

-- The prompt of the shortcut. `ready` gives the session of a player who may use it. It fails with "none"
-- while one wakes up already.
function GiantTrial.prompt(
	ctx: Context.ServerContext,
	ready: (player: Player) -> Result.Result<Context.Session>
): Stage.Prompt
	local turn = 0
	return {
		text = Config.GiantPromptText,
		keyboard = Config.GiantPromptKey,
		use = function(player: Player): Result.Result<string>
			local found = ready(player)
			if not found.ok then
				return found
			end
			local name = ctx.Giant.wakeNow(Giant.Order[turn % #Giant.Order + 1])
			if name == nil then
				return Result.fail("none")
			end
			turn += 1
			return Result.ok(name)
		end,
	}
end

return GiantTrial
