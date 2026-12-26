--!strict
-- ProfileChecks: what each part of a saved profile must hold. Each check adds one line per problem
-- it finds; ProfileRules.validate runs them all. `mendFinish` repairs the fields of versions 6 to 11,
-- which never keep a player out (decision D97).
local Codes = require(script.Parent.Parent.Config.Codes)
local Invites = require(script.Parent.Parent.Config.Invites)
local PeddlerConfig = require(script.Parent.Parent.Config.Peddler)
local Rebirth = require(script.Parent.Parent.Config.Rebirth)
local Treadmill = require(script.Parent.Parent.Config.Treadmill)
local Upgrades = require(script.Parent.Parent.Config.Upgrades)
local Beast = require(script.Parent.Parent.Types.Beast)
local Biome = require(script.Parent.Parent.Types.Biome)
local Economy = require(script.Parent.Parent.Types.Economy)
local Goal = require(script.Parent.Parent.Types.Goal)
local Peddler = require(script.Parent.Parent.Types.Peddler)
local Profile = require(script.Parent.Parent.Types.Profile)
local Settings = require(script.Parent.Parent.Types.Settings)
local BeastRegistry = require(script.Parent.BeastRegistry)
local CompanionRules = require(script.Parent.CompanionRules)

type Profile = Profile.Profile

-- Reason: read by the names of Types/Economy.UpgradeNames; its type UpgradesConfig has one field
-- for each of them.
local UPGRADES_BY_NAME = (Upgrades :: any) :: { [string]: Upgrades.UpgradeConfig }

local SETTINGS = table.freeze({ "sound", "music", "effects", "pajamas", "vibration" })

local ProfileChecks = {}

-- The steps of the tutorial (decision D90): a profile with all of them does not see it.
ProfileChecks.TUTORIAL_STEPS = 6

-- Whether `value` is a number that is neither infinite nor NaN.
local function isFinite(value: unknown): boolean
	return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

-- Whether `value` is a whole number from 0 to `max`.
local function isWholeUpTo(value: unknown, max: number): boolean
	if type(value) ~= "number" or not isFinite(value) then
		return false
	end
	return value % 1 == 0 and value >= 0 and value <= max
end

-- Adds to `problems` one line per upgrade whose level is not a whole number from 0 to its maximum.
function ProfileChecks.checkUpgrades(levels: unknown, problems: { string })
	if type(levels) ~= "table" then
		table.insert(problems, "upgrades is not a table")
		return
	end
	-- Reason: saved data, read by the names of the upgrades.
	local saved = levels :: { [string]: unknown }
	for _, name in Economy.UpgradeNames do
		local level, max = saved[name], UPGRADES_BY_NAME[name].MaxLevel
		if not isWholeUpTo(level, max) then
			local problem =
				`upgrades.{name} is {tostring(level)}, not a whole number from 0 to {max}`
			table.insert(problems, problem)
		end
	end
end

