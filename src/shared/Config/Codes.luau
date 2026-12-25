--!strict
-- Codes: the limits of the gift codes (spec 007, I1). The codes themselves are not here nor anywhere in
-- this repository, which is public: they live in the live config of Roblox under `ConfigKey`, and
-- docs/codigos.md says how to write one.

export type CodesConfig = {
	-- The key of the live config: a JSON object with an entry per code.
	read ConfigKey: string,
	-- How long a code is, in letters and digits. A short one would be found by trying.
	read MinLength: number,
	read MaxLength: number,
	-- How many codes the live config may hold; a profile remembers more than that (`MaxRemembered`), so
	-- it never forgets one that still works.
	read MaxCodes: number,
	read MaxRemembered: number,
	-- The most hundredths of the next rebirth that the codes of one moment pay together, and the most
	-- Second Chances one gives.
	read MaxShare: number,
	read MaxChances: number,
	-- After `Guesses` wrong codes in GuessSeconds, the player waits for the rest of them.
	read Guesses: number,
	read GuessSeconds: number,
	-- How soon the live config is read again after a read that failed.
	read RetrySeconds: number,
}

local Codes: CodesConfig = table.freeze({
	ConfigKey = "gift_codes",
	MinLength = 6,
	MaxLength = 20,
	MaxCodes = 20,
	MaxRemembered = 50,
	MaxShare = 3,
	MaxChances = 2,
	Guesses = 5,
	GuessSeconds = 60,
	RetrySeconds = 30,
})

return Codes
