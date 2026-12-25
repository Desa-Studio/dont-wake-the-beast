--!strict
-- What tools/launch puts in Roblox, read from what the user approved: the prices of docs/precios.md,
-- the badges of docs/insignias.md, the page of docs/pagina.md and the table of texts. It compares
-- them with the configuration of the game and names each difference. No network and no files here.
local Csv = require("./Csv")

export type Good = {
	kind: "pass" | "product",
	key: string,
	name: string,
	text: string,
	robux: number,
	icon: string,
}
export type Badge = { key: string, name: string, text: string, icon: string }
-- The name and the description of the game in a language that is not English.
export type Words = { language: string, name: string, description: string }
export type Entry = {
	key: string,
	context: string,
	example: string,
	source: string,
	-- By language.
	texts: { [string]: string },
}
-- A data store with one key per player, and how the key is written.
export type Store = { name: string, isOrdered: boolean, pattern: string }
export type Picture = { path: string, alt: string, onHome: boolean }

export type Plan = {
	name: string,
	description: string,
	seats: number,
	passes: { Good },
	products: { Good },
	badges: { Badge },
	words: { Words },
	entries: { Entry },
	icon: string,
	thumbnails: { Picture },
	stores: { Store },
}

-- A pass or a product of Config/Shop.
export type Sold = {
	read TestId: number,
	read LiveId: number,
	read DisplayName: string,
	read EffectText: string,
	read Icon: string,
	read PlannedRobux: number,
}

export type Sources = {
	-- The texts of docs/entorno.md, docs/precios.md, docs/insignias.md, docs/pagina.md and of the table of texts.
	environment: string,
	prices: string,
	badges: string,
	page: string,
	texts: string,
	-- From the configuration of the game.
	products: { [string]: Sold },
	passes: { [string]: Sold },
	badgeIds: { [string]: number },
	title: string,
	seats: number,
	exists: (path: string) -> boolean,
}

local LaunchPlan = {}

-- How many badges Roblox gives for free each day, by the clock of Greenwich.
LaunchPlan.FREE_BADGES = 5

-- The languages the game is translated to, with their title in docs/pagina.md.
LaunchPlan.LANGUAGES = table.freeze({
	{ code = "es", title = "### Español de Latinoamérica" },
	{ code = "pt", title = "### Portugués de Brasil" },
})

local ENGLISH_TITLE = "### Inglés"
local ICON = "assets/page/icon.png"
-- Roblox shows up to five on the home page: the one of the biomes, with no beast in it, stays out.
local THUMBNAILS: { Picture } = {
	{
		path = "assets/page/thumb-1.jpg",
		alt = "A player in star pajamas tiptoes past a giant sleeping beast",
		onHome = true,
	},
	{
		path = "assets/page/thumb-2.jpg",
		alt = "A player runs with a cart while the beast on it wakes up",
		onHome = true,
	},
	{
		path = "assets/page/thumb-3.jpg",
		alt = "A player finds a Legendary stag with glowing antlers",
		onHome = true,
	},
	{
		path = "assets/page/thumb-4.jpg",
		alt = "A player cheers in front of a pen full of beasts",
		onHome = true,
	},
	{
		path = "assets/page/thumb-5.jpg",
		alt = "The five biomes: Meadow, Swamp, Canyon, Frost and Volcano",
		onHome = false,
	},
	{
		path = "assets/page/thumb-6.jpg",
		alt = "A player sleeps on a pile of coins while the beasts of the pen make more",
		onHome = true,
	},
}
table.freeze(THUMBNAILS)

-- The cells of a row of a Markdown table, or nil for any other line.
local function cellsOf(line: string): { string }?
	local inside = string.match(line, "^|%s*(.-)%s*|%s*$")
	if not inside then
		return nil
	end
	return string.split(string.gsub(inside, "%s*|%s*", "|"), "|")
end

local function codeOf(cell: string?): string?
	return if cell then string.match(cell, "^`([^`]+)`$") else nil
end

