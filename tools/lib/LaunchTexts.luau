--!strict
-- The languages of the game, its name in each one and the table of texts, for tools/launch. Only what
-- differs is sent.
local LaunchIo = require("./LaunchIo")
local LaunchPageCalls = require("./LaunchPageCalls")
local LaunchPlan = require("./LaunchPlan")
local LaunchRecord = require("./LaunchRecord")

type World = LaunchIo.World
type Json = LaunchIo.Json

local LaunchTexts = {}

-- Adds the languages and then, in the real game, their names and descriptions, which Roblox only takes in
-- that order.
function LaunchTexts.languages(world: World)
	local has: { [string]: boolean } = {}
	for _, one in
		LaunchIo.need(LaunchIo.call(world, LaunchPageCalls.languages(world.target)), "data")
	do
		has[one.languageCode] = true
	end
	local missing = {}
	for _, language in LaunchPlan.LANGUAGES do
		if not has[language.code] then
			table.insert(missing, language.code)
		end
	end
	if #missing > 0 then
		LaunchIo.act(world, `add the languages {table.concat(missing, ", ")}`, function()
			LaunchIo.call(world, LaunchPageCalls.addLanguages(world.target, missing))
		end)
	end

	if world.target.environment == "staging" then
		world.say("  the test game keeps its names")
		return
	end
	local current: { [string]: Json } = {}
	for _, one in LaunchIo.need(LaunchIo.call(world, LaunchPageCalls.words(world.target)), "data") do
		current[one.languageCode] = one
	end
	local changed: { LaunchPlan.Words } = {}
	for _, words in world.plan.words do
		local one = current[words.language]
		if
			one == nil
			or not LaunchIo.isSame(one.name, words.name)
			or not LaunchIo.isSame(one.description, words.description)
		then
			table.insert(changed, words)
			world.say(`  {words.language}: {words.name}`)
		end
	end
	if #changed == 0 then
		world.say("  the names and descriptions are right")
		return
	end
	LaunchIo.act(world, `set {#changed} names and descriptions`, function()
		local answer = LaunchIo.call(world, LaunchPageCalls.setWords(world.target, changed))
		for _, failed in LaunchIo.list(answer, "failedOperations") do
			error(`Roblox refused the words in {failed.languageCode}: code {failed.errorCode}`, 0)
		end
	end)
end

local function nameOf(key: string, context: string, source: string): string
	return table.concat({ key, context, source }, "\0")
end

-- Returns the entries whose translations Roblox does not have as they are here.
local function changedTexts(world: World, tableId: string): { LaunchPlan.Entry }
	local current: { [string]: { [string]: string } } = {}
	local cursor: string? = nil
	repeat
		local answer = LaunchIo.call(world, LaunchPageCalls.texts(world.target, tableId, cursor))
		for _, one in LaunchIo.need(answer, "data") do
			local texts: { [string]: string } = {}
			for _, translation in LaunchIo.list(one, "translations") do
				-- `es-es` and `es` are the same language here.
				local language = string.match(tostring(translation.locale), "^%a+") or ""
				if texts[language] == nil or translation.locale == language then
					texts[language] = translation.translationText
				end
			end
			local id = LaunchIo.object(one, "identifier")
			current[nameOf(id.key or "", id.context or "", id.source or "")] = texts
		end
		cursor = answer.nextPageCursor
	until cursor == nil or cursor == ""

	local changed: { LaunchPlan.Entry } = {}
	for _, entry in world.plan.entries do
		local texts = current[nameOf(entry.key, entry.context, entry.source)] or {}
		local isChanged = false
		for _, language in LaunchPlan.LANGUAGES do
			local now, wanted = texts[language.code], entry.texts[language.code]
			if LaunchIo.isSame(now, wanted) then
				continue
			end
			isChanged = true
			-- One that is replaced may be a correction somebody made there: it is always said.
			if now ~= nil and now ~= "" then
				world.say(`  {entry.key} ({language.code}): "{now}" -> "{wanted}"`)
			end
		end
		if isChanged then
			table.insert(changed, entry)
		end
	end
	return changed
end

local function sendTexts(world: World, tableId: string, entries: { LaunchPlan.Entry })
	local limits =
		LaunchIo.object(LaunchIo.call(world, LaunchPageCalls.textLimits()), "tableOperationLimits")
	local most = tonumber(limits.maxEntriesPerUpdate)
	local size = math.max(most or 50, 1)
	local refused = {}
	for first = 1, #entries, size do
		local part = table.move(entries, first, math.min(first + size - 1, #entries), 1, {})
		local answer = LaunchIo.call(world, LaunchPageCalls.setTexts(world.target, tableId, part))
		for _, failed in LaunchIo.list(answer, "failedEntriesAndTranslations") do
			local key = LaunchIo.object(failed, "identifier").key
			local reason = LaunchIo.object(failed, "error").errorMessage
			table.insert(refused, `{key} ({reason})`)
		end
	end
	if #refused > 0 then
		error(`Roblox refused {#refused} texts: {table.concat(refused, ", ")}`, 0)
	end
end

-- Returns the table of texts of the game and whether the game uses it. Asking Roblox makes the table when
-- there is none, so a run that only looks knows it from the one that made it.
local function tableOf(world: World): (string?, boolean)
	local record = LaunchRecord.read(world)
	if not world.mayWrite then
		return record.tables[world.target.universeId], true
	end
	local settings = LaunchIo.call(world, LaunchPageCalls.textTable(world.target))
	local tableId = settings.autoLocalizationTableId
	if type(tableId) ~= "string" then
		error("Roblox did not say which is the table of texts of the game", 0)
	end
	if record.tables[world.target.universeId] ~= tableId then
		record.tables[world.target.universeId] = tableId
		LaunchRecord.save(world, record)
	end
	return tableId, settings.shouldUseLocalizationTable == true
end

function LaunchTexts.texts(world: World)
	local tableId, isUsed = tableOf(world)
	if tableId == nil then
		world.say(
			`  would send up to {#world.plan.entries} texts: this game has had none from here`
		)
		return
	end
	local changed = changedTexts(world, tableId)
	if #changed == 0 then
		world.say("  the texts are right")
	else
		LaunchIo.act(world, `send {#changed} texts`, function()
			sendTexts(world, tableId, changed)
		end)
	end
	if not world.mayWrite then
		world.say("  whether the game uses them is only known when doing it")
	elseif not isUsed then
		LaunchIo.act(world, "turn on the use of the translated texts", function()
			LaunchIo.call(world, LaunchPageCalls.useTable(world.target))
		end)
	end
end

return LaunchTexts
