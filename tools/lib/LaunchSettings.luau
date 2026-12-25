--!strict
-- The settings of the game for tools/launch, and how far it is from its players.
local LaunchCalls = require("./LaunchCalls")
local LaunchHttp = require("./LaunchHttp")
local LaunchIo = require("./LaunchIo")
local LaunchPlan = require("./LaunchPlan")

type World = LaunchIo.World
type Json = LaunchIo.Json

local LaunchSettings = {}

-- Returns the wanted fields Roblox does not have like that, and their names.
local function differences(wanted: Json, current: Json): (Json, string)
	local changes: Json, names = {}, {}
	for name, value in wanted do
		-- A switch Roblox does not mention is off.
		local now = if type(value) == "boolean" then current[name] == true else current[name]
		if not LaunchIo.isSame(now, value) then
			changes[name] = value
			table.insert(names, name)
		end
	end
	table.sort(names)
	return changes, table.concat(names, ", ")
end

-- Reads the place or the game, which always say which one they are.
local function resource(world: World, request: LaunchHttp.Request): Json
	local answer = LaunchIo.call(world, request)
	if type(answer.path) ~= "string" then
		error("Roblox answered without the settings; nothing was changed, run it again later", 0)
	end
	return answer
end

function LaunchSettings.settings(world: World)
	local target = world.target
	local place, placeNames = differences(
		LaunchCalls.placeSettings(world.plan, target),
		resource(world, LaunchCalls.place(target))
	)
	if placeNames ~= "" then
		LaunchIo.act(world, `set {placeNames} of the place`, function()
			LaunchIo.call(world, LaunchCalls.updatePlace(target, place))
		end)
	end
	local universe, universeNames =
		differences(LaunchCalls.universeSettings(), resource(world, LaunchCalls.universe(target)))
	if universeNames ~= "" then
		LaunchIo.act(world, `set {universeNames} of the game`, function()
			LaunchIo.call(world, LaunchCalls.updateUniverse(target, universe))
		end)
	end
	if placeNames == "" and universeNames == "" then
		world.say("  the settings are right")
	end
end

-- Reads settings that Roblox answers with a 404 while nobody has written them.
local function entriesOf(world: World, request: LaunchHttp.Request): Json
	local answer, problem, refusal = LaunchIo.try(world, request)
	if answer then
		return LaunchIo.object(answer, "entries")
	elseif refusal and refusal.statusCode == 404 then
		return {}
	end
	return error(problem, 0)
end

local function templateOf(store: LaunchPlan.Store): Json
	return {
		key_template = {
			data_store_type = if store.isOrdered then "ORDERED" else "STANDARD",
			data_store_name = store.name,
			key_pattern = store.pattern,
			scope_pattern = "global",
		},
	}
end

local function hasTemplate(templates: { Json }, store: LaunchPlan.Store): boolean
	for _, one in templates do
		local key = LaunchIo.object(one, "key_template")
		local isStore = key.data_store_name == store.name and key.key_pattern == store.pattern
		local scope = key.scope_pattern or "global"
		if isStore and (scope == "global" or scope == "") then
			return true
		end
	end
	return false
end

-- Tells Roblox which keys to delete when a player asks to be forgotten. It adds to what there is.
function LaunchSettings.forget(world: World)
	local target = world.target
	local published = entriesOf(world, LaunchCalls.dataConfig(target))
	local templates = table.clone(LaunchIo.list(published, "user_data_templates"))
	local names = {}
	for _, store in world.plan.stores do
		if not hasTemplate(templates, store) then
			table.insert(templates, templateOf(store))
			table.insert(names, store.name)
		end
	end
	if #names == 0 then
		world.say("  what to delete when a player asks is right")
		return
	elseif next(entriesOf(world, LaunchCalls.dataDraft(target))) ~= nil then
		error(
			"somebody left changes of the data stores without publishing: publish or discard them",
			0
		)
	end
	LaunchIo.act(world, `delete {table.concat(names, " and ")} when a player asks`, function()
		local draft = LaunchIo.call(world, LaunchCalls.draftTemplates(target, templates))
		if type(draft.draftHash) ~= "string" then
			error(
				"Roblox did not name the draft of the data stores: look at it in the dashboard",
				0
			)
		end
		LaunchIo.call(world, LaunchCalls.publishTemplates(target, draft.draftHash))
	end)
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
