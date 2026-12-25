--!strict
-- ValidateProgress: checks the treadmill, its looks, the rebirths and the saves before the server starts
-- (conflict C4 of plan-s4.md). Validate.all calls `all`; a later check of the progress goes into
-- `all` too.
local Goals = require(script.Parent.Goals)
local Help = require(script.Parent.Help)
local Persistence = require(script.Parent.Persistence)
local Rebirth = require(script.Parent.Rebirth)
local Treadmill = require(script.Parent.Treadmill)
local TreadmillLooks = require(script.Parent.TreadmillLooks)
local Trip = require(script.Parent.Trip)
local ValidateFinish = require(script.Parent.ValidateFinish)
local ValidateGoals = require(script.Parent.ValidateGoals)
local ValidateHelp = require(script.Parent.ValidateHelp)
local ValidateShop = require(script.Parent.ValidateShop)

-- The steps of the shop's ladder, from the spec. Written here on purpose, not read from
-- Config/Treadmill: the rule is that the config holds exactly these.
local LADDER = table.freeze({ 1, 2, 4, 8, 16, 32, 64, 128, 256 })
-- The numbers of Config/Treadmill that only have to be finite and above 0.
local POSITIVE_FIELDS = table.freeze({ "DrinkSeconds", "TickSeconds", "MountReach" })
-- The factors of Config/Treadmill, each one finite and above 1.
local FACTOR_FIELDS = table.freeze({ "VipFactor", "DrinkFactor" })
-- The most that popping every bubble may speed the training up (spec 009, line E).
local MAX_BUBBLES = 0.15
-- The treadmill has a look for each level from 0 to 10 (spec, "Caminadora").
local LOOK_LEVELS = 11
-- The most neon stripes and the tallest rails a look may have: more would not fit the treadmill.
local MAX_STRIPES = 6
local MAX_RAIL_HEIGHT = 5

local ValidateProgress = {}

local function isPositive(value: unknown): boolean
	return type(value) == "number" and value > 0 and value < math.huge
end

