--!strict
-- Gift: what a gift code gives, the codes as the server reads them from the live config and what tells
-- of a change in them (spec 007, I1). No code is written in this repository.
local Packages = require(script.Parent.Packages)

-- What a code or a friend gives: whole coins and Second Chances, none with 0.
export type Gift = { read coins: number, read chances: number }

-- One code of the live config, once checked. `share` is how many hundredths of the coins of the next
-- rebirth it pays; both instants are Unix time.
export type CodeEntry = {
	read share: number,
	read chances: number,
	read startsAt: number,
	read endsAt: number,
}

-- The codes there are, by the code itself as Rules/CodeRules.normalize writes it.
export type Book = { [string]: CodeEntry }

-- Where the codes live: Infra/LiveConfig in the game.
export type CodeSource = {
	-- What is published now. Yields and may throw.
	-- Reason: whoever edits the live config may write anything there; Rules/CodeRules checks it.
	read read: () -> unknown,
	-- Fires when something new was published.
	read Changed: Packages.Signal<>,
}

return {}
