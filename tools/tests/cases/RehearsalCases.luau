--!strict
-- Cases for lib/Rehearsal: what the saved profile of the trial account has to hold after playing with a new
-- version, reckoned with the rules of the game.
local GameModules = require("../../lib/GameModules")
local Harness = require("../Harness")
local ProfileV1 = require("../../../tests/fixtures/ProfileV1")
local ProfileV10 = require("../../../tests/fixtures/ProfileV10")
local ProfileV12 = require("../../../tests/fixtures/ProfileV12")
local Rehearsal = require("../../lib/Rehearsal")

local expectContains = Harness.expectContains
local expectEqual = Harness.expectEqual
local test = Harness.test

local Rules = Rehearsal.rulesOf(GameModules.load)
local ID = "148"
local NOW = "2026-12-25T10:30:00Z"

type Data = { [string]: any }

local function reading(data: Data, sessions: number, revisions: { string }): Rehearsal.Reading
	return {
		value = { Data = data, MetaData = { SessionLoadCount = sessions }, UserIds = { 148 } },
		-- The one it was read from is the newest.
		revision = revisions[1] or "",
		writtenAt = "2026-12-13T01:05:17Z",
		revisions = revisions,
	}
end

-- The profile after somebody played as the trial asks: a beast more, the coins collected, no music.
local function played(data: Data): Data
	local after = Rules.migrate(Rehearsal.copy(data)) :: any
	table.insert(after.beasts, { species = "meadow_uncommon" })
	after.collection.meadow_uncommon = { Normal = true }
	after.coins += 500
	after.settings.music = false
	return after
end

local function problemsOf(
	before: Data,
	after: Data,
	sessions: number?,
	revisions: { string }?
): string
	local problems = Rehearsal.compare(
		reading(before, 3, { "a", "b" }),
		reading(after, sessions or 5, revisions or { "d", "c", "b", "a" }),
		Rules,
		ID
	)
	return table.concat(problems, "\n")
end

