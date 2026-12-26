--!strict
-- Tests for version 8 of the profile (spec 007): the species and mutations whose reward waits, the codes
-- used, the friends invited and the beast that follows the player. An older profile owes nothing, and a
-- broken value is mended and never keeps a player out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Codes = require(ReplicatedStorage.Shared.Config.Codes)
local Invites = require(ReplicatedStorage.Shared.Config.Invites)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local profileV7 = require(ReplicatedStorage.Tests.fixtures.ProfileV7)
local profileV8 = require(ReplicatedStorage.Tests.fixtures.ProfileV8)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local LONGEST_CODE = string.rep("A", Codes.MaxLength)
-- Reason: the cases mix the types a broken save could hold.
local BAD_COMPANIONS: { any } =
	{ 7, {}, "moon_common", "swamp_rare:Pearl", "swamp_rare:", "swamp_rare:Shadow:Shadow" }

-- What the profile of version 8 becomes today.
local function profileNow(): any
	local profile = profileV8()
	profile.version, profile.settings.pajamas = 13, true
	profile.tutorialStep = 7
	profile.goalTally = { big = {}, giant = false, errands = 0, count = 0 }
	profile.peddler, profile.dreamsDone = { visit = 0, shelves = {} }, 0
	return profile
end

-- The field `name` of a version 8 profile that came with `value`, and what was mended of it.
local function mendedTo(name: string, value: unknown): (unknown, { string })
	local saved = profileNow()
	saved[name] = value
	-- Reason: the field is read by name.
	local profile: any, mended = ProfileRules.migrate(saved)
	expect(profile.coins).toBe(profileNow().coins)
	return profile[name], mended
end

describe("ProfileRules.migrate from version 7", function()
	it("brings everything of a version 7 profile and owes nothing for it", function()
		local expected = profileV7()
		expected.version, expected.settings.pajamas = 13, true
		expected.tutorialStep = 7
		expected.collectionDue = {}
		expected.codes, expected.referrals, expected.wasReferred, expected.companion =
			{}, 0, false, ""
		expected.goalTally = profileNow().goalTally
		expected.peddler, expected.dreamsDone = { visit = 0, shelves = {} }, 0

		local profile, mended = ProfileRules.migrate(profileV7())

		expect(profile).toEqual(expected)
		expect(mended).toEqual({})
	end)

	it("changes nothing when it runs twice", function()
		local once = profileNow()
		once.version = 7

		expect((ProfileRules.migrate(once))).toEqual(profileNow())
	end)
end)

describe("ProfileRules.migrate from version 8", function()
	it("brings everything of a version 8 profile, with nothing to mend", function()
		local profile, mended = ProfileRules.migrate(profileV8())

		expect(profile).toEqual(profileNow())
		expect(mended).toEqual({})
	end)

	it("takes out what is broken of the rewards and keeps the rest", function()
		local saved = profileNow()
		saved.collectionDue = {
			meadow_epic = { Shadow = true, Golden = 1 },
			swamp_rare = {},
			swamp_epic = "all",
		}

		local profile, mended = ProfileRules.migrate(saved)

		expect(profile.collectionDue).toEqual({ meadow_epic = { Shadow = true } })
		table.sort(mended)
		expect(mended).toEqual({
			"collectionDue.meadow_epic.Golden",
			"collectionDue.swamp_epic",
			"collectionDue.swamp_rare",
		})
		expect(profile.collection).toEqual(profileNow().collection)
	end)

	it("lets in a player whose rewards are not a table", function()
		local saved = profileNow()
		saved.collectionDue = "many"

		local profile, mended = ProfileRules.migrate(saved)

		expect(profile.collectionDue).toEqual({})
		expect(mended).toEqual({ "collectionDue" })
	end)
end)

describe("RebirthRules.apply with rewards to collect", function()
	it("keeps them", function()
		local profile = ProfileRules.migrate(profileNow())
		profile.speed, profile.coins = 1e6, 1e9

		expect(RebirthRules.apply(profile, 1765000600).collectionDue).toEqual(
			profileNow().collectionDue
		)
	end)
end)

describe("ProfileRules.migrate and the rewards of version 8", function()
	it("keeps each code once, in order, and takes out what is not one", function()
		local value, mended = mendedTo("codes", { "WELCOME", 7, "BEAST", "WELCOME", "" })
		expect(value).toEqual({ "WELCOME", "BEAST" })
		expect(mended).toEqual({ "codes[2]", "codes[4]", "codes[5]" })

		local many = {}
		for index = 1, Codes.MaxRemembered + 3 do
			table.insert(many, `CODE{index}`)
		end
		local kept, over = mendedTo("codes", many)
		expect(#(kept :: { string })).toBe(Codes.MaxRemembered)
		expect(#over).toBe(3)

		expect((mendedTo("codes", "WELCOME"))).toEqual({})
		expect((mendedTo("codes", { LONGEST_CODE, LONGEST_CODE .. "A" }))).toEqual({ LONGEST_CODE })
	end)

	-- What the game lets a profile reach must load as it was saved: cut there, it would be paid again.
	it("keeps all the codes and friends that Config lets a player have", function()
		local all = {}
		for index = 1, Codes.MaxRemembered do
			local number = tostring(index)
			table.insert(all, string.rep("A", Codes.MaxLength - #number) .. number)
		end
		local codes, mended = mendedTo("codes", all)
		expect(codes).toEqual(all)
		expect(mended).toEqual({})

		local friends, mendedFriends = mendedTo("referrals", Invites.MaxFriends)
		expect({ friends, mendedFriends }).toEqual({ Invites.MaxFriends, {} })
	end)

	it("never lets a broken count of friends pay twice", function()
		for _, value in { "two", -1, 2.5, 0 / 0, math.huge, Invites.MaxFriends + 1, {} } :: { any } do
			local count, mended = mendedTo("referrals", value)
			expect({ count, mended }).toEqual({ Invites.MaxFriends, { "referrals" } })
		end
		for _, value in { "yes", 1, {} } :: { any } do
			local was, mended = mendedTo("wasReferred", value)
			expect({ was, mended }).toEqual({ true, { "wasReferred" } })
		end
	end)
end)

describe("ProfileRules.migrate and the companion of version 8", function()
	it("goes back to the best of the pen for a beast the game does not have", function()
		for _, value in BAD_COMPANIONS do
			local companion, mended = mendedTo("companion", value)
			expect({ companion, mended }).toEqual({ "", { "companion" } })
		end
		for _, value in { "", "swamp_rare", "swamp_rare:Shadow" } do
			local companion, mended = mendedTo("companion", value)
			expect({ companion, mended }).toEqual({ value, {} })
		end
	end)
end)
