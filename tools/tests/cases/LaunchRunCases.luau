--!strict
-- Cases for lib/LaunchRun against a Roblox in memory: that showing changes nothing, that doing it
-- twice creates nothing twice, and what happens when something fails half way.
local serde = require("@lune/serde")

local FakeRoblox = require("../FakeRoblox")
local Harness = require("../Harness")
local LaunchCalls = require("../../lib/LaunchCalls")
local LaunchHttp = require("../../lib/LaunchHttp")
local LaunchFixture = require("../LaunchFixture")
local LaunchPlan = require("../../lib/LaunchPlan")
local LaunchRun = require("../../lib/LaunchRun")

local expectContains = Harness.expectContains
local expectEqual = Harness.expectEqual
local test = Harness.test

local SHOP = "src/shared/Config/Shop.luau"
local BADGES = "src/shared/Config/Badges.luau"
local RECORD = "assets/page/uploads.json"

type World = { fake: FakeRoblox.Fake, files: { [string]: string }, said: { string }, today: string }

local function newWorld(): World
	return {
		fake = FakeRoblox.new(),
		files = { [SHOP] = LaunchFixture.SHOP, [BADGES] = LaunchFixture.BADGES },
		said = {},
		today = "2026-12-25",
	}
end

-- Runs the steps on that world and returns the problems it ends with, in one text.
local function run(world: World, mayWrite: boolean, steps: { string }?): string
	local target = assert(LaunchCalls.targetOf(LaunchFixture.ENVIRONMENT, "production"), "target")
	local problems = LaunchRun.run({
		plan = LaunchPlan.of(LaunchFixture.sources()),
		target = target,
		steps = steps or LaunchRun.STEPS,
		mayWrite = mayWrite,
		send = world.fake.send,
		read = function(path)
			return world.files[path] or `picture {path}`
		end,
		exists = function(path)
			return world.files[path] ~= nil
		end,
		write = function(path, text)
			assert(mayWrite, "showing writes no file")
			world.files[path] = text
		end,
		say = function(line)
			table.insert(world.said, line)
		end,
		wait = function() end,
		today = function()
			return world.today
		end,
	})
	return table.concat(problems, "\n")
end

local function saidBy(world: World): string
	return table.concat(world.said, "\n")
end

