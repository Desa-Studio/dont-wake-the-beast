--!strict
-- The settings of the game for tools/launch, and how far it is from its players.
local LaunchCalls = require("./LaunchCalls")
local LaunchIo = require("./LaunchIo")

type World = LaunchIo.World
type Json = LaunchIo.Json

local LaunchSettings = {}

-- Returns the wanted fields Roblox does not have like that, and their names.
local function differences(wanted: Json, current: Json): (Json, string)
	local changes: Json, names = {}, {}
	for name, value in wanted do
		-- A switch Roblox does not mention is off.
		local now = if type(value) == "boolean" then current[name] == true else current[name]
		if now ~= value then
			changes[name] = value
			table.insert(names, name)
		end
	end
	table.sort(names)
	return changes, table.concat(names, ", ")
end

function LaunchSettings.settings(world: World)
	local target = world.target
	local place, placeNames = differences(
		LaunchCalls.placeSettings(world.plan),
		LaunchIo.call(world, LaunchCalls.place(target))
	)
	if placeNames ~= "" then
		LaunchIo.act(world, `set {placeNames} of the place`, function()
			LaunchIo.call(world, LaunchCalls.updatePlace(target, place))
		end)
	end
	local universe, universeNames = differences(
		LaunchCalls.universeSettings(),
		LaunchIo.call(world, LaunchCalls.universe(target))
	)
	if universeNames ~= "" then
		LaunchIo.act(world, `set {universeNames} of the game`, function()
			LaunchIo.call(world, LaunchCalls.updateUniverse(target, universe))
		end)
	end
	if placeNames == "" and universeNames == "" then
		world.say("  the settings are right")
	end
end

-- Says how far the game is from the players under 16. Only for information: a key without that
-- permission is not a problem.
function LaunchSettings.reach(world: World)
	local answer = LaunchIo.try(world, LaunchCalls.reach(world.target))
	if answer == nil then
		return
	end
	local players, fee = answer.highlyEngagedPlayers, answer.refundablePublishingFee
	world.say(`reach: {answer.universeAudienceReach}`)
	if type(players) == "table" then
		world.say(`  very active players: {players.engagedPlayersCount} of 100 ({players.status})`)
	end
	if type(fee) == "table" then
		world.say(`  the fee of {fee.amount} Robux: {fee.status}`)
	end
end

return LaunchSettings
