--!strict
-- Tests for GoldenHourRules: the hour of every Saturday in which every night is special is the same one for every
-- server, and moves nothing else of the night (spec 012, AS).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.GoldenHour)
local Night = require(ReplicatedStorage.Shared.Config.Night)
local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Saturday 2026-12-26 at 19:00 UTC, by os.time.
local SATURDAY = os.time({ year = 2026, month = 12, day = 26, hour = 19, min = 0, sec = 0 })
local HOUR, DAY, WEEK = 3600, 86400, 7 * 86400

describe("GoldenHourRules.spanOf", function()
	it("is the one of this Saturday until it ends, and then that of the next", function()
		for _, now in { SATURDAY - 5 * DAY, SATURDAY - 1, SATURDAY, SATURDAY + HOUR - 1 } do
			expect({ GoldenHourRules.spanOf(now) }).toEqual({ SATURDAY, SATURDAY + HOUR })
		end
		expect({ GoldenHourRules.spanOf(SATURDAY + HOUR) }).toEqual({
			SATURDAY + WEEK,
			SATURDAY + WEEK + HOUR,
		})
	end)

	it("begins and ends as a night falls", function()
		local startsAt, endsAt = GoldenHourRules.spanOf(SATURDAY)
		expect({ startsAt % Night.EverySeconds, endsAt % Night.EverySeconds }).toEqual({ 0, 0 })
	end)
end)

describe("GoldenHourRules.phaseAt", function()
	it("is told from the day before, and is over as it ends", function()
		expect(GoldenHourRules.phaseAt(SATURDAY - Config.TellSeconds - 1)).toBeNil()
		expect(GoldenHourRules.phaseAt(SATURDAY - Config.TellSeconds)).toBe("Soon")
		expect(GoldenHourRules.phaseAt(SATURDAY - 1)).toBe("Soon")
		expect(GoldenHourRules.phaseAt(SATURDAY)).toBe("On")
		expect(GoldenHourRules.phaseAt(SATURDAY + HOUR - 1)).toBe("On")
		expect(GoldenHourRules.phaseAt(SATURDAY + HOUR)).toBeNil()
	end)
end)

-- The nights of `weeks` hours, one after the other.
local function nights(weeks: number): { number }
	local found = {}
	for week = 0, weeks - 1 do
		local first = (SATURDAY + week * WEEK) / Night.EverySeconds
		for index = first, first + HOUR / Night.EverySeconds - 1 do
			table.insert(found, index)
		end
	end
	return found
end

describe("The nights of the Golden Hour", function()
	it("are all special, and none of them lasts longer or less than it was to", function()
		for _, index in nights(52) do
			local usual, special = NightRules.kindOf(index), NightRules.kindOf(index, true)
			expect(special).toBe(if usual == "Normal" then "Golden" else usual)
			local startsAt, endsAt = NightRules.spanOf(index)
			local moment = NightRules.at(startsAt + 1, true)
			expect({ moment.kind, moment.startsAt, moment.endsAt }).toEqual({
				special,
				startsAt,
				endsAt,
			})
		end
	end)

	it("are as ever with it off, and out of it with it on", function()
		local first = SATURDAY / Night.EverySeconds
		for _, index in nights(4) do
			expect(NightRules.kindOf(index, false)).toBe(NightRules.kindOf(index))
		end
		for index = first - 200, first - 1 do
			expect(NightRules.kindOf(index, true)).toBe(NightRules.kindOf(index))
		end
		for index = first + 12, first + 200 do
			expect(NightRules.kindOf(index, true)).toBe(NightRules.kindOf(index))
		end
	end)

	it(
		"bring more mutated beasts than any other from the first second of it to the last",
		function()
			expect(Config.Factor).toBeGreaterThan(Night.GoldenFactor)
			for _, at in { SATURDAY, SATURDAY + 1000, SATURDAY + HOUR - 1 } do
				expect(NightRules.mutationFactor(at, true)).toBe(Config.Factor)
				expect(NightRules.mutationFactor(at)).toBeLessThan(Config.Factor)
			end
			for _, at in { SATURDAY - 1, SATURDAY + HOUR } do
				expect(NightRules.mutationFactor(at, true)).toBe(NightRules.mutationFactor(at))
			end
		end
	)
end)