test("looking says what is missing and changes nothing", function()
	local world = newWorld()
	expectEqual(run(world, false), "", "problems")
	expectEqual(#world.fake.writes, 0, "writes")
	expectContains(saidBy(world), "would create the pass VIP (199 Robux)", "pass")
	expectContains(saidBy(world), "would create the badge First Catch!", "badge")
	expectContains(saidBy(world), "12 of 100", "the count of the evaluation")
end)

test("doing it creates everything, with its price, its text and its icon", function()
	local world = newWorld()
	expectEqual(run(world, true), "", "problems")
	local fake = world.fake
	expectEqual(#fake.passes, 1, "passes")
	expectEqual(#fake.products, 2, "products")
	expectEqual(#fake.badges, 2, "badges")
	expectEqual(fake.passes[1].name, "VIP", "name")
	expectEqual(fake.passes[1].priceInformation.defaultPriceInRobux, 199, "price")
	expectEqual(fake.passes[1].description, "[VIP] tag", "text")
	expectEqual(fake.passes[1].isManagedPricingEnabled, false, "one price for everybody")
	expectEqual(fake.place.displayName, "Carry a Sleeping Beast", "name of the game")
	expectEqual(fake.place.serverSize, 8, "seats")
	expectEqual(fake.universe.consoleEnabled, true, "consoles")
	expectEqual(table.concat(fake.languages, " "), "en es pt", "languages")
	expectEqual(fake.words.es.name, "Carga una bestia dormida", "Spanish name")
	expectEqual(#fake.entries, 3, "texts")
	expectEqual(fake.usesTable, true, "the game uses the table")
	expectEqual(#fake.placeArt.previews, 6, "thumbnails")
	expectEqual(#assert(fake.active, "home page"), 5, "thumbnails of the home page")
end)

test("the icon of each thing travels with it", function()
	local world = newWorld()
	run(world, true, { "passes", "badges" })
	for _, request in world.fake.requests do
		if request.method == "POST" then
			local sent = FakeRoblox.fields(request.body or "")
			local picture = sent.imageFile or sent.files
			expectContains(picture or "", "picture assets/", "picture")
		end
	end
end)

test("doing it again creates nothing and changes nothing", function()
	local world = newWorld()
	run(world, true)
	table.clear(world.fake.writes)
	expectEqual(run(world, true), "", "problems")
	-- Asking for the table of texts is a POST even when it exists; it is the only one left.
	expectEqual(#world.fake.writes, 1, table.concat(world.fake.writes, " "))
	expectContains(world.fake.writes[1], "/autolocalizationtable", "the one left")
end)

test("the ids of what it creates go to the configuration of the game", function()
	local world = newWorld()
	run(world, true)
	expectContains(world.files[SHOP], `Id = {world.fake.passes[1].gamePassId},`, "pass")
	expectContains(world.files[SHOP], `Id = {world.fake.products[2].productId},`, "product")
	expectContains(world.files[BADGES], `FullPen = {world.fake.badges[2].id},`, "badge")
end)

test("one created and left without its id is found by its name", function()
	local world = newWorld()
	run(world, true, { "passes", "products", "badges" })
	world.files[SHOP], world.files[BADGES] = LaunchFixture.SHOP, LaunchFixture.BADGES
	table.clear(world.fake.writes)
	run(world, true, { "passes", "products", "badges" })
	expectEqual(#world.fake.writes, 0, "writes")
	expectContains(world.files[SHOP], `Id = {world.fake.passes[1].gamePassId},`, "id")
end)

test("one renamed in Roblox is found by its id and gets its name back", function()
	local world = newWorld()
	run(world, true, { "passes" })
	world.fake.passes[1].name = "Very VIP"
	run(world, true, { "passes" })
	expectEqual(#world.fake.passes, 1, "passes")
	expectEqual(world.fake.passes[1].name, "VIP", "name")
end)

test("one that is on the second page of the list is not created again", function()
	local world = newWorld()
	run(world, true, { "passes" })
	world.files[SHOP] = LaunchFixture.SHOP
	for index = 1, 2 do
		local other: { [string]: any } = { gamePassId = index, name = `Other {index}` }
		table.insert(world.fake.passes, 1, other)
	end
	expectEqual(run(world, true, { "passes" }), "", "problems")
	expectEqual(#world.fake.passes, 3, "passes")
end)

test("two with the same name in Roblox stop that step before creating anything", function()
	local world = newWorld()
	run(world, true, { "passes" })
	world.files[SHOP] = LaunchFixture.SHOP
	table.insert(world.fake.passes, table.clone(world.fake.passes[1]))
	table.clear(world.fake.writes)
	expectContains(run(world, true, { "passes" }), "VIP", "problem")
	expectEqual(#world.fake.writes, 0, "writes")
end)

test("a badge is never paid for: the cost it accepts is zero", function()
	local world = newWorld()
	run(world, true, { "badges" })
	for _, request in world.fake.requests do
		if request.method == "POST" then
			local sent = FakeRoblox.fields(request.body or "")
			expectEqual(sent.expectedCost, "0", "cost")
			expectEqual(#sent.idempotencyKey, 36, "a key of its own")
		end
	end
end)

test("the badges that do not fit in the free five of a day wait for the next", function()
	local world = newWorld()
	for index = 1, 4 do
		local old: { [string]: any } =
			{ id = index, name = `Old {index}`, created = "2026-12-25T01:00:00Z" }
		table.insert(world.fake.badges, old)
	end
	expectEqual(run(world, true, { "badges" }), "", "problems")
	expectEqual(#world.fake.badges, 5, "badges of the day")
	expectContains(saidBy(world), "Full House waits for tomorrow", "what is left")
	world.today = "2026-12-26"
	run(world, true, { "badges" })
	expectEqual(#world.fake.badges, 6, "the next day")
end)

test("when Roblox wants Robux for a badge, none is spent and it says so", function()
	local world = newWorld()
	world.fake.refuse["POST https://apis.roblox.com/legacy-badges"] =
		{ ok = false, statusCode = 400, body = '{"errors":[{"code":18,"message":"cost"}]}' }
	local problems = run(world, true, { "badges" })
	expectContains(problems, "nothing was spent", "problem")
	expectEqual(#world.fake.badges, 0, "it stops at the first")
end)

test("a step that fails does not stop the others", function()
	local world = newWorld()
	world.fake.refuse["GET https://apis.roblox.com/game-passes"] =
		{ ok = false, statusCode = 403, body = "{}" }
	local problems = run(world, true)
	expectContains(problems, "passes: ", "which step")
	expectContains(problems, "403", "status")
	expectContains(problems, "game-pass:read", "the permission it needs")
	expectEqual(#world.fake.passes, 0, "passes")
	expectEqual(#world.fake.products, 2, "products")
end)

test("a creation that fails half way is not tried again and the next run finishes it", function()
	local world = newWorld()
	world.fake.refuse["POST https://apis.roblox.com/developer-products"] =
		{ ok = false, statusCode = 500, body = "oops" }
	expectContains(run(world, true, { "products" }), "500", "problem")
	expectEqual(#world.fake.products, 0, "it stops there")
	expectEqual(run(world, true, { "products" }), "", "second run")
	expectEqual(#world.fake.products, 2, "products")
end)

test("a picture is uploaded once, and again only when it changes", function()
	local world = newWorld()
	run(world, true, { "images" })
	local before = world.fake.placeArt.previews[1].asset
	table.clear(world.fake.writes)
	world.files["assets/page/thumb-1.jpg"] = "another picture"
	run(world, true, { "images" })
	expectEqual(#world.fake.writes, 2, "one upload and the new list")
	expectEqual(#world.fake.placeArt.previews, 6, "the old one leaves the list")
	expectEqual(
		world.fake.placeArt.previews[1].asset ~= before,
		true,
		"the new one takes its place"
	)
	expectContains(world.files[RECORD], '"images"', "record")
end)

test("a video somebody put on the page stays there", function()
	local world = newWorld()
	world.fake.placeArt.previews = { { asset = "assets/9", altText = "Video" } }
	run(world, true, { "images" })
	expectEqual(#world.fake.placeArt.previews, 7, "previews")
	expectEqual(world.fake.placeArt.previews[1].asset, "assets/9", "first")
end)

test("thumbnails somebody chose for the home page are not replaced", function()
	local world = newWorld()
	world.fake.active = { "by-hand" }
	expectContains(run(world, true, { "home" }), "home page", "problem")
	expectEqual(assert(world.fake.active, "active")[1], "by-hand", "active")
end)

test("only the texts that change are sent", function()
	local world = newWorld()
	run(world, true, { "texts" })
	world.fake.entries[1].translations[1].translationText = "Otra"
	table.clear(world.fake.requests)
	run(world, true, { "texts" })
	local sent = 0
	for _, request in world.fake.requests do
		if request.method == "PATCH" and string.find(request.url, "/tables/", 1, true) then
			sent += #(serde.decode("json", request.body or "") :: any).entries
		end
	end
	expectEqual(sent, 1, "entries sent")
end)

test("a text Roblox refuses is a problem with its name", function()
	local world = newWorld()
	world.fake.refuse["PATCH https://apis.roblox.com/legacy-localization-tables/v1/localization-table/tables"] =
		{
			ok = true,
			statusCode = 200,
			body = '{"failedEntriesAndTranslations":[{"identifier":{"key":"shop","source":"Shop"},"error":{"errorMessage":"moderated"}}]}',
		}
	local problems = run(world, true, { "texts" })
	expectContains(problems, "shop", "which")
	expectContains(problems, "moderated", "why")
end)

test("a step that does not exist is refused before calling anything", function()
	local world = newWorld()
	expectContains(run(world, true, { "passes", "robux" }), "robux", "problem")
	expectEqual(#world.fake.requests, 0, "calls")
end)

test("the key only travels to Roblox", function()
	expectEqual(LaunchHttp.isRoblox("https://apis.roblox.com/cloud/v2/universes/1"), true, "apis")
	expectEqual(
		LaunchHttp.isRoblox("https://badges.roblox.com/v1/universes/1/badges"),
		true,
		"badges"
	)
	expectEqual(LaunchHttp.isRoblox("https://roblox.com.example.org/x"), false, "another domain")
	expectEqual(LaunchHttp.isRoblox("https://example.org/apis.roblox.com/x"), false, "in the path")
	expectEqual(LaunchHttp.isRoblox("http://apis.roblox.com/x"), false, "without https")
end)

test("the link of the key asks for this game only and never for more than it uses", function()
	local target = assert(LaunchCalls.targetOf(LaunchFixture.ENVIRONMENT, "production"), "target")
	local link = LaunchCalls.keyLink({ target })
	expectContains(link, "https://create.roblox.com/dashboard/credentials?prefill=1&scope=", "form")
	expectContains(link, "game-pass%3A333%3Aread%2Cwrite", "passes of this universe")
	expectContains(link, "asset%3AG592%3Aread%2Cwrite", "pictures of the group")
	expectEqual(string.find(link, "%3A%2A", 1, true), nil, "nothing for every game")
	expectEqual(#link < 4096, true, "length")
end)

test("the target needs its universe, its place and the group", function()
	local doc = string.gsub(LaunchFixture.ENVIRONMENT, "`444`", "Por crear")
	local target, problem = LaunchCalls.targetOf(doc, "production")
	expectEqual(target, nil, "target")
	expectContains(problem or "", "production", "problem")
	local staging = assert(LaunchCalls.targetOf(doc, "staging"), "staging")
	expectEqual(staging.universeId, "111", "universe")
	expectEqual(staging.groupId, "592", "group")
end)

return {}