-- Whether `value` is a list: it holds exactly the positions 1 to its length. A hole or another key
-- would hide an entry from whoever walks it in order.
local function isList(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local keys = 0
	for _ in value do
		keys += 1
	end
	return keys == #value
end

-- Adds to `problems` one line per beast of the pen that is not a known species with a known
-- mutation or none.
function ProfileChecks.checkBeasts(beasts: unknown, problems: { string })
	if type(beasts) ~= "table" then
		table.insert(problems, "beasts is not a table")
		return
	end
	if not isList(beasts) then
		table.insert(problems, "beasts is not a list")
		return
	end
	-- Reason: saved data, read entry by entry.
	for index, beast in beasts :: { [unknown]: any } do
		local at = `beasts[{tostring(index)}]`
		if type(beast) ~= "table" then
			table.insert(problems, `{at} is not a beast`)
		elseif type(beast.species) ~= "string" then
			table.insert(problems, `{at} has no species`)
		elseif not BeastRegistry.has(beast.species) then
			table.insert(problems, `{at} is of the unknown species "{beast.species}"`)
		elseif beast.mutation ~= nil and not table.find(Beast.Mutations, beast.mutation) then
			table.insert(problems, `{at} has the unknown mutation "{tostring(beast.mutation)}"`)
		end
	end
end

-- Adds to `problems` one line per biome bought that no player buys (the first, or a name
-- Types/Biome lacks), that is there twice or that comes without the one before it. A biome this
-- server does not have is fine: the profile keeps it for one that does (decision D79).
function ProfileChecks.checkBiomes(biomes: unknown, problems: { string })
	if not isList(biomes) then
		table.insert(problems, "biomes is not a list")
		return
	end
	-- Reason: saved data, checked to be a list above and read entry by entry.
	local bought = biomes :: { any }
	for at, name in bought do
		local index = table.find(Biome.Names, name)
		if index == nil or index == 1 then
			table.insert(problems, `biomes has "{tostring(name)}", which nobody buys`)
		elseif table.find(bought, name) ~= at then
			table.insert(problems, `biomes has {name} twice`)
		elseif index > 2 and not table.find(bought, Biome.Names[index - 1]) then
			table.insert(problems, `biomes has {name} without {Biome.Names[index - 1]}`)
		end
	end
end

-- The fields that hold a finite number of 0 or more: the Speed, and the times and amounts of coins.
local AMOUNTS = { "coins", "uncollected", "settledAt", "speed", "drinkUntil" }
table.freeze(AMOUNTS)

-- Adds to `problems` one line per amount that is not a finite number of 0 or more, then one if
-- `coins` is not whole (a rebirth pays the whole balance, and Wallet.change throws on a delta
-- that is not whole) or `rebirths` is not a whole number from 0 to the last rebirth of
-- Config.Rebirth.
function ProfileChecks.checkNumbers(profile: Profile, problems: { string })
	-- Reason: the fields are read by name, as numbers whatever was saved.
	local saved = profile :: any
	for _, field in AMOUNTS do
		local value = saved[field]
		if not isFinite(value) or value < 0 then
			table.insert(problems, `{field} is {tostring(value)}, not a finite number of 0 or more`)
		end
	end
	if isFinite(saved.coins) and saved.coins >= 0 and saved.coins % 1 ~= 0 then
		table.insert(problems, `coins is {tostring(saved.coins)}, not a whole number`)
	end
	local rebirths, last = saved.rebirths, #Rebirth.Steps
	if not isWholeUpTo(rebirths, last) then
		local problem = `rebirths is {tostring(rebirths)}, not a whole number from 0 to {last}`
		table.insert(problems, problem)
	end
end

-- Adds to `problems` one line per field of the shop or of the tutorial that is broken: a Speed step
-- the ladder lacks, a count of Second Chances or a tutorial step that is not whole and in range,
-- and receipts that are not a list of texts. The ladder starts at x1, which nobody buys.
function ProfileChecks.checkShop(profile: Profile, problems: { string })
	local lastStep = #Treadmill.Ladder - 1
	if not isWholeUpTo(profile.speedStep, lastStep) then
		local step = tostring(profile.speedStep)
		table.insert(problems, `speedStep is {step}, not a whole number from 0 to {lastStep}`)
	end
	if not isWholeUpTo(profile.secondChances, math.huge) then
		local count = tostring(profile.secondChances)
		table.insert(problems, `secondChances is {count}, not a whole number of 0 or more`)
	end
	if not isWholeUpTo(profile.tutorialStep, ProfileChecks.TUTORIAL_STEPS) then
		local step, last = tostring(profile.tutorialStep), ProfileChecks.TUTORIAL_STEPS
		table.insert(problems, `tutorialStep is {step}, not a whole number from 0 to {last}`)
	end
	if not isList(profile.purchaseIds) then
		table.insert(problems, "purchaseIds is not a list")
		return
	end
	for index, id in profile.purchaseIds do
		if type(id) ~= "string" or id == "" then
			table.insert(problems, `purchaseIds[{index}] is {tostring(id)}, not a text`)
		end
	end
end

-- The settings of a player who changed none, in a new table on every call.
function ProfileChecks.defaultSettings(): Settings.Settings
	return { sound = true, music = true, effects = "Auto", pajamas = true }
end

-- What a player who did none of the goals of spec 009 has, in a new table on every call.
function ProfileChecks.newTally(): Goal.Tally
	return { big = {}, giant = false, errands = 0, count = 0 }
end

-- Takes out of `fields` every entry whose key is no text, and adds it, under `path`, to `mended`: a table
-- that mixes a list with named fields never saves.
-- Reason: saved data, with keys and values of any type.
local function dropUnnamed(fields: { [any]: any }, path: string, mended: { string })
	for key in fields do
		if type(key) ~= "string" then
			fields[key] = nil
			table.insert(mended, `{path}.{tostring(key)}`)
		end
	end
end

-- Puts back the default of each setting that makes no sense, or all of them when they are not a
-- table, and adds the name of each to `mended`. One that is missing is not broken.
-- Reason: the draft of a profile holds whatever was saved.
local function mendSettings(draft: { [string]: any }, mended: { string })
	local settings, defaults = draft.settings, ProfileChecks.defaultSettings()
	if settings ~= nil and type(settings) ~= "table" then
		draft.settings = defaults
		table.insert(mended, "settings")
		return
	end
	dropUnnamed(settings or {}, "settings", mended)
	for _, field in SETTINGS do
		local value = if settings then settings[field] else nil
		local isFine = if field == "effects"
			then table.find(Settings.EffectsChoices, value) ~= nil
			else type(value) == "boolean"
		if value ~= nil and not isFine then
			-- Reason: read by its name. The vibration has no default: who never chose has none.
			settings[field] = (defaults :: any)[field]
			table.insert(mended, `settings.{field}`)
		end
	end
end

-- Takes out of `marks` every entry that is not a text marked `true`, and adds its name, under
-- `path`, to `mended`.
-- Reason: saved data, with keys and values of any type.
local function mendMarks(marks: { [any]: any }, path: string, mended: { string })
	for key, value in marks do
		if type(key) ~= "string" or value ~= true then
			marks[key] = nil
			table.insert(mended, `{path}.{tostring(key)}`)
		end
	end
end

-- Whether `value` is "" or names a beast the game has, as CompanionRules writes it.
local function isCompanion(value: unknown): boolean
	return value == "" or CompanionRules.read(value) ~= nil
end

-- As mendMarks, for each species of `collection`, which goes by `name`. A species left without a form
-- goes too: having the species is having a form of it.
-- Reason: saved data, with keys and values of any type.
local function mendCollection(collection: { [any]: any }, name: string, mended: { string })
	for species, forms in collection do
		local path, before = `{name}.{tostring(species)}`, #mended
		local isReadable = type(species) == "string" and type(forms) == "table"
		if isReadable then
			mendMarks(forms, path, mended)
		end
		if not isReadable or next(forms) == nil then
			collection[species] = nil
			if #mended == before then
				table.insert(mended, path)
			end
		end
	end
end

-- Repairs in `draft` what came broken of the rewards of version 8, and adds the name of each thing to
-- `mended`. What says that something was paid is never forgotten for being broken: a count of friends goes to
-- its top and `wasReferred` to true. The limits are those of Config: a lower one here would cut a good
-- profile at each load, and what it forgot would be paid again.
-- Reason: `draft` is whatever was saved.
local function mendRewards(draft: { [string]: any }, mended: { string })
	if draft.codes ~= nil then
		local codes, seen: { [string]: boolean } = {}, {}
		for index, code in if type(draft.codes) == "table" then draft.codes else {} do
			local isCode = type(code) == "string" and code ~= "" and #code <= Codes.MaxLength
			if isCode and not seen[code] and #codes < Codes.MaxRemembered then
				seen[code] = true
				table.insert(codes, code)
			else
				table.insert(mended, `codes[{tostring(index)}]`)
			end
		end
		if type(draft.codes) ~= "table" then
			table.insert(mended, "codes")
		end
		draft.codes = codes
	end
	if draft.referrals ~= nil and not isWholeUpTo(draft.referrals, Invites.MaxFriends) then
		draft.referrals = Invites.MaxFriends
		table.insert(mended, "referrals")
	end
	if draft.wasReferred ~= nil and type(draft.wasReferred) ~= "boolean" then
		draft.wasReferred = true
		table.insert(mended, "wasReferred")
	end
	if draft.companion ~= nil and not isCompanion(draft.companion) then
		draft.companion = ""
		table.insert(mended, "companion")
	end
end

-- What a player who bought nothing from the night peddler has bought, in a new table on every call.
function ProfileChecks.noPurchases(): Peddler.Bought
	return { visit = 0, shelves = {} }
end

-- Whether `value` is what a player bought in a visit of the night peddler: each shelf at most once.
local function isBought(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	-- Reason: saved data, read field by field.
	local bought = value :: any
	if not isWholeUpTo(bought.visit, math.huge) or not isList(bought.shelves) then
		return false
	end
	for at, shelf in bought.shelves do
		local isShelf = isWholeUpTo(shelf, #PeddlerConfig.Shelves) and shelf > 0
		if not isShelf or table.find(bought.shelves, shelf) ~= at then
			return false
		end
	end
	return true
end

-- As mendRewards, for the goals past those `goalsDone` counts: what is broken starts again.
local function mendTally(draft: { [string]: any }, mended: { string })
	local tally = draft.goalTally
	if tally == nil then
		return
	elseif type(tally) ~= "table" then
		draft.goalTally = ProfileChecks.newTally()
		table.insert(mended, "goalTally")
		return
	end
	dropUnnamed(tally, "goalTally", mended)
	if type(tally.big) == "table" then
		mendMarks(tally.big, "goalTally.big", mended)
	else
		tally.big = {}
		table.insert(mended, "goalTally.big")
	end
	if type(tally.giant) ~= "boolean" then
		tally.giant = false
		table.insert(mended, "goalTally.giant")
	end
	for _, name in { "errands", "count" } do
		if not isWholeUpTo(tally[name], math.huge) then
			tally[name] = 0
			table.insert(mended, `goalTally.{name}`)
		end
	end
end

-- Repairs in `draft`, a profile on its way to the current version, what came broken in the fields of
-- versions 6 to 11, and only the broken part: a setting goes back to its default, a broken note or reward
-- is taken out, a beast of an unknown size is a normal one (decision D97), one that sleeps until no hour is up
-- (spec 010) and a broken count of goals or dreams starts again. Returns the name of each
-- thing it mended, empty when all was well. Never throws, whatever `draft` holds, and touches no
-- other field.
-- Reason: `draft` is whatever was saved.
function ProfileChecks.mendFinish(draft: { [string]: any }): { string }
	local mended: { string } = {}
	mendSettings(draft, mended)
	for _, field in { "collection", "collectionClaimed", "collectionDue" } do
		if draft[field] ~= nil and type(draft[field]) ~= "table" then
			draft[field] = {}
			table.insert(mended, field)
		end
	end
	mendCollection(draft.collection or {}, "collection", mended)
	mendCollection(draft.collectionDue or {}, "collectionDue", mended)
	mendMarks(draft.collectionClaimed or {}, "collectionClaimed", mended)
	for _, count in { "goalsDone", "dreamsDone" } do
		if draft[count] ~= nil and not isWholeUpTo(draft[count], math.huge) then
			draft[count] = 0
			table.insert(mended, count)
		end
	end
	mendRewards(draft, mended)
	mendTally(draft, mended)
	if draft.peddler ~= nil and not isBought(draft.peddler) then
		draft.peddler = ProfileChecks.noPurchases()
		table.insert(mended, "peddler")
	end
	for index, beast in if type(draft.beasts) == "table" then draft.beasts else {} do
		if type(beast) ~= "table" then
			continue
		end
		if beast.size ~= nil and not table.find(Beast.Sizes, beast.size) then
			beast.size = nil
			table.insert(mended, `beasts[{tostring(index)}].size`)
		end
		local wakesAt = beast.wakesAt
		if wakesAt ~= nil and not (isFinite(wakesAt) and wakesAt >= 0) then
			beast.wakesAt = nil
			table.insert(mended, `beasts[{tostring(index)}].wakesAt`)
		end
	end
	return mended
end

return ProfileChecks
