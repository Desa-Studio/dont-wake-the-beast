--!strict
-- A Roblox that lives in memory, for the cases of tools/launch: it answers the calls of
-- lib/LaunchCalls, keeps what they create and writes down every call that would change something.
local serde = require("@lune/serde")

local LaunchHttp = require("../lib/LaunchHttp")

type Request = LaunchHttp.Request
type Response = LaunchHttp.Response
-- Reason: JSON of a double; the cases read the fields they put there.
type Json = { [string]: any }

export type Fake = {
	send: (Request) -> Response,
	-- `METHOD url` of each call that is not a GET, in order.
	writes: { string },
	requests: { Request },
	passes: { Json },
	products: { Json },
	badges: { Json },
	place: Json,
	universe: Json,
	languages: { string },
	words: { [string]: Json },
	entries: { Json },
	usesTable: boolean,
	placeArt: Json,
	homepage: { Json },
	active: { string }?,
	-- The date of its clock, and the badge attempts it has seen.
	today: string,
	attempts: { [string]: boolean },
	-- What the data stores forget: what is published and what waits.
	config: Json?,
	draft: Json?,
	-- An upload that does not end, and why it does not take the pictures of the page.
	isStuck: boolean,
	artProblem: string?,
	-- Passes and products it has and does not list yet.
	hidden: { [string]: boolean },
	-- The next call whose url contains the key fails with this answer.
	refuse: { [string]: Response },
}

local FakeRoblox = {}

local function answer(body: Json): Response
	return { ok = true, statusCode = 200, body = serde.encode("json", body) }
end

-- Reads the text fields of a multipart body; a file field gives its bytes.
function FakeRoblox.fields(body: string): { [string]: string }
	local boundary = assert(string.match(body, "^(%-%-[%w%-]+)\r\n"), "a multipart body")
	local found: { [string]: string } = {}
	for _, part in string.split(body, boundary .. "\r\n") do
		local head, value = string.match(part, "^(.-)\r\n\r\n(.*)$")
		local name = head and string.match(head, 'name="([^"]+)"')
		if name and value then
			local closing = string.find(value, `\r\n{boundary}--`, 1, true)
			found[name] = if closing
				then string.sub(value, 1, closing - 1)
				else string.gsub(value, "\r\n$", "")
		end
	end
	return found
end

local function decode(body: string?): any
	return serde.decode("json", body or "{}")
end

local nextId = 1000

local function newId(): number
	nextId += 1
	return nextId
end