local function append(into: { string }, from: { string })
	table.move(from, 1, #from, #into + 1, into)
end

-- Returns the problems of field `field` along `rows`: each one finite and above 0, whole when
-- `whole`, and above the one before. `label(i)` names row i in a message. ValidateWorld uses it
-- for the carts.
-- Reason: the rows arrive unchecked, as a broken Config would hand them.
function ValidateProgress.growing(
	rows: { any },
	field: string,
	whole: boolean,
	label: (index: number) -> string
): { string }
	local problems = {}
	local before = 0
	for index, row in rows do
		local value = if type(row) == "table" then row[field] else nil
		if not isPositive(value) or (whole and value % 1 ~= 0) then
			local kind = if whole then "positive whole number" else "positive number"
			table.insert(problems, `{label(index)}: {field} is missing or not a {kind}`)
			continue
		end
		if value <= before then
			table.insert(
				problems,
				`{label(index)}: {field} must be above that of {label(index - 1)}`
			)
		end
		before = value
	end
	return problems
end

-- Whether, of `bubbles`, one of every few is golden and gives more than the others.
local function hasGolden(bubbles: any): boolean
	return isPositive(bubbles.GoldenEvery)
		and bubbles.GoldenEvery % 1 == 0
		and isPositive(bubbles.GoldenShare)
		and bubbles.GoldenShare > bubbles.Share
end

-- Whether the bubbles of a treadmill whose first level trains `rate` per second are over before the next one,
-- give something and, with the golden ones, speed the training up by no more than MAX_BUBBLES.
local function areGoodBubbles(bubbles: any, rate: unknown): boolean
	return type(bubbles) == "table"
		and isPositive(bubbles.Every)
		and isPositive(bubbles.Seconds)
		and isPositive(bubbles.Share)
		and bubbles.Seconds < bubbles.Every
		and hasGolden(bubbles)
		and (bubbles.GoldenEvery - 1) * bubbles.Share + bubbles.GoldenShare <= MAX_BUBBLES * bubbles.GoldenEvery
		and (not isPositive(rate) or (rate :: number) * bubbles.Every * bubbles.Share >= 1)
end

-- Whether `ladder` is exactly the ladder of the spec.
local function isSpecLadder(ladder: unknown): boolean
	if type(ladder) ~= "table" or #ladder ~= #LADDER then
		return false
	end
	for index, step in LADDER do
		if (ladder :: { unknown })[index] ~= step then
			return false
		end
	end
	return true
end

-- Returns one message per problem of `config`, or an empty list when it has none: at least one
-- level, with SpeedPerSecond and DrinkPrice finite, above 0 and growing level to level; the
-- ladder of the spec; VipFactor and DrinkFactor above 1; DrinkSeconds, TickSeconds and MountReach
-- above 0; and Bubbles that end, give something, one of every few more than the others, and speed the
-- training up by 15 % at most.
function ValidateProgress.treadmill(config: Treadmill.TreadmillConfig): { string }
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local raw = config :: any
	local problems = {}
	local levels = if type(raw.Levels) == "table" then raw.Levels else {}
	if #levels == 0 then
		table.insert(problems, "treadmill: Levels has no level")
	end
	local function label(index: number): string
		return `treadmill: level {index - 1}`
	end
	append(problems, ValidateProgress.growing(levels, "SpeedPerSecond", false, label))
	append(problems, ValidateProgress.growing(levels, "DrinkPrice", false, label))
	if not isSpecLadder(raw.Ladder) then
		table.insert(problems, `treadmill: Ladder must be {table.concat(LADDER, ", ")}`)
	end
	for _, field in FACTOR_FIELDS do
		if not (isPositive(raw[field]) and raw[field] > 1) then
			table.insert(problems, `treadmill: {field} must be a finite number above 1`)
		end
	end
	for _, field in POSITIVE_FIELDS do
		if not isPositive(raw[field]) then
			table.insert(problems, `treadmill: {field} is missing or not a positive number`)
		end
	end
	local first = levels[1]
	local rate = if type(first) == "table" then first.SpeedPerSecond else nil
	if not areGoodBubbles(raw.Bubbles, rate) then
		table.insert(problems, "treadmill: Bubbles must end, give something and add 15 % at most")
	end
	return problems
end

-- Returns one message per problem of `config`, or an empty list when it has none: Speed and Coins
-- whole, above 0 and growing rebirth to rebirth; a cart only on even rebirths; and `treadmill`
-- with one level per rebirth plus level 0.
function ValidateProgress.rebirth(
	config: Rebirth.RebirthConfig,
	treadmill: Treadmill.TreadmillConfig
): { string }
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local raw = config :: any
	local steps = if type(raw.Steps) == "table" then raw.Steps else {}
	local function label(index: number): string
		return `rebirth {index}`
	end
	local problems = ValidateProgress.growing(steps, "Speed", true, label)
	append(problems, ValidateProgress.growing(steps, "Coins", true, label))
	for index, step in steps do
		local cart = if type(step) == "table" then step.Cart else nil
		if type(cart) ~= "boolean" then
			table.insert(problems, `{label(index)}: Cart is missing or not a boolean`)
		elseif cart and index % 2 ~= 0 then
			table.insert(problems, `{label(index)}: only an even rebirth gives a cart`)
		end
	end
	-- Reason: the treadmill arrives unchecked too.
	local levels = (treadmill :: any).Levels
	local count = if type(levels) == "table" then #levels else 0
	if count ~= #steps + 1 then
		local rule = `has {count} levels, not one per rebirth plus level 0 ({#steps + 1})`
		table.insert(problems, `rebirth: Config/Treadmill {rule}`)
	end
	return problems
end

-- The problems of one look of the treadmill, named `label` in a message.
-- Reason: the look arrives unchecked, as a broken Config would hand it.
local function lookProblems(look: any, label: string): { string }
	local problems = {}
	local row = if type(look) == "table" then look else {}
	for _, field in { "Frame", "Accent" } do
		if typeof(row[field]) ~= "Color3" then
			table.insert(problems, `{label}: {field} is missing or not a Color3`)
		end
	end
	local stripes = row.Stripes
	if type(stripes) ~= "number" or stripes % 1 ~= 0 or stripes < 0 or stripes > MAX_STRIPES then
		table.insert(problems, `{label}: Stripes must be a whole number from 0 to {MAX_STRIPES}`)
	end
	local rail = row.RailHeight
	if not isPositive(rail) or rail > MAX_RAIL_HEIGHT then
		table.insert(problems, `{label}: RailHeight must be above 0 and at most {MAX_RAIL_HEIGHT}`)
	end
	return problems
end

-- Returns one message per problem of `looks`, or an empty list when it has none: one look per
-- level from 0 to 10, each with its two colours, whole Stripes from 0 to 6 and RailHeight above 0
-- and at most 5; a BeltColor and a BeltSpeed above 0.
function ValidateProgress.treadmillLooks(looks: TreadmillLooks.TreadmillLooksConfig): { string }
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local raw = looks :: any
	local problems = {}
	local levels = if type(raw.Levels) == "table" then raw.Levels else {}
	if #levels ~= LOOK_LEVELS then
		local rule = `has {#levels} levels, not {LOOK_LEVELS} levels (0 to {LOOK_LEVELS - 1})`
		table.insert(problems, `treadmill looks: {rule}`)
	end
	for index, look in levels do
		append(problems, lookProblems(look, `treadmill looks: level {index - 1}`))
	end
	if typeof(raw.BeltColor) ~= "Color3" then
		table.insert(problems, "treadmill looks: BeltColor is missing or not a Color3")
	end
	if not isPositive(raw.BeltSpeed) then
		table.insert(problems, "treadmill looks: BeltSpeed is missing or not a positive number")
	end
	return problems
end

-- Returns one message per problem of `config`, or an empty list when it has none: SaveGapSeconds finite
-- and above 0. With 0 every sale would write to the store at once, and with an endless one no pending
-- save would ever go.
function ValidateProgress.persistence(config: Persistence.PersistenceConfig): { string }
	if isPositive(config.SaveGapSeconds) then
		return {}
	end
	return { "persistence: SaveGapSeconds is missing or not a positive number" }
end

-- Returns every problem of the game's own treadmill, its looks, the rebirths, the saves and what
-- ValidateShop, ValidateFinish, ValidateGoals and ValidateHelp check, or an empty list.
function ValidateProgress.all(): { string }
	local problems = ValidateProgress.treadmill(Treadmill)
	append(problems, ValidateProgress.rebirth(Rebirth, Treadmill))
	append(problems, ValidateProgress.treadmillLooks(TreadmillLooks))
	append(problems, ValidateProgress.persistence(Persistence))
	append(problems, ValidateShop.all())
	append(problems, ValidateFinish.all())
	append(problems, ValidateGoals.all(Goals))
	append(problems, ValidateHelp.all(Help, Trip))
	return problems
end

return ValidateProgress
