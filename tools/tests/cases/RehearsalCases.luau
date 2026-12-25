--!strict
-- Cases for lib/Rehearsal: what the saved profile of the trial account has to hold after playing with a new
-- version, reckoned with the rules of the game.
local GameModules = require("../../lib/GameModules")
local Harness = require("../Harness")
local ProfileV1 = require("../../../tests/fixtures/ProfileV1")
local ProfileV10 = require("../../../tests/fixtures/ProfileV10")
local Rehearsal = require("../../lib/Rehearsal")

local expectContains = Harness.expectContains
local expectEqual = Harness.expectEqual
local test = Harness.test

local Rules = GameModules.load("src/shared/Rules/ProfileRules") :: Rehearsal.Rules
local ID = "148"

type Data = { [string]: any }

local function reading(data: Data, sessions: number, revisions: { string }): Rehearsal.Reading
	return {
		value = { Data = data, MetaData = { SessionLoadCount = sessions }, UserIds = { 148 } },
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
	expectEqual(#Rehearsal.unready(reading(ProfileV1(), 3, { "a" }), Rules), 0, "version 1")
	expectEqual(#Rehearsal.unready(reading(ProfileV10(), 3, { "a" }), Rules), 0, "version 10")
	local today = Rules.migrate(ProfileV1()) :: any
	local problems = table.concat(Rehearsal.unready(reading(today, 3, { "a" }), Rules), "\n")
	expectContains(problems, `already of version {Rules.CURRENT_VERSION}`, "problem")
end)

test("a profile the game would refuse, open or without copies does not start the trial", function()
	local broken = ProfileV10()
	broken.coins = -5
	expectContains(
		table.concat(Rehearsal.unready(reading(broken, 3, { "a" }), Rules), "\n"),
		"coins",
		"refused"
	)
	local open = reading(ProfileV10(), 3, {})
	open.value.MetaData.ActiveSession = { 1, "x" }
	local problems = table.concat(Rehearsal.unready(open, Rules), "\n")
	expectContains(problems, "somebody is playing", "open")
	expectContains(problems, "no copies", "copies")
end)

test("looking at the profile does not change it", function()
	local data = ProfileV1()
	Rehearsal.unready(reading(data, 3, { "a" }), Rules)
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

test("the trial asks for two visits, a closed session and the copies of before", function()
	local before = ProfileV1()
	expectContains(problemsOf(before, played(before), 4), "twice", "visits")
	expectContains(
		problemsOf(before, played(before), 5, { "d", "c", "b" }),
		"copies",
		"a copy lost"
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
end)

return {}
