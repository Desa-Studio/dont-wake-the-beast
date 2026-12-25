--!strict
-- The calls of tools/launch about the page of the game: its languages, its texts and its pictures.
local net = require("@lune/net")
local serde = require("@lune/serde")

local LaunchCalls = require("./LaunchCalls")
local LaunchHttp = require("./LaunchHttp")
local LaunchPlan = require("./LaunchPlan")

type Json = LaunchHttp.Json
type Request = LaunchHttp.Request
type Field = LaunchHttp.Field
type Target = LaunchCalls.Target

local LaunchPageCalls = {}

local API = LaunchHttp.API
local LOCALIZATION = "https://gameinternationalization.roblox.com/v1"
local MANAGE = "legacy-universe:manage"

function LaunchPageCalls.languages(target: Target): Request
	local url = `{LOCALIZATION}/supported-languages/games/{target.universeId}`
	return LaunchHttp.get(url, "universe.localization:read")
end

function LaunchPageCalls.addLanguages(target: Target, codes: { string }): Request
	local added = {}
	for _, code in codes do
		table.insert(added, { languageCodeType = "Language", languageCode = code, delete = false })
	end
	local path = "legacy-game-internationalization/v1/supported-languages/games"
	return LaunchHttp.json("PATCH", `{API}/{path}/{target.universeId}`, added, MANAGE)
end

function LaunchPageCalls.words(target: Target): Request
	local url = `{LOCALIZATION}/name-description/games/{target.universeId}`
	return LaunchHttp.get(url, "universe.localization:read")
end

function LaunchPageCalls.setWords(target: Target, words: { LaunchPlan.Words }): Request
	local data = {}
	for _, one in words do
		table.insert(data, {
			languageCode = one.language,
			name = one.name,
			description = one.description,
		})
	end
	local path = "legacy-game-internationalization/v1/name-description/games"
	return LaunchHttp.json("PATCH", `{API}/{path}/{target.universeId}`, { data = data }, MANAGE)
end

local TEXTS = `{API}/legacy-localization-tables/v1`

-- Gives the table of texts of the game; Roblox makes it when there is none.
function LaunchPageCalls.textTable(target: Target): Request
	local url = `{TEXTS}/autolocalization/games/{target.universeId}/autolocalizationtable`
	return LaunchHttp.json("POST", url, {}, MANAGE)
end

function LaunchPageCalls.useTable(target: Target): Request
	local url = `{TEXTS}/autolocalization/games/{target.universeId}/settings`
	return LaunchHttp.json("PATCH", url, { shouldUseLocalizationTable = true }, MANAGE)
end

function LaunchPageCalls.textLimits(): Request
	return LaunchHttp.get(`{TEXTS}/localization-table/limits`, MANAGE)
end

function LaunchPageCalls.texts(target: Target, tableId: string, cursor: string?): Request
	local page = if cursor then `&cursor={net.urlEncode(cursor)}` else ""
	local url =
		`{TEXTS}/localization-table/tables/{tableId}/entries?gameId={target.universeId}{page}`
	return LaunchHttp.get(url, MANAGE)
end

function LaunchPageCalls.setTexts(
	target: Target,
	tableId: string,
	entries: { LaunchPlan.Entry }
): Request
	local sent = {}
	for _, entry in entries do
		local translations = {}
		for _, language in LaunchPlan.LANGUAGES do
			local text = entry.texts[language.code]
			table.insert(translations, { locale = language.code, translationText = text })
		end
		table.insert(sent, {
			identifier = { key = entry.key, context = entry.context, source = entry.source },
			metadata = { example = entry.example },
			translations = translations,
		})
	end
	local url = `{TEXTS}/localization-table/tables/{tableId}?gameId={target.universeId}`
	return LaunchHttp.json("PATCH", url, { entries = sent }, MANAGE)
end

local ASSETS = `{API}/assets/v1`

function LaunchPageCalls.uploadImage(target: Target, path: string, picture: string): Request
	local file = string.match(path, "[^/]+$") or path
	local request = serde.encode("json", {
		assetType = "Image",
		displayName = file,
		description = "Picture of the page of the game",
		creationContext = {
			creator = { groupId = target.groupId },
			-- The page only takes pictures anybody may use.
			assetPrivacy = "OpenUse",
			expectedPrice = 0,
		},
	})
	return LaunchHttp.form("POST", `{ASSETS}/assets`, {
		{ name = "request", value = request },
		{ name = "fileContent", value = picture, file = file },
	}, "asset:write")
end

function LaunchPageCalls.operation(path: string): Request
	return LaunchHttp.get(`{ASSETS}/{path}`, "asset:write")
end

function LaunchPageCalls.placeArt(target: Target): Request
	return LaunchHttp.get(`{ASSETS}/assets/{target.placeId}?readMask=icon%2Cpreviews`, "asset:read")
end

-- Puts the icon, the whole list of thumbnails or both.
function LaunchPageCalls.setPlaceArt(target: Target, changes: Json): Request
	local names = {}
	for name in changes do
		table.insert(names, name)
	end
	table.sort(names)
	local request = table.clone(changes)
	request.assetId = target.placeId
	return LaunchHttp.form(
		"PATCH",
		`{ASSETS}/assets/{target.placeId}?updateMask={table.concat(names, "%2C")}`,
		{ { name = "request", value = serde.encode("json", request) } },
		"asset:write"
	)
end

local function homeUrl(target: Target): string
	return `{API}/thumbnail-personalization-api/v1/universes/{target.universeId}`
end

function LaunchPageCalls.uploadHome(target: Target, path: string, picture: string): Request
	local file = string.match(path, "[^/]+$") or path
	local fields: { Field } = { { name = "files", value = picture, file = file } }
	return LaunchHttp.form(
		"POST",
		`{homeUrl(target)}/thumbnails/uploads`,
		fields,
		"universe.thumbnail:write"
	)
end

function LaunchPageCalls.homeUpload(target: Target, operation: string): Request
	local url =
		`{homeUrl(target)}/thumbnails/uploads/status?operationIds={net.urlEncode(operation)}`
	return LaunchHttp.get(url, "universe.thumbnail:read")
end

function LaunchPageCalls.activeHome(target: Target): Request
	return LaunchHttp.get(
		`{homeUrl(target)}/personalization?status=Active`,
		"universe.thumbnail:read"
	)
end

function LaunchPageCalls.setHome(target: Target, ids: { string }): Request
	local url = `{homeUrl(target)}/personalization/create`
	return LaunchHttp.json("POST", url, { homepageThumbnailIds = ids }, "universe.thumbnail:write")
end

return LaunchPageCalls
