--!strict
-- Strays: after every other night a Common of the next biome sleeps at the end of each biome but the last
-- one, for who dares to go that far (spec 007, J1). One that nobody caught goes with the night after, so
-- there are never two asleep in a biome, nor one when a star falls. It is a young one, Small and with no mutation: worth less and easier to carry.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Night)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

-- What Strays asks of Beasts: to make one that wandered into `biome`, and to take away one that still
-- sleeps; one that somebody has stays theirs.
export type Hooks = {
	read spawn: (speciesId: string, point: WorldLayout.Point, biome: string) -> string,
	read vanish: (beastId: string) -> (),
}

-- A biome, the species that wanders into it and where none of its beasts may sleep.
type Host = { read biome: string, read species: string, read blocked: { WorldLayout.Zone } }

local SCOPE = "Beasts"
local BAND = table.freeze({ from = Config.StrayFrom, to = Config.StrayTo })

local Strays = {}

local ctx: Context.ServerContext
local hooks: Hooks
local rng: Random
local hosts: { Host } = {}
-- The last stray of each biome. No other module writes it.
local last: { [string]: string } = {}

-- The Common of `biome`.
local function commonOf(biome: string): string?
	for _, species in BeastRegistry.inBiome(biome) do
		if species.rarity == "Common" then
			return species.id
		end
	end
	return nil
end

-- Takes away the last stray of `host`, if nobody caught it.
local function clear(host: Host)
	local old = last[host.biome]
	if old then
		last[host.biome] = nil
		hooks.vanish(old)
	end
end

-- Brings a stray to `host`. When no point can be drawn there is none until the next time, and the failure is
-- counted.
local function bring(host: Host)
	local drawn, point = pcall(SpawnRules.drawClear, rng, host.biome, BAND, host.blocked)
	if not drawn then
		Log.count(SCOPE, "stray_failed")
		Log.warn(SCOPE, `no point for the stray of {host.biome}: {point}`)
		return
	end
	last[host.biome] = hooks.spawn(host.species, point, host.biome)
end

-- Stores the context and what Strays asks of Beasts. Must not yield.
function Strays.init(context: Context.ServerContext, beastHooks: Hooks)
	ctx, hooks = context, beastHooks
end

-- Works out which beast wanders where and follows the dawns until `trove` is cleaned. Without the nights,
-- as in a spec that boots Beasts alone, none comes.
function Strays.start(trove: Packages.Trove)
	local night: Context.NightService? = ctx.Night
	if night == nil then
		return
	end
	local seed, order = SpawnRules.seedOf(ctx.deps), WorldLayout.biomes()
	rng = SpawnRules.rngFor(seed, "Meadow", "strays")
	for index, biome in order do
		local from = order[index + 1]
		local species = if from then commonOf(from) else nil
		if species then
			local blocked = SpawnRules.blocked(seed, biome)
			table.insert(hosts, { biome = biome, species = species, blocked = blocked })
		end
	end
	trove:Connect(night.Dawned, function(index: number)
		for _, host in hosts do
			clear(host)
			if NightRules.bringsStray(index) then
				bring(host)
			end
		end
	end)
end

return Strays
