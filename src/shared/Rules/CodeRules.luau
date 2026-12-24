--!strict
-- CodeRules: reads a gift code as a player types it, checks the codes of the live config, which anybody
-- of the team may write wrong, and says what one gives and to whom (spec 007, I1).
local Config = require(script.Parent.Parent.Config.Codes)
local Rebirth = require(script.Parent.Parent.Config.Rebirth)
local Gift = require(script.Parent.Parent.Types.Gift)

type Book = Gift.Book
type CodeEntry = Gift.CodeEntry

-- Why a code gives nothing, in the words of Infra/Net/RefusalCodes.
export type Refusal = "unknown_code" | "expired" | "already_redeemed"

-- What a share of 1 is of the coins of a rebirth.
local HUNDREDTH = 0.01

local CodeRules = {}

-- What the player typed as the code it stands for: in capitals and without spaces or dashes. nil when no
-- code is written so.
function CodeRules.normalize(typed: string): string?
	-- The length goes first, so that a huge text never reaches the patterns.
	if #typed > 2 * Config.MaxLength then
		return nil
	end
	local code = string.upper((string.gsub(typed, "[%s%-]", "")))
	local isLong = #code >= Config.MinLength and #code <= Config.MaxLength
	return if isLong and string.match(code, "^[A-Z0-9]+$") then code else nil
end

local function isWhole(value: unknown, most: number): boolean
	return type(value) == "number" and value >= 0 and value <= most and value % 1 == 0
end

local function isInstant(value: unknown): boolean
	return type(value) == "number" and value >= 0 and value < math.huge
end

-- One entry of the live config, or what is wrong with it.
-- Reason: the live config holds whatever was written there.
local function readEntry(raw: any): (CodeEntry?, string?)
	if type(raw) ~= "table" then
		return nil, "it is not an object"
	end
	local share, chances = raw.share or 0, raw.chances or 0
	local startsAt = raw.startsAt or 0
	if not isWhole(share, Config.MaxShare) then
		return nil, `"share" is not a whole number from 0 to {Config.MaxShare}`
	elseif not isWhole(chances, Config.MaxChances) then
		return nil, `"chances" is not a whole number from 0 to {Config.MaxChances}`
	elseif share + chances == 0 then
		return nil, "it gives nothing"
	elseif not (isInstant(raw.endsAt) and isInstant(startsAt) and startsAt < raw.endsAt) then
		return nil, `"endsAt" is missing, or is not a Unix time after "startsAt"`
	end
	return { share = share, chances = chances, startsAt = startsAt, endsAt = raw.endsAt }, nil
end

-- The most that the codes of `book` pay together with `entry` at any one moment of it from `now` on. It can
-- only go up where one of them starts, so those are the moments to look at.
local function mostTogether(book: Book, entry: CodeEntry, now: number): number
	local from = math.max(entry.startsAt, now)
	local starts = { from }
	for _, other in book do
		if other.startsAt > from then
			table.insert(starts, other.startsAt)
		end
	end
	local most = 0
	for _, at in starts do
		if at < entry.endsAt then
			local share = entry.share
			for _, other in book do
				if other.startsAt <= at and at < other.endsAt then
					share += other.share
				end
			end
			most = math.max(most, share)
		end
	end
	return most
end

-- The codes of `raw`, what the live config holds under the key of the codes, at `now`, and one line for
-- each entry that was left out. The lines name an entry by its place in the alphabet, never by its code:
-- they go to the console. Codes that at some moment pay more than MaxShare together are left out from the
-- last one in the alphabet, so that a slip there never breaks the pace of the game.
-- Reason: `raw` is whatever was written there.
function CodeRules.read(raw: unknown, now: number): (Book, { string })
	local book: Book, problems: { string } = {}, {}
	if raw == nil then
		return book, problems
	elseif type(raw) ~= "table" then
		return book, { "the gift codes are not a JSON object" }
	end
	local names: { string } = {}
	for name in raw :: { [any]: any } do
		table.insert(names, tostring(name))
	end
	table.sort(names)
	local count = 0
	for index, name in names do
		local code = CodeRules.normalize(name)
		local entry, problem = readEntry((raw :: { [any]: any })[name])
		if code == nil then
			local limits = `{Config.MinLength} to {Config.MaxLength}`
			problem = `the code is not {limits} letters and digits`
		elseif book[code] then
			problem = "the code is there twice"
		elseif count >= Config.MaxCodes then
			problem = `there are more than {Config.MaxCodes}`
		elseif entry and mostTogether(book, entry, now) > Config.MaxShare then
			problem = `the codes pay more than {Config.MaxShare} hundredths together`
		end
		if code and entry and problem == nil then
			book[code] = entry
			count += 1
		else
			table.insert(problems, `gift code {index} of {#names} left out: {problem}`)
		end
	end
	return book, problems
end

-- Why the player who already redeemed `redeemed` gets nothing for `code` at `now`; nil when they do. A
-- code that has not started answers as one that does not exist, so that nobody finds it early.
function CodeRules.refusalOf(book: Book, code: string, redeemed: { string }, now: number): Refusal?
	if table.find(redeemed, code) then
		return "already_redeemed"
	end
	local entry = book[code]
	if entry == nil or now < entry.startsAt then
		return "unknown_code"
	end
	return if now >= entry.endsAt then "expired" else nil
end

-- What `entry` gives a player who did `rebirths`: always the same for the same rebirths.
function CodeRules.giftOf(entry: CodeEntry, rebirths: number): Gift.Gift
	local step = Rebirth.Steps[math.min(rebirths + 1, #Rebirth.Steps)]
	local coins = math.floor(step.Coins * entry.share * HUNDREDTH)
	return { coins = coins, chances = entry.chances }
end

-- The codes of `redeemed` with `code` added, in a new list of MaxRemembered at most. Those forgotten are
-- the oldest that `book` does not have any more: no code that still works is forgotten, as a book holds
-- fewer than the profile remembers.
function CodeRules.remember(redeemed: { string }, code: string, book: Book): { string }
	local kept = table.clone(redeemed)
	table.insert(kept, code)
	local index = 1
	while #kept > Config.MaxRemembered and index < #kept do
		if book[kept[index]] then
			index += 1
		else
			table.remove(kept, index)
		end
	end
	return kept
end

return CodeRules
