--!strict
-- A profile as version 1 of the game saved it: one plain beast and one with a mutation.
-- ProfileRules.migrate has to keep reading this shape for as long as a player may still have it;
-- the version that replaces it adds its own fixture and leaves this one as it is.

-- Reason: saved data is plain tables, whatever the Profile type says today.
type Saved = { [string]: any }

-- Returns a new copy on every call, because a migration changes the table it is given.
return function(): Saved
	return {
		version = 1,
		createdAt = 1765497600,
		beasts = {
			{ species = "meadow_common" },
			{ species = "meadow_common", mutation = "Golden" },
		},
	}
end