-- Reads the price list: one thing per row, in its order.
local function goodsOf(sources: Sources, problems: { string }): ({ Good }, { Good })
	local passes: { Good }, products: { Good } = {}, {}
	local seen: { [string]: boolean } = {}
	for line in string.gmatch(sources.prices, "[^\r\n]+") do
		local cells = cellsOf(line) or {}
		local key, name = codeOf(cells[1]), codeOf(cells[2])
		local robux = tonumber(cells[4])
		if key == nil or name == nil or robux == nil then
			continue
		end
		local isPass = cells[3] == "Pase"
		local sold = (if isPass then sources.passes else sources.products)[key]
		if sold == nil then
			table.insert(problems, `docs/precios.md names {key}, which the game does not sell`)
			continue
		end
		seen[key] = true
		if sold.PlannedRobux ~= robux or sold.DisplayName ~= name then
			table.insert(
				problems,
				`{key} is "{name}" at {robux} Robux in docs/precios.md and "{sold.DisplayName}" at {sold.PlannedRobux} in Config/Shop`
			)
		end
		local good: Good = {
			kind = if isPass then "pass" else "product",
			key = key,
			name = sold.DisplayName,
			text = sold.EffectText,
			robux = robux,
			icon = `assets/ui/iconos/{sold.Icon}.png`,
		}
		table.insert(if isPass then passes else products, good)
	end
	for _, list in { sources.passes, sources.products } do
		for key in list do
			if not seen[key] then
				table.insert(problems, `{key} is sold in the game and is not in docs/precios.md`)
			end
		end
	end
	return passes, products
end

local function badgesOf(sources: Sources, problems: { string }): { Badge }
	local found: { Badge } = {}
	local seen: { [string]: boolean } = {}
	for line in string.gmatch(sources.badges, "[^\r\n]+") do
		local cells = cellsOf(line) or {}
		local key = codeOf(cells[2])
		if tonumber(cells[1]) == nil or key == nil then
			continue
		end
		if sources.badgeIds[key] == nil then
			table.insert(problems, `docs/insignias.md names {key}, which Config/Badges does not`)
			continue
		end
		seen[key] = true
		local badge: Badge = {
			key = key,
			name = cells[3] or "",
			text = cells[4] or "",
			icon = `assets/badges/{key}.png`,
		}
		table.insert(found, badge)
	end
	for key in sources.badgeIds do
		if not seen[key] then
			table.insert(problems, `{key} is in Config/Badges and is not in docs/insignias.md`)
		end
	end
	return found
end

-- Returns the name and the description under a title of the page: `Nombre: ...` and its block.
local function sectionOf(page: string, title: string): (string?, string?)
	local start = string.find(page, `\n{title}`, 1, true)
	if not start then
		return nil, nil
	end
	local rest = string.sub(page, start + 1)
	local nextTitle = string.find(rest, "\n##", 1, true)
	local section = if nextTitle then string.sub(rest, 1, nextTitle) else rest
	return string.match(section, "\nNombre: `([^`]+)`"), string.match(section, "```text\n(.-)\n```")
end

local function wordsOf(sources: Sources, problems: { string }): (string, { Words })
	local page = string.gsub(sources.page, "\r\n", "\n")
	local name = string.match(page, "\n## Nombre\n+%*%*`([^`]+)`%*%*")
		or string.match(page, "^## Nombre\n+%*%*`([^`]+)`%*%*")
	if name ~= sources.title then
		table.insert(problems, `the page is called "{name}" and the game "{sources.title}"`)
	end
	local _, description = sectionOf(page, ENGLISH_TITLE)
	if description == nil then
		table.insert(problems, "docs/pagina.md has no description in English")
	end
	local words: { Words } = {}
	for _, language in LaunchPlan.LANGUAGES do
		local translated, text = sectionOf(page, language.title)
		if translated == nil or text == nil then
			table.insert(problems, `docs/pagina.md has no name or description for {language.code}`)
			continue
		end
		table.insert(words, { language = language.code, name = translated, description = text })
	end
	return description or "", words
end

