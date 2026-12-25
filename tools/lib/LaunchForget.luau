--!strict
-- Tells Roblox which data to delete when a player asks to be forgotten, for tools/launch. Those settings are
-- one list that is written whole and published from a draft: it only adds to a list it has read, and
-- only publishes a draft that holds that and nothing else.
local LaunchCalls = require("./LaunchCalls")
local LaunchHttp = require("./LaunchHttp")
local LaunchIo = require("./LaunchIo")
local LaunchPlan = require("./LaunchPlan")

type World = LaunchIo.World
type Json = LaunchIo.Json

local LaunchForget = {}

local FIELD = "user_data_templates"

-- Reads something that Roblox answers with a 404 when there is none: nil then.
local function readIfAny(world: World, request: LaunchHttp.Request): Json?
	local answer, problem, refusal = LaunchIo.try(world, request)
	if answer == nil and not (refusal and refusal.statusCode == 404) then
		error(problem, 0)
	end
	return answer
end

-- Returns the templates that are published. No settings and settings on their way are both a 404, and only
-- the history tells one from the other.
local function publishedTemplates(world: World): { Json }
	local config = readIfAny(world, LaunchCalls.dataConfig(world.target))
	if config == nil then
		local history = readIfAny(world, LaunchCalls.dataHistory(world.target))
		if history and #LaunchIo.need(history, "revisions") > 0 then
			error(
				"Roblox is still publishing the settings of the data stores: run it again later",
				0
			)
		end
		return {}
	end
	if type(config.entries) ~= "table" then
		error("Roblox answered without the settings of the data stores: run it again later", 0)
	end
	return if config.entries[FIELD] == nil then {} else LaunchIo.need(config.entries, FIELD)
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
	local wanted = templateOf(store).key_template
	for _, one in templates do
		local key = LaunchIo.object(one, "key_template")
		-- Without a scope, or with an empty one, it is the global one.
		local isGlobal = key.scope_pattern == nil
			or key.scope_pattern == ""
			or key.scope_pattern == "global"
		if
			isGlobal
			and key.data_store_type == wanted.data_store_type
			and key.data_store_name == wanted.data_store_name
			and key.key_pattern == wanted.key_pattern
		then
			return true
		end
	end
	return false
end

local function isEqual(a: any, b: any): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for key, value in a do
		if not isEqual(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end

-- Returns the hash of the draft when it holds these templates and nothing else, or nil without a draft.
-- Any other draft is of a person.
local function ownDraft(world: World, templates: { Json }): string?
	local draft = readIfAny(world, LaunchCalls.dataDraft(world.target))
	if draft == nil then
		return nil
	end
	local rules = LaunchIo.object(draft, "conditionalRules")
	local hasRules = next(LaunchIo.object(rules, "rules")) ~= nil
		or next(LaunchIo.object(rules, "rulesOrder")) ~= nil
	local count = 0
	for _ in LaunchIo.object(draft, "entries") do
		count += 1
	end
	local entry = LaunchIo.object(LaunchIo.object(draft, "entries"), FIELD)
	local isOwn = count == 1 and not hasRules and isEqual(entry.value, templates)
	if not isOwn or type(draft.draftHash) ~= "string" then
		error(
			"somebody left changes of the data stores without publishing: publish or discard them",
			0
		)
	end
	return draft.draftHash
end

function LaunchForget.forget(world: World)
	local target = world.target
	local templates = table.clone(publishedTemplates(world))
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
	end
	local hash = ownDraft(world, templates)
	LaunchIo.act(world, `delete {table.concat(names, " and ")} when a player asks`, function()
		if hash == nil then
			LaunchIo.call(world, LaunchCalls.draftTemplates(target, templates))
			-- Read back: with its hash, Roblox publishes exactly what was read here.
			hash = ownDraft(world, templates)
		end
		if hash == nil then
			error("Roblox did not keep the draft of the data stores: run it again later", 0)
		end
		LaunchIo.call(world, LaunchCalls.publishTemplates(target, hash))
	end)
end

return LaunchForget
