--!strict
-- Economy: the shared types of the pen, its coins and the upgrades bought with them.
local Beast = require(script.Parent.Beast)

-- One beast of a pen, as the profile keeps it and the clients see it.
export type PenEntry = { read species: string, read mutation: Beast.Mutation? }

-- The coins on a pen as a function of time: `at` is server time (decision D63).
export type Uncollected = { read value: number, read at: number, read rate: number }

export type UpgradeName = "Pen" | "Feeder" | "CalmKit" | "SoftGrip" | "Cage" | "Suspension"

-- The level of every upgrade, from 0 to its MaxLevel in Config/Upgrades.
export type UpgradeLevels = {
	Pen: number,
	Feeder: number,
	CalmKit: number,
	SoftGrip: number,
	Cage: number,
	Suspension: number,
}

-- Why the coins changed: what the economy event of Wallet carries.
export type CoinReason = "collect" | "sell" | "upgrade" | "dev" | "rebirth" | "drink"

-- Every upgrade, in the order the upgrades panel lists them.
local UpgradeNames: { UpgradeName } =
	{ "Pen", "Feeder", "CalmKit", "SoftGrip", "Cage", "Suspension" }
table.freeze(UpgradeNames)

return { UpgradeNames = UpgradeNames }
