--!strict
-- Upgrades: what each upgrade bought with coins does per level and what each level costs
-- (decision D65). Levels and effects come from the spec; the prices are starting values.

export type UpgradeConfig = {
	-- The name and the effect of one level, as the upgrades panel shows them.
	read DisplayName: string,
	read EffectText: string,
	read MaxLevel: number,
	-- What each level adds; Rules/UpgradeRules says to what.
	read Step: number,
	-- The price of each level, from level 1 to MaxLevel.
	read Prices: { number },
	-- Whether it can be bought only by a player who has a cart.
	read NeedsCart: boolean,
}

export type UpgradesConfig = {
	read Pen: UpgradeConfig,
	read Feeder: UpgradeConfig,
	read CalmKit: UpgradeConfig,
	read SoftGrip: UpgradeConfig,
	read Cage: UpgradeConfig,
	read Suspension: UpgradeConfig,
}

-- Every upgrade, and nothing else: it is walked with Types/Economy.UpgradeNames. MaxLevel is the
-- number of prices.
local Upgrades: UpgradesConfig = table.freeze({
	Pen = table.freeze({
		DisplayName = "Pen",
		EffectText = "+5 pen space",
		MaxLevel = 4,
		Step = 5,
		Prices = table.freeze({ 400, 1200, 3600, 10000 }),
		NeedsCart = false,
	}),
	Feeder = table.freeze({
		DisplayName = "Feeder",
		EffectText = "+10% coins",
		MaxLevel = 5,
		Step = 0.1,
		Prices = table.freeze({ 100, 300, 900, 2700, 8000 }),
		NeedsCart = false,
	}),
	CalmKit = table.freeze({
		DisplayName = "Calm Kit",
		EffectText = "+1 Calm charge",
		MaxLevel = 3,
		Step = 1,
		Prices = table.freeze({ 150, 600, 2400 }),
		NeedsCart = false,
	}),
	SoftGrip = table.freeze({
		DisplayName = "Soft Grip",
		EffectText = "Sleep drains 5% slower",
		MaxLevel = 5,
		Step = 0.05,
		Prices = table.freeze({ 120, 360, 1080, 3240, 9720 }),
		NeedsCart = false,
	}),
	-- Cage and Suspension stay locked until the player has a cart, so they cost what a player of the
	-- second rebirth makes (decision D82).
	Cage = table.freeze({
		DisplayName = "Cage",
		EffectText = "+25 cage health",
		MaxLevel = 5,
		Step = 25,
		Prices = table.freeze({ 2000, 6000, 18000, 54000, 162000 }),
		NeedsCart = true,
	}),
	Suspension = table.freeze({
		DisplayName = "Suspension",
		EffectText = "Bumps hurt 10% less",
		MaxLevel = 5,
		Step = 0.1,
		Prices = table.freeze({ 1500, 4500, 13500, 40500, 121500 }),
		NeedsCart = true,
	}),
})

return Upgrades