-- One page with everything, or two pages when there are more than two things, as a long list has.
local function page(list: { Json }, field: string, url: string): Response
	local isSecond = string.find(url, "pageToken=two", 1, true) ~= nil
	if #list <= 2 then
		return answer({ [field] = list, nextPageToken = "" })
	elseif isSecond then
		return answer({ [field] = table.move(list, 3, #list, 1, {}), nextPageToken = "" })
	end
	return answer({ [field] = { list[1], list[2] }, nextPageToken = "two" })
end

local function goods(
	fake: Fake,
	list: { Json },
	field: string,
	idField: string,
	request: Request
): Response
	if request.method == "GET" then
		local shown = {}
		for _, one in list do
			if not fake.hidden[one.name] then
				table.insert(shown, one)
			end
		end
		return page(shown, field, request.url)
	end
	local sent = FakeRoblox.fields(request.body or "")
	local id = tonumber(string.match(request.url, "/(%d+)$"))
	local item: Json = {}
	if request.method == "PATCH" then
		for _, one in list do
			if one[idField] == id then
				item = one
			end
		end
	else
		item = { [idField] = newId() }
		table.insert(list, item)
	end
	item.name = sent.name or item.name
	item.description = sent.description or item.description
	item.isForSale = if sent.isForSale then sent.isForSale == "true" else item.isForSale
	item.isManagedPricingEnabled = if sent.isManagedPricingEnabled
		then sent.isManagedPricingEnabled == "true"
		else item.isManagedPricingEnabled
	item.priceInformation = if sent.price
		then { defaultPriceInRobux = tonumber(sent.price) }
		else item.priceInformation
	return answer(item)
end

local function refusal(code: number): Response
	local body = serde.encode("json", { errors = { { code = code, message = "refused" } } })
	return { ok = false, statusCode = 400, body = body }
end

-- Five a day are free, the sixth costs, and an attempt is good for one badge only.
local function badges(fake: Fake, request: Request): Response
	if request.method == "GET" then
		return answer({ data = fake.badges })
	end
	local sent = FakeRoblox.fields(request.body or "")
	local today = 0
	for _, one in fake.badges do
		today += if string.sub(one.created, 1, 10) == fake.today then 1 else 0
	end
	if today >= 5 and sent.expectedCost ~= "100" then
		return refusal(18)
	elseif fake.attempts[sent.idempotencyKey] then
		return refusal(31)
	end
	fake.attempts[sent.idempotencyKey] = true
	local badge = {
		id = newId(),
		name = sent.name,
		description = sent.description,
		enabled = sent.isActive == "true",
		created = `{fake.today}T10:00:00Z`,
	}
	table.insert(fake.badges, badge)
	return answer(badge)
end

-- Roblox may give a text back with the line breaks of Windows.
local function withBreaks(text: string?): string?
	return if text then (string.gsub(text, "\n", "\r\n")) else nil
end

local function patched(target: Json, request: Request): Response
	if request.method == "PATCH" then
		for name, value in decode(request.body) do
			target[name] = value
		end
	end
	local shown = table.clone(target)
	shown.description = withBreaks(target.description)
	return answer(shown)
end

local function languages(fake: Fake, request: Request): Response
	if request.method == "PATCH" then
		for _, one in decode(request.body) do
			table.insert(fake.languages, one.languageCode)
		end
	end
	local data = {}
	for _, code in fake.languages do
		table.insert(data, { languageCode = code, languageCodeType = "Language" })
	end
	return answer({ data = data })
end

local function words(fake: Fake, request: Request): Response
	if request.method == "PATCH" then
		for _, one in decode(request.body).data do
			fake.words[one.languageCode] = one
		end
	end
	local data = {}
	for _, one in fake.words do
		local shown = table.clone(one)
		shown.description = withBreaks(one.description)
		table.insert(data, shown)
	end
	return answer({ data = data })
end

local function texts(fake: Fake, request: Request): Response
	if string.find(request.url, "/autolocalizationtable", 1, true) then
		return answer({
			autoLocalizationTableId = "table-1",
			shouldUseLocalizationTable = fake.usesTable,
		})
	elseif string.find(request.url, "/settings", 1, true) then
		fake.usesTable = decode(request.body).shouldUseLocalizationTable
		return answer({})
	elseif string.find(request.url, "/limits", 1, true) then
		return answer({ tableOperationLimits = { maxEntriesPerUpdate = 2 } })
	elseif request.method == "GET" then
		return answer({ data = fake.entries })
	end
	local sent = decode(request.body).entries
	assert(#sent <= 2, "no more entries than the limit")
	for _, entry in sent do
		table.insert(fake.entries, entry)
	end
	return answer({ failedEntriesAndTranslations = {} })
end

local function assets(fake: Fake, request: Request): Response
	if string.find(request.url, "/operations/", 1, true) then
		if fake.isStuck then
			return answer({ done = false })
		elseif string.find(request.url, "/art-", 1, true) and fake.artProblem then
			return answer({ done = true, error = { message = fake.artProblem } })
		end
		return answer({
			done = true,
			response = { assetId = string.match(request.url, "%-(%d+)$") },
		})
	elseif request.method == "GET" then
		local shown = table.clone(fake.placeArt)
		shown.assetId = string.match(request.url, "/assets/(%d+)")
		return answer(shown)
	end
	local sent = decode(FakeRoblox.fields(request.body or "").request)
	if request.method == "POST" then
		return answer({ path = `operations/op-{newId()}` })
	end
	if not fake.artProblem then
		fake.placeArt.icon = sent.icon or fake.placeArt.icon
		fake.placeArt.previews = sent.previews or fake.placeArt.previews
	end
	return answer({ path = `operations/art-{newId()}` })
end

-- The settings of the data stores: a draft that is published.
local function configs(fake: Fake, request: Request): Response
	local missing = { ok = false, statusCode = 404, body = "{}" }
	if string.find(request.url, "/publish", 1, true) then
		assert(decode(request.body).draftHash == "hash", "publishes the draft it made")
		fake.config, fake.draft = fake.draft, nil
		return answer({ configVersion = 1 })
	elseif string.find(request.url, "/draft", 1, true) then
		if request.method == "PATCH" then
			fake.draft = decode(request.body).entries
			return answer({ draftHash = "hash" })
		end
		return if fake.draft then answer({ entries = fake.draft }) else missing
	end
	return if fake.config then answer({ entries = fake.config }) else missing
end

local function homepage(fake: Fake, request: Request): Response
	if string.find(request.url, "/uploads/status", 1, true) then
		local operation = string.match(request.url, "operationIds=([%w%-]+)") or ""
		if fake.isStuck then
			return answer({ uploadStatus = 2, uploadThumbnailStatusDict = {} })
		end
		local id = `home-{operation}`
		return answer({
			uploadStatus = 1,
			uploadThumbnailStatusDict = { [operation] = { homepageThumbnailId = id } },
		})
	elseif string.find(request.url, "/uploads", 1, true) then
		local name = string.match(request.body or "", 'filename="([^"]+)"') or ""
		return answer({ fileToOperationIdDict = { [name] = `op{newId()}` } })
	elseif string.find(request.url, "/personalization/create", 1, true) then
		fake.active = decode(request.body).homepageThumbnailIds
		return answer({})
	end
	local choices = {}
	if fake.active then
		local shown = {}
		for _, id in fake.active do
			table.insert(shown, { homepageThumbnailId = id })
		end
		table.insert(choices, { id = "config", thumbnails = shown })
	end
	return answer({ personalizedConfigs = choices })
end

local function reach(): Response
	return answer({
		universeAudienceReach = "Private",
		highlyEngagedPlayers = { status = "NotEligible", engagedPlayersCount = 12 },
		refundablePublishingFee = { status = "NotSubmitted", amount = 1000 },
		contentMaturity = { isUnrated = true },
	})
end

local function route(fake: Fake, request: Request): Response
	local url = request.url
	local function has(piece: string): boolean
		return string.find(url, piece, 1, true) ~= nil
	end
	if has("/game-passes/v1/") then
		return goods(fake, fake.passes, "gamePasses", "gamePassId", request)
	elseif has("/developer-products/v2/") then
		return goods(fake, fake.products, "developerProducts", "productId", request)
	elseif has("/badges") then
		return badges(fake, request)
	elseif has("/audience-reach") then
		return reach()
	elseif has("/cloud/v2/") then
		return patched(if has("/places/") then fake.place else fake.universe, request)
	elseif has("/supported-languages/") then
		return languages(fake, request)
	elseif has("/name-description/") then
		return words(fake, request)
	elseif has("localization-table") or has("/autolocalization/") then
		return texts(fake, request)
	elseif has("/creator-configs-public-api/") then
		return configs(fake, request)
	elseif has("/assets/v1/") then
		return assets(fake, request)
	elseif has("/thumbnail-personalization-api/") then
		return homepage(fake, request)
	end
	return { ok = false, statusCode = 404, body = `the fake does not know {url}` }
end

-- A game just created: private, with nothing in it.
function FakeRoblox.new(): Fake
	local fake: Fake
	fake = {
		writes = {},
		requests = {},
		passes = {},
		products = {},
		badges = {},
		place = {
			path = "universes/333/places/444",
			displayName = "Place1",
			description = "",
			serverSize = 50,
		},
		universe = { path = "universes/333" },
		languages = { "en" },
		words = {},
		entries = {},
		usesTable = false,
		placeArt = {},
		homepage = {},
		today = "2026-12-25",
		attempts = {},
		isStuck = false,
		hidden = {},
		refuse = {},
		send = function(request: Request): Response
			table.insert(fake.requests, request)
			for piece, response in fake.refuse do
				if string.find(`{request.method} {request.url}`, piece, 1, true) then
					fake.refuse[piece] = nil
					return response
				end
			end
			if request.method ~= "GET" then
				table.insert(fake.writes, `{request.method} {request.url}`)
			end
			return route(fake, request)
		end,
	}
	return fake
end

return FakeRoblox
