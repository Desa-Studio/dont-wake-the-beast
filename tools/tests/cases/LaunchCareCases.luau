--!strict
-- Cases for lib/LaunchRun when Roblox, the disk or a person do not do what was expected. Roblox deletes
-- no pass, product or badge, so in doubt a step stops.
local Harness = require("../Harness")
local LaunchFixture = require("../LaunchFixture")
local LaunchWorld = require("../LaunchWorld")

local expectContains = Harness.expectContains
local expectEqual = Harness.expectEqual
local test = Harness.test

local SHOP, BADGES, RECORD = LaunchWorld.SHOP, LaunchWorld.BADGES, LaunchWorld.RECORD
local newWorld, run, saidBy = LaunchWorld.new, LaunchWorld.run, LaunchWorld.said

test(
	"an answer that is not what Roblox gives stops the step instead of counting as nothing",
	function()
		local empty = { ok = true, statusCode = 200, body = "{}" }
		local broken = { ok = true, statusCode = 200, body = "<html>" }
		local reads: { [string]: string } = {
			["GET https://apis.roblox.com/assets/v1/assets/444"] = "images",
			["GET https://apis.roblox.com/thumbnail-personalization-api"] = "home",
			["GET https://apis.roblox.com/game-passes"] = "passes",
			["GET https://badges.roblox.com"] = "badges",
			["GET https://gameinternationalization.roblox.com"] = "languages",
			["GET https://apis.roblox.com/cloud/v2"] = "settings",
		}
		for piece, step in reads do
			for _, response in { empty, broken } do
				local world = newWorld()
				world.fake.placeArt.previews = { { asset = "assets/9", altText = "Video" } }
				world.fake.active = { "by-hand" }
				world.fake.refuse[piece] = response
				expectContains(run(world, true, { step }), step, `{step} with {response.body}`)
				expectEqual(#(world.fake.placeArt.previews or {}), 1, "the video")
				expectEqual(#world.fake.passes + #world.fake.badges, 0, "created")
			end
		end
	end
)

test("one it created and Roblox does not list yet is not created again", function()
	local world = newWorld()
	run(world, true, { "passes" })
	world.fake.hidden.VIP = true
	expectContains(run(world, true, { "passes" }), "does not list", "problem")
	expectEqual(#world.fake.passes, 1, "passes")
end)

test("the ids of one game do not pass for those of the other", function()
	local world = newWorld()
	world.environment = "staging"
	run(world, true, { "passes" })
	local test1 = world.fake.passes[1].gamePassId
	world.environment, world.fake.passes = "production", {}
	expectEqual(run(world, true, { "passes" }), "", "production")
	expectEqual(#world.fake.passes, 1, "created there")
	world.environment = "staging"
	world.fake.passes = {
		{
			gamePassId = test1,
			name = "VIP",
			description = "[VIP] tag",
			isForSale = true,
			priceInformation = { defaultPriceInRobux = 199 },
		},
	}
	table.clear(world.fake.writes)
	expectEqual(run(world, true, { "passes" }), "", "back to staging")
	expectEqual(#world.fake.writes, 0, "writes")
	expectContains(world.files[SHOP], `Id = {test1},`, "its id is back")
end)

test("one created without an id in the answer is a problem, and the row stays whole", function()
	local world = newWorld()
	world.files[SHOP] = string.gsub(LaunchFixture.SHOP, "Id = 0", "Id = 55")
	world.fake.refuse["POST https://apis.roblox.com/game-passes"] =
		{ ok = true, statusCode = 200, body = "{}" }
	expectContains(run(world, true, { "passes" }), "id", "problem")
	expectEqual(string.find(world.files[SHOP], "nil", 1, true), nil, "no nil")
end)

test(
	"looking says which texts differ once the table is known, and what each one would replace",
	function()
		local world = newWorld()
		run(world, true, { "texts" })
		table.clear(world.fake.writes)
		table.clear(world.said)
		expectEqual(run(world, false, { "texts" }), "", "problems")
		expectContains(saidBy(world), "the texts are right", "nothing to do")
		world.fake.entries[1].translations[1].translationText = "Tiendita"
		run(world, false, { "texts" })
		expectContains(saidBy(world), 'shop (es): "Tiendita" -> "Tienda"', "the change")
		expectEqual(#world.fake.writes, 0, "writes")
	end
)

test("a translation kept under its country counts as the one of its language", function()
	local world = newWorld()
	run(world, true, { "texts" })
	for _, entry in world.fake.entries do
		entry.translations[1].locale, entry.translations[2].locale = "es-es", "pt-br"
	end
	table.clear(world.said)
	run(world, true, { "texts" })
	expectContains(saidBy(world), "the texts are right", "nothing to do")
end)

test("an icon somebody put stays until it is said to replace it", function()
	local world = newWorld()
	world.fake.placeArt.icon = "assets/7"
	expectContains(run(world, true, { "images" }), "--replace", "problem")
	expectEqual(world.fake.placeArt.icon, "assets/7", "icon")
	world.mayReplace = true
	expectEqual(run(world, true, { "images" }), "", "problems")
	expectEqual(world.fake.placeArt.icon ~= "assets/7", true, "replaced")
end)

test("without its record it does not put the same thumbnails twice", function()
	local world = newWorld()
	run(world, true, { "images" })
	world.files[RECORD] = nil
	table.clear(world.fake.writes)
	expectContains(run(world, true, { "images" }), RECORD, "problem")
	expectEqual(#world.fake.writes, 0, "writes")
	expectEqual(#world.fake.placeArt.previews, 6, "previews")
end)

test("an upload that did not end in time is waited for, not sent again", function()
	for _, step in { "images", "home" } do
		local world = newWorld()
		world.fake.isStuck = true
		expectContains(run(world, true, { step }), "did not finish", "problem")
		world.fake.isStuck = false
		expectEqual(run(world, true, { step }), "", "second run")
		local uploads = 0
		for _, write in world.fake.writes do
			local isUpload = write == "POST https://apis.roblox.com/assets/v1/assets"
				or string.match(write, "/uploads$") ~= nil
			uploads += if isUpload then 1 else 0
		end
		expectEqual(uploads, if step == "images" then 7 else 5, step)
	end
end)

test("a record that cannot be read stops, instead of starting from nothing", function()
	local world = newWorld()
	world.files[RECORD] = "<<<<<<< HEAD"
	expectContains(run(world, true, { "images" }), RECORD, "problem")
	expectEqual(#world.fake.writes, 0, "writes")
end)

test("pictures the page does not take are a problem", function()
	local world = newWorld()
	world.fake.artProblem = "the image is under review"
	expectContains(run(world, true, { "images" }), "under review", "problem")
end)

test("in the test game there are no badges and it keeps its name", function()
	local world = newWorld()
	world.environment = "staging"
	expectEqual(run(world, true), "", "problems")
	expectEqual(#world.fake.badges, 0, "badges")
	expectEqual(world.fake.place.displayName, "Place1", "name")
	expectEqual(world.fake.place.serverSize, 8, "seats")
	expectContains(saidBy(world), "only in the real game", "why")
end)

test("a badge refused one day can be tried the next", function()
	local world = newWorld()
	run(world, true, { "badges" })
	world.fake.badges, world.files[RECORD], world.files[BADGES] = {}, nil, LaunchFixture.BADGES
	expectContains(run(world, true, { "badges" }), "31", "the same day, the same attempt")
	world.fake.today = "2026-12-26"
	expectEqual(run(world, true, { "badges" }), "", "the next day")
	expectEqual(#world.fake.badges, 2, "badges")
end)

test(
	"the data of a player who asks for it is forgotten: the templates are published once",
	function()
		local world = newWorld()
		world.fake.config = {
			other = 1,
			user_data_templates = {
				{ data_store_template = { data_store_pattern = "Old_{UserId}" } },
			},
		}
		expectEqual(run(world, true, { "forget" }), "", "problems")
		local templates = assert(world.fake.config, "config").user_data_templates
		expectEqual(#templates, 3, "templates, with the one that was there")
		expectEqual(templates[2].key_template.data_store_name, "PlayerProfiles", "profiles")
		expectEqual(templates[2].key_template.key_pattern, "Player_{UserId}", "pattern")
		expectEqual(templates[3].key_template.data_store_type, "ORDERED", "board")
		table.clear(world.fake.writes)
		run(world, true, { "forget" })
		expectEqual(#world.fake.writes, 0, "writes")
	end
)

test(
	"changes of the data stores that somebody left without publishing are not published",
	function()
		local world = newWorld()
		world.fake.draft = { user_data_templates = {} }
		expectContains(run(world, true, { "forget" }), "without publishing", "problem")
		expectEqual(#world.fake.writes, 0, "writes")
	end
)

return {}
