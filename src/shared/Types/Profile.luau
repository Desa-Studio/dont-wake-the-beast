--!strict
-- Profile: the saved data of one player. Its template and migrations live in Rules/ProfileRules.

export type Profile = {
	version: number,
	createdAt: number,
	beasts: { { species: string, mutation: string? } },
}

return {}
