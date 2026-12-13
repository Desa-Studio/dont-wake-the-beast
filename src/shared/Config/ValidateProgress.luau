--!strict
-- ValidateProgress: checks the treadmill and the rebirths before the server starts (conflict C4
-- of plan-s4.md). Validate.all calls `all`; a later check of the progress goes into `all` too.
local Rebirth = require(script.Parent.Rebirth)
local Treadmill = require(script.Parent.Treadmill)

-- The steps of the shop's ladder, from the spec. Written here on purpose, not read from
-- Config/Treadmill: the rule is that the config holds exactly these.
local LADDER = table.freeze({ 1, 2, 4, 8, 16 })
-- The numbers of Config/Treadmill that only have to be finite and above 0.
local POSITIVE_FIELDS = table.freeze({ "DrinkSeconds", "TickSeconds", "MountReach" })
-- The factors of Config/Treadmill, each one finite and above 1.
local FACTOR_FIELDS = table.freeze({ "VipFactor", "DrinkFactor" })

local ValidateProgress = {}

local function isPositive(value: unknown): boolean
	return type(value) == "number" and value > 0 and value < math.huge
end

local function append(into: { string }, from: { string })
	table.move(from, 1, #from, #into + 1, into)
end

-- The problems of field `field` along `rows`: each one finite and above 0, whole when `whole`,
-- and above the one before. `label(i)` names row i in a message.
-- Reason: the rows arrive unchecked, as a broken Config would hand them.
local function growingProblems(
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
-- above 0.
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
	append(problems, growingProblems(levels, "SpeedPerSecond", false, label))
	append(problems, growingProblems(levels, "DrinkPrice", false, label))
	if not isSpecLadder(raw.Ladder) then
		table.insert(problems, "treadmill: Ladder must be 1, 2, 4, 8, 16")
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
	local problems = growingProblems(steps, "Speed", true, label)
	append(problems, growingProblems(steps, "Coins", true, label))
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

-- Returns every problem of the game's own treadmill and rebirths, or an empty list.
function ValidateProgress.all(): { string }
	local problems = ValidateProgress.treadmill(Treadmill)
	append(problems, ValidateProgress.rebirth(Rebirth, Treadmill))
	return problems
end

return ValidateProgress
