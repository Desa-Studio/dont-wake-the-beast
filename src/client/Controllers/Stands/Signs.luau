--!strict
-- Signs: what the sign of each stand says of the player now: what comes next, how it changes and what it
-- costs, so that nobody has to open the window to know whether it is worth it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BiomePrices = require(ReplicatedStorage.Shared.Config.BiomePrices)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)

type ClientContext = ClientContext.ClientContext

local TEXTS = Copy.Hud.Stands
-- Reason: Config/Upgrades is a record of the six upgrades; read here by their names.
local CONFIGS = (Upgrades :: any) :: { [string]: Upgrades.UpgradeConfig }

-- Something the next step asks for: its icon, how much, and whether the player has it.
export type Cost = { read icon: string, read text: string, read met: boolean }

-- What a sign says: two lines and the costs, none when there is nothing left to get.
export type Content = { read name: string, read change: string, read costs: { Cost } }

local Signs = {}

local function coins(ctx: ClientContext, price: number): Cost
	return {
		icon = "Coin",
		text = Format.shortUp(price),
		met = ctx.EconomyControls.coins() >= price,
	}
end

-- The cheapest upgrade the player may buy next, whether they can pay it or not.
local function upgrades(ctx: ClientContext): Content
	-- Reason: the levels are a record of the six upgrades; read here by their names.
	local levels = (ctx.EconomyControls.upgrades() :: any) :: { [string]: number }
	local best: Economy.UpgradeName?, bestPrice = nil, math.huge
	for _, name in Economy.UpgradeNames do
		local price = UpgradeRules.price(name, levels[name])
		local isLocked = CONFIGS[name].NeedsCart and ctx.ProgressControls.carts() == 0
		if price and price < bestPrice and not isLocked then
			best, bestPrice = name, price
		end
	end
	if best == nil then
		return { name = Copy.Panels.Upgrades.Title, change = TEXTS.Max, costs = {} }
	end
	local level = levels[best]
	return {
		name = CONFIGS[best].DisplayName,
		change = string.format(TEXTS.Level, level, level + 1),
		costs = { coins(ctx, bestPrice) },
	}
end

-- The treadmill the next rebirth gives.
local function rebirth(ctx: ClientContext): Content
	local done = ctx.ProgressControls.rebirths()
	local step = RebirthRules.next(done)
	if step == nil then
		return { name = TEXTS.Treadmill, change = TEXTS.Max, costs = {} }
	end
	local serverTime = ctx.deps.serverTime
	local speed: Cost = {
		icon = "Speed",
		text = Format.shortUp(step.Speed),
		met = ctx.ProgressControls.speedAt(if serverTime then serverTime() else 0) >= step.Speed,
	}
	return {
		name = TEXTS.Treadmill,
		change = string.format(TEXTS.Level, done, done + 1),
		costs = { speed, coins(ctx, step.Coins) },
	}
end

-- How full the pen is and the room its next level gives.
local function pen(ctx: ClientContext): Content
	local economy = ctx.EconomyControls
	local capacity, level = economy.penCapacity(), economy.upgrades().Pen
	local count = string.format(TEXTS.Beasts, #economy.pen(), capacity)
	local price = UpgradeRules.price("Pen", level)
	if price == nil then
		return { name = count, change = TEXTS.Max, costs = {} }
	end
	local room = UpgradeRules.penCapacity(level + 1)
	return {
		name = count,
		change = string.format(TEXTS.Spaces, capacity, room),
		costs = { coins(ctx, price) },
	}
end

-- The first biome the player has not opened.
local function biomes(ctx: ClientContext): Content
	for _, biome in WorldLayout.biomes() do
		if not ctx.BiomeControls.isOpen(biome) then
			return {
				name = biome,
				change = TEXTS.Next,
				costs = { coins(ctx, BiomePrices[biome]) },
			}
		end
	end
	return { name = Copy.Panels.Biomes, change = TEXTS.AllOpen, costs = {} }
end

local READERS: { [string]: (ctx: ClientContext) -> Content } =
	{ Upgrades = upgrades, Rebirth = rebirth, Pen = pen, Biomes = biomes }
table.freeze(READERS)

-- What the sign of `panel` says now. Throws for a panel without a stand.
function Signs.read(ctx: ClientContext, panel: ClientContext.PanelName): Content
	local read = READERS[panel]
	if read == nil then
		error(`Signs: {panel} has no stand`, 2)
	end
	return read(ctx)
end

return Signs
