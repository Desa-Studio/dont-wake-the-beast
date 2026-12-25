--!strict
-- Cases for lib/LaunchPlan: what the launch creates, read from the documents the user approved and
-- from the configuration of the game.
local Csv = require("../../lib/Csv")
local Harness = require("../Harness")
local LaunchFixture = require("../LaunchFixture")
local LaunchIds = require("../../lib/LaunchIds")
local LaunchPlan = require("../../lib/LaunchPlan")

local expectContains = Harness.expectContains
local expectEqual = Harness.expectEqual
local test = Harness.test

local function problemsOf(change: (LaunchPlan.Sources) -> ()): string
	local sources = LaunchFixture.sources()
	change(sources)
	local _, problems = LaunchPlan.of(sources)
	return table.concat(problems, "\n")
end

test("the plan carries name, price, text and icon of every pass and product", function()
	local plan, problems = LaunchPlan.of(LaunchFixture.sources())
	expectEqual(table.concat(problems, "; "), "", "problems")
	expectEqual(#plan.passes, 1, "passes")
	expectEqual(#plan.products, 2, "products")
	local vip = plan.passes[1]
	expectEqual(vip.name, "VIP", "name")
	expectEqual(vip.robux, 199, "price")
	expectEqual(vip.text, "[VIP] tag", "text")
	expectEqual(vip.icon, "assets/ui/iconos/Vip.png", "icon")
	expectEqual(plan.products[1].key, "SpeedX2", "the order of the price list")
end)

test("a price that is not the approved one stops the plan", function()
	local problems = problemsOf(function(sources)
		sources.prices = string.gsub(sources.prices, "| 199 |", "| 299 |")
	end)
	expectContains(problems, "Vip", "which one")
	expectContains(problems, "299", "the approved price")
	expectContains(problems, "199", "the price of the game")
end)

test("a pass the price list does not name stops the plan", function()
	local problems = problemsOf(function(sources)
		sources.prices = string.gsub(sources.prices, "`Vip`", "`Vipp`")
	end)
	expectContains(problems, "Vip is sold in the game and is not in", "missing")
	expectContains(problems, "Vipp", "unknown")
end)

test("a missing picture stops the plan and says which", function()
	local problems = problemsOf(function(sources)
		sources.exists = function(path)
			return path ~= "assets/badges/FullPen.png"
		end
	end)
	expectEqual(problems, "assets/badges/FullPen.png does not exist", "problems")
end)

test(
	"the badges come in the order of their days, with the ones of the game and no other",
	function()
		local plan = LaunchPlan.of(LaunchFixture.sources())
		expectEqual(plan.badges[1].key, "FirstBeast", "first")
		expectEqual(plan.badges[1].name, "First Catch!", "name")
		expectEqual(plan.badges[1].text, "Bring your first sleeping beast home.", "text")
		expectEqual(plan.badges[1].icon, "assets/badges/FirstBeast.png", "icon")
		expectContains(
			problemsOf(function(sources)
				sources.badgeIds = { FirstBeast = 0, FullPen = 0, Extra = 0 }
			end),
			"Extra",
			"a badge without its row"
		)
	end
)

test("the page gives the name and the description in the three languages", function()
	local plan = LaunchPlan.of(LaunchFixture.sources())
	expectEqual(plan.name, "Carry a Sleeping Beast", "name")
	expectEqual(plan.description, "Sneak up!\n\n🤫 SNEAK: Walk.", "description")
	expectEqual(plan.seats, 8, "seats")
	expectEqual(#plan.words, 2, "languages")
	expectEqual(plan.words[1].language, "es", "Spanish")
	expectEqual(plan.words[1].name, "Carga una bestia dormida", "Spanish name")
	expectEqual(plan.words[2].language, "pt", "Portuguese")
	expectEqual(plan.words[2].description, "Chegue de fininho!", "Portuguese description")
end)

test("a name on the page that is not the one of the game stops the plan", function()
	local problems = problemsOf(function(sources)
		sources.title = "Don't Wake the Beast!"
	end)
	expectContains(problems, "Don't Wake the Beast!", "the name of the game")
end)

test("the table of texts keeps commas, quotes and line breaks", function()
	local rows = Csv.rows('Key,Source\r\na,"one, ""two""\nthree"\r\nb,four\r\n')
	expectEqual(#rows, 3, "rows")
	expectEqual(rows[2][2], 'one, "two"\nthree', "quoted")
	expectEqual(rows[3][2], "four", "plain")
	local plan = LaunchPlan.of(LaunchFixture.sources())
	expectEqual(#plan.entries, 3, "entries")
	expectEqual(plan.entries[1].source, "Shop", "source")
	expectEqual(plan.entries[1].texts.es, "Tienda", "Spanish")
	expectEqual(plan.entries[1].texts.pt, "Loja", "Portuguese")
end)

test("an id goes to its row and to no other", function()
	local shop = LaunchFixture.SHOP
	local tested = assert(LaunchIds.withId("product", "staging", shop, "SpeedX2", 123), "test game")
	expectContains(
		tested,
		"SpeedX2 = table.freeze({\n\t\tTestId = 123,\n\t\tLiveId = 0,",
		"its row"
	)
	expectContains(
		tested,
		"SpeedX256 = table.freeze({\n\t\tTestId = 0,",
		"the row that starts alike"
	)
	local both =
		assert(LaunchIds.withId("product", "production", tested, "SpeedX2", 456), "real game")
	expectContains(both, "\t\tTestId = 123,\n\t\tLiveId = 456,", "each game keeps its own")
	expectEqual(LaunchIds.idIn("product", "staging", both, "SpeedX2"), 123, "id of the test game")
	expectEqual(LaunchIds.idIn("product", "production", both, "SpeedX2"), 456, "id of the real one")
	expectEqual(LaunchIds.withId("product", "staging", shop, "SpeedX", 5), nil, "no such row")
	local badges = "local IDS = {\n\tFirstBeast = 0,\n\tFullPen = 77,\n}\n"
	expectEqual(
		LaunchIds.withId("badge", "production", badges, "FullPen", 88),
		"local IDS = {\n\tFirstBeast = 0,\n\tFullPen = 88,\n}\n",
		"badge"
	)
end)

test("what it shows has each name, price, text and icon", function()
	local plan = LaunchPlan.of(LaunchFixture.sources())
	local shown = table.concat(LaunchPlan.describe(plan), "\n")
	for _, piece in
		{
			"VIP",
			"199 Robux",
			"[VIP] tag",
			"assets/ui/iconos/Vip.png",
			"First Catch!",
			"8 players",
			"Carga una bestia dormida",
			"assets/page/thumb-6.jpg",
		}
	do
		expectContains(shown, piece, "shown")
	end
end)

return {}