local function entriesOf(sources: Sources, problems: { string }): { Entry }
	local rows = Csv.rows(sources.texts)
	local column: { [string]: number } = {}
	for index, title in rows[1] or {} do
		column[title] = index
	end
	for _, title in { "Key", "Context", "Example", "Source", "es", "pt" } do
		if column[title] == nil then
			table.insert(problems, `the table of texts has no column {title}`)
			return {}
		end
	end
	local entries: { Entry } = {}
	for index = 2, #rows do
		local row = rows[index]
		local texts: { [string]: string } = {}
		for _, language in LaunchPlan.LANGUAGES do
			texts[language.code] = row[column[language.code]]
		end
		table.insert(entries, {
			key = row[column.Key],
			context = row[column.Context],
			example = row[column.Example],
			source = row[column.Source],
			texts = texts,
		})
	end
	return entries
end

-- The data stores of docs/entorno.md that keep something of a player.
local function storesOf(sources: Sources, problems: { string }): { Store }
	local stores: { Store } = {}
	for line in string.gmatch(sources.environment, "[^\r\n]+") do
		local cells = cellsOf(line) or {}
		local name, key = codeOf(cells[1]), codeOf(cells[3])
		if name and key and string.find(key, "<UserId>", 1, true) then
			local pattern = string.gsub(key, "<UserId>", "{UserId}")
			local isOrdered = string.match(cells[2], "^Ordenado") ~= nil
			local store: Store = { name = name, isOrdered = isOrdered, pattern = pattern }
			table.insert(stores, store)
		end
	end
	if #stores == 0 then
		table.insert(problems, "docs/entorno.md names no data store with a key per player")
	end
	return stores
end

-- Every picture the plan uploads.
local function picturesOf(plan: Plan): { string }
	local paths = { plan.icon }
	for _, picture in plan.thumbnails do
		table.insert(paths, picture.path)
	end
	for _, list in { plan.passes, plan.products } do
		for _, good in list do
			table.insert(paths, good.icon)
		end
	end
	for _, badge in plan.badges do
		table.insert(paths, badge.icon)
	end
	return paths
end

-- Returns what to put in Roblox and why it must not be put yet, one text per reason.
function LaunchPlan.of(sources: Sources): (Plan, { string })
	local problems: { string } = {}
	local passes, products = goodsOf(sources, problems)
	local description, words = wordsOf(sources, problems)
	local plan: Plan = {
		name = sources.title,
		description = description,
		seats = sources.seats,
		passes = passes,
		products = products,
		badges = badgesOf(sources, problems),
		words = words,
		entries = entriesOf(sources, problems),
		icon = ICON,
		thumbnails = THUMBNAILS,
		stores = storesOf(sources, problems),
	}
	for _, path in picturesOf(plan) do
		if not sources.exists(path) then
			table.insert(problems, `{path} does not exist`)
		end
	end
	return plan, problems
end

-- Says the whole plan, a line per thing.
function LaunchPlan.describe(plan: Plan): { string }
	local lines = {
		`settings   {plan.name}, {plan.seats} players per server; phone, tablet, computer and console on, VR off`,
		`           {utf8.len(plan.description)} letters of description: {string.match(
			plan.description,
			"^[^\n]*"
		)}`,
	}
	for _, store in plan.stores do
		table.insert(
			lines,
			`forget     {store.name}, {store.pattern}: deleted when its player asks Roblox`
		)
	end
	for _, list in { plan.passes, plan.products } do
		for _, good in list do
			local step = if good.kind == "pass" then "passes  " else "products"
			table.insert(
				lines,
				`{step}   {good.name}, {good.robux} Robux, "{good.text}", {good.icon}`
			)
		end
	end
	for index, badge in plan.badges do
		local day = (index - 1) // LaunchPlan.FREE_BADGES + 1
		table.insert(
			lines,
			`badges     day {day}, only in the real game: {badge.name}, "{badge.text}", {badge.icon}`
		)
	end
	for _, words in plan.words do
		table.insert(
			lines,
			`languages  {words.language}: {words.name}, {utf8.len(words.description)} letters`
		)
	end
	table.insert(lines, `texts      {#plan.entries} texts in {#LaunchPlan.LANGUAGES} languages`)
	table.insert(lines, `images     icon: {plan.icon}`)
	for index, picture in plan.thumbnails do
		local place = if picture.onHome then "page and home" else "page"
		table.insert(
			lines,
			`images     thumbnail {index}, {place}: {picture.path}, "{picture.alt}"`
		)
	end
	return lines
end

return LaunchPlan