test("a profile of every old version is ready for the trial, and one of today is not", function()
	expectEqual(#Rehearsal.unready(reading(ProfileV1(), 3, { "a" }), Rules, NOW), 0, "version 1")
	expectEqual(#Rehearsal.unready(reading(ProfileV10(), 3, { "a" }), Rules, NOW), 0, "version 10")
	local today = Rules.migrate(ProfileV1()) :: any
	local problems = table.concat(Rehearsal.unready(reading(today, 3, { "a" }), Rules, NOW), "\n")
	expectContains(problems, `already of version {Rules.CURRENT_VERSION}`, "problem")
end)

test("a profile that stopped at any step of the tutorial is ready, and none goes back", function()
	for done = 0, 6 do
		local saved = ProfileV12()
		saved.beasts, saved.tutorialStep = { { species = "meadow_common" } }, done
		local problems = Rehearsal.unready(reading(saved, 3, { "a" }), Rules, NOW)
		expectEqual(table.concat(problems, "\n"), "", `step {done}`)
	end
	local saved = ProfileV12()
	saved.beasts = { { species = "meadow_common" } }
	local back = table.clone(Rules)
	back.migrate = function(data: Data): (any, { string })
		local opened, mended = Rules.migrate(data)
		opened.tutorialStep = 5
		return opened, mended
	end
	local problems = table.concat(Rehearsal.unready(reading(saved, 3, { "a" }), back, NOW), "\n")
	expectContains(problems, "tutorialStep was 6 and is 5", "problem")
	-- Nor does anybody jump over a step they have to do.
	saved.tutorialStep = 2
	local ahead = table.concat(Rehearsal.unready(reading(saved, 3, { "a" }), back, NOW), "\n")
	expectContains(ahead, "tutorialStep was 2 and is 5", "problem")
end)

test("a profile the game would refuse, open or without copies does not start the trial", function()
	local broken = ProfileV10()
	broken.coins = -5
	expectContains(
		table.concat(Rehearsal.unready(reading(broken, 3, { "a" }), Rules, NOW), "\n"),
		"coins",
		"refused"
	)
	local open = reading(ProfileV10(), 3, {})
	open.value.MetaData.ActiveSession = { 1, "x" }
	local problems = table.concat(Rehearsal.unready(open, Rules, NOW), "\n")
	expectContains(problems, "somebody is playing", "open")
	expectContains(problems, "no copies", "copies")
end)

test("looking at the profile does not change it", function()
	local data = ProfileV1()
	Rehearsal.unready(reading(data, 3, { "a" }), Rules, NOW)
	Rehearsal.compare(reading(data, 3, { "a" }), reading(played(data), 5, { "a" }), Rules, ID)
	expectEqual(data.version, 1, "version")
	expectEqual(data.coins, nil, "coins")
end)

test("from version 1 and from version 10, a good trial has no problems", function()
	expectEqual(problemsOf(ProfileV1(), played(ProfileV1())), "", "version 1")
	expectEqual(problemsOf(ProfileV10(), played(ProfileV10())), "", "version 10")
end)

-- What may go wrong, by what the problem has to name.
local LOSSES: { [string]: (Data) -> () } = {
	["beast 3"] = function(after)
		after.beasts[3].size = nil
	end,
	["coins on the pen"] = function(after)
		after.uncollected = 0
		after.coins = 250
	end,
	["collectionDue.swamp_rare.Normal"] = function(after)
		after.collectionDue.swamp_rare = nil
	end,
	["goalTally.big.rebirth3"] = function(after)
		after.goalTally.big = {}
	end,
	["goalTally.giant"] = function(after)
		after.goalTally.giant = false
	end,
	["goalTally.errands"] = function(after)
		after.goalTally.errands = 6
	end,
	["goalTally.count"] = function(after)
		after.goalTally.count = 0
	end,
	["peddler.visit"] = function(after)
		after.peddler.visit = 0
	end,
	["drinkUntil"] = function(after)
		after.drinkUntil = 0
	end,
	["version"] = function(after)
		after.version = 10
	end,
	["createdAt"] = function(after)
		after.createdAt += 1
	end,
	["beast 2"] = function(after)
		after.beasts[2].mutation = nil
	end,
	["coins"] = function(after)
		after.coins = 10
	end,
	["speed"] = function(after)
		after.speed = 0
	end,
	["upgrades.Feeder"] = function(after)
		after.upgrades.Feeder = 0
	end,
	["biomes"] = function(after)
		after.biomes = {}
	end,
	["purchaseIds"] = function(after)
		after.purchaseIds = { "receipt-1" }
	end,
	["codes"] = function(after)
		after.codes = {}
	end,
	["collection.meadow_epic.Shadow"] = function(after)
		after.collection.meadow_epic = nil
	end,
	["collectionClaimed.Meadow"] = function(after)
		after.collectionClaimed = {}
	end,
	["settings.effects"] = function(after)
		after.settings.effects = "Auto"
	end,
	["dreamsDone"] = function(after)
		after.dreamsDone = nil
	end,
	["the music"] = function(after)
		after.settings.music = true
	end,
}

test("each thing that is lost on the way is named", function()
	local before = ProfileV10()
	for name, spoil in LOSSES do
		local after = played(before)
		spoil(after)
		expectContains(problemsOf(before, after), name, name)
	end
end)

test("what the game itself takes away when it opens a profile is seen before publishing", function()
	-- A game whose new version loses the first beast and the coins.
	local careless = table.clone(Rules)
	careless.migrate = function(data)
		local done, mended = Rules.migrate(data)
		table.remove(done.beasts, 1)
		done.coins = 0
		return done, mended
	end
	local before = reading(ProfileV10(), 3, { "a" })
	local problems = table.concat(Rehearsal.unready(before, careless, NOW), "\n")
	expectContains(problems, "beasts.2.mutation", "the beast")
	expectContains(problems, "coins was 250 and is 0", "the coins")
	local after = played(ProfileV10())
	table.remove(after.beasts, 1)
	after.coins = 0
	local seen = Rehearsal.compare(before, reading(after, 5, { "b", "a" }), careless, ID)
	expectContains(table.concat(seen, "\n"), "coins was 250 and is 0", "after playing")
end)

test("a field the game mends on the way is seen before publishing", function()
	local data = ProfileV10()
	data.beasts[3].size = "Enormous"
	local problems = table.concat(Rehearsal.unready(reading(data, 3, { "a" }), Rules, NOW), "\n")
	expectContains(problems, "beasts.3.size", "problem")
end)

test("no gift code and no receipt is ever shown, however broken the profile is", function()
	local SECRET, NUMBER = "SLEEPY-GIFT", 987654321
	local broken: { any } = {
		{ NUMBER },
		NUMBER,
		SECRET,
		{ SECRET, SECRET },
		{ [SECRET] = true },
		{ { SECRET } },
		{ string.rep(SECRET, 40) },
	}
	for _, field in { "codes", "purchaseIds" } do
		for index, value in broken do
			local data = ProfileV10()
			data[field] = value
			local before = reading(data, 3, { "a" })
			local seen = Rehearsal.unready(before, Rules, NOW)
			local after = played(ProfileV10())
			after[field] = value
			table.move(
				Rehearsal.compare(
					reading(ProfileV10(), 3, { "a" }),
					reading(after, 5, { "b", "a" }),
					Rules,
					ID
				),
				1,
				50,
				#seen + 1,
				seen
			)
			-- And when the first reading, already kept, is of a profile the rules of now refuse.
			table.move(
				Rehearsal.compare(before, reading(after, 5, { "b", "a" }), Rules, ID),
				1,
				50,
				#seen + 1,
				seen
			)
			local text = table.concat(seen, "\n")
			expectEqual(string.find(text, SECRET, 1, true), nil, `{field} {index}`)
			expectEqual(string.find(text, tostring(NUMBER), 1, true), nil, `{field} {index}`)
			expectContains(text, field, `{field} {index} is still named`)
		end
	end
end)

test("a profile saved within this hour waits: Roblox would write over its copy", function()
	local recent = reading(ProfileV1(), 3, { "a" })
	recent.writtenAt = "2026-12-25T10:02:00Z"
	expectContains(
		table.concat(Rehearsal.unready(recent, Rules, NOW), "\n"),
		"this hour",
		"problem"
	)
	recent.writtenAt = "2026-12-25T09:59:00Z"
	expectEqual(#Rehearsal.unready(recent, Rules, NOW), 0, "the hour before")
end)

test("a beast in the Dream Bed would wake up another during the trial", function()
	local data = ProfileV10()
	data.beasts[1].wakesAt = 1765501600
	local problems = table.concat(Rehearsal.unready(reading(data, 3, { "a" }), Rules, NOW), "\n")
	expectContains(problems, "Dream Bed", "problem")
end)

test("the trial asks for two visits, a closed session and the copies of before", function()
	local before = ProfileV1()
	expectContains(problemsOf(before, played(before), 4), "twice", "visits")
	expectEqual(problemsOf(before, played(before), 5, { "d", "a" }), "", "an old copy that expired")
	expectContains(
		problemsOf(before, played(before), 5, { "d", "b" }),
		"the copy of before",
		"way back"
	)
	expectContains(problemsOf(before, played(before), 5, { "b", "a" }), "new copy", "nothing saved")
	local open = reading(played(before), 5, { "d", "c", "b", "a" })
	open.value.MetaData.ActiveSession = { 1, "x" }
	local problems = Rehearsal.compare(reading(before, 3, { "a" }), open, Rules, ID)
	expectContains(table.concat(problems, "\n"), "somebody is playing", "session")
end)

test("the beast brought home is asked for, unless the pen was full", function()
	local before = ProfileV1()
	local after = played(before)
	table.remove(after.beasts)
	expectContains(problemsOf(before, after), "no new beast", "nothing brought")
	while #before.beasts < Rules.penCapacity(0) do
		table.insert(before.beasts, { species = "meadow_common" })
	end
	local full = played(before)
	table.remove(full.beasts)
	expectEqual(problemsOf(before, full), "", "a full pen")
end)

return {}
