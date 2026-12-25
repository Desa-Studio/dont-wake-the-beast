--!strict
-- Switches: the keys of the live config that turn something off, or down, without publishing the game (spec
-- 011, AD). docs/interruptores.md says how to use them. A key that is not there leaves the game as it comes: with
-- all of it on, but the Golden Hour (spec 012, AS).

export type SwitchesConfig = {
	-- Each is a yes or no, but `MotherPercent`: how many of every hundred times a mother comes.
	read Keys: {
		read Mother: string,
		read MotherPercent: string,
		read Sam: string,
		read Bed: string,
		read GoldenHour: string,
	},
	-- The least and the most that one takes, in whole numbers. With 0 no mother comes at all.
	read MotherPercent: { read Min: number, read Max: number },
	-- How soon the live config is read again after a read that failed.
	read RetrySeconds: number,
}

local Switches: SwitchesConfig = table.freeze({
	Keys = table.freeze({
		Mother = "mother_enabled",
		MotherPercent = "mother_percent",
		Sam = "sam_enabled",
		Bed = "bed_enabled",
		GoldenHour = "golden_hour_enabled",
	}),
	MotherPercent = table.freeze({ Min = 0, Max = 60 }),
	RetrySeconds = 30,
})

return Switches
