--!strict
-- SwitchRules: reads what the live config says of the switches (Config/Switches), where anybody of the team may
-- have written anything: what is not there is as the game comes, and what is wrong stays as it was.
local Config = require(script.Parent.Parent.Config.Switches)
local Switches = require(script.Parent.Parent.Types.Switches)

type Values = Switches.Values

local KEYS, PERCENT = Config.Keys, Config.MotherPercent

local SwitchRules = {}

-- What the game goes by until the live config answers.
local FACTORY: Values = {
	mother = true,
	motherChance = nil,
	sam = true,
	bed = true,
	goldenHour = false,
}
table.freeze(FACTORY)
SwitchRules.Factory = FACTORY

-- Whether `value` is one of the hundredths that Config/Switches allows. NaN compares false.
local function isPercent(value: unknown): boolean
	return type(value) == "number"
		and value % 1 == 0
		and value >= PERCENT.Min
		and value <= PERCENT.Max
end

-- Returns what `raw`, what the live config holds by key, says, with what is written wrong as it was in `before`;
-- and what is wrong with it, in words for the log.
function SwitchRules.read(raw: unknown, before: Values): (Values, { string })
	-- Reason: whoever edits the live config may write anything there; each value is checked below.
	local written: { [string]: unknown } = if type(raw) == "table" then raw :: any else {}
	local problems: { string } = {}
	local function isOn(key: string, was: boolean, asItComes: boolean): boolean
		local value = written[key]
		if value == nil then
			return asItComes
		elseif type(value) == "boolean" then
			return value
		elseif value == "true" or value == "false" then
			-- What a key made as text holds.
			return value == "true"
		end
		table.insert(problems, `{key} has to be true or false`)
		return was
	end
	local percent, chance = written[KEYS.MotherPercent], before.motherChance
	if percent == nil then
		chance = nil
	elseif isPercent(percent) then
		-- Reason: isPercent checked that it is a number.
		chance = (percent :: number) / 100
	else
		local limits = `from {PERCENT.Min} to {PERCENT.Max}`
		table.insert(problems, `{KEYS.MotherPercent} has to be a whole number {limits}`)
	end
	return table.freeze({
		mother = isOn(KEYS.Mother, before.mother, FACTORY.mother),
		motherChance = chance,
		sam = isOn(KEYS.Sam, before.sam, FACTORY.sam),
		bed = isOn(KEYS.Bed, before.bed, FACTORY.bed),
		goldenHour = isOn(KEYS.GoldenHour, before.goldenHour, FACTORY.goldenHour),
	}),
		problems
end

-- What a client is told of `values`, or nil with nothing off that it shows.
function SwitchRules.offOf(values: Values): Switches.Off?
	if values.sam and values.bed then
		return nil
	end
	return table.freeze({
		Sam = if values.sam then nil else true,
		Bed = if values.bed then nil else true,
	})
end

return SwitchRules
