--!strict
-- OwnHaul: what the way home of the local player is made of now, for HaulRules: their Speed, the delivery
-- zone of their own plot, their cart, their upgrades and everything they carry. The mark over a beast
-- (World/WeightIndicator), what training is for (Hud/TrainingGoal) and the arrows that lead to a beast
-- (TutorialView/Lead, Hud/BeastFinder) all ask here, so that all of them count the same player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local OwnPlot = require(script.Parent.OwnPlot)

type ClientContext = ClientContext.ClientContext

-- The Speed of a new player, while the server has sent none or sent one that is not a number.
local NEW_PLAYER_SPEED = 0

local OwnHaul = {}

-- The Speed the server sent for the local player: that of a new player while it is missing or is
-- not a finite number of 0 or more (NaN compares false).
local function speedOf(speed: unknown): number
	return if type(speed) == "number"
			and speed >= 0
			and speed < math.huge
		then speed
		else NEW_PLAYER_SPEED
end

-- The size of each beast the local player carries, by its id, as the server shows it on its model.
local function sizesOf(ctx: ClientContext): { [string]: Beast.Size }
	local sizes: { [string]: Beast.Size } = {}
	for model, carrier in ctx.BeastView.carried() do
		local id = model:GetAttribute("BeastId")
		local value = model:GetAttribute(CreatureView.SizeAttribute)
		local size = SizeRules.read(if type(value) == "string" then value else nil)
		if carrier == ctx.deps.userId and type(id) == "string" and size then
			sizes[id] = size
		end
	end
	return sizes
end

-- The beasts the local player carries, in their arms or in their cart, with their bars at `now`.
local function ridersOf(ctx: ClientContext, now: number): { HaulRules.Rider }
	local riders: { HaulRules.Rider } = {}
	local cargo = ctx.TripControls.cargo()
	local sizes: { [string]: Beast.Size } = if #cargo > 0 then sizesOf(ctx) else {}
	for _, bar in cargo do
		-- A species this client does not know, after an update of the server, has no weight here.
		if BeastRegistry.has(bar.species) then
			local rider: HaulRules.Rider = {
				species = bar.species,
				size = sizes[bar.id],
				sleep = SleepRules.meterAt(bar, now),
			}
			table.insert(riders, rider)
		end
	end
	return riders
end

-- The way home the local player would make now, or nil while they have no plot to go to.
function OwnHaul.of(ctx: ClientContext): HaulRules.Haul?
	local plot = OwnPlot.layout(ctx)
	if plot == nil then
		return nil
	end
	local serverTime = ctx.deps.serverTime
	local now = if serverTime then serverTime() else 0
	local cart, levels = ctx.CartControls.view(), ctx.EconomyControls.upgrades()
	-- One that waits while they train comes with them: what they train for counts with it.
	local inCart = cart ~= nil and (cart.mode == "out" or cart.isResting)
	return {
		home = plot.delivery.center,
		speed = speedOf(ctx.ClientState.get("speed")),
		inCart = inCart,
		riders = ridersOf(ctx, now),
		calms = ctx.TripControls.calmCharges(),
		cage = if inCart then ctx.CartControls.cageAt(now) or 0 else 0,
		softGrip = UpgradeRules.effect("SoftGrip", levels.SoftGrip),
		suspension = UpgradeRules.effect("Suspension", levels.Suspension),
	}
end

-- The way home of the next beast the local player goes for, or nil while they have no plot. Who carries something
-- takes it home first, where the delivery zone fills the Calms and mends the cage.
function OwnHaul.next(ctx: ClientContext): HaulRules.Haul?
	local haul = OwnHaul.of(ctx)
	if haul == nil or #haul.riders == 0 then
		return haul
	end
	local cart = ctx.CartControls.view()
	local fresh: any = table.clone(haul) -- Reason: the same haul with what a delivery changes.
	fresh.riders = {}
	fresh.calms = UpgradeRules.calmCharges(ctx.EconomyControls.upgrades().CalmKit)
	fresh.cage = if haul.inCart and cart then cart.cageMax else 0
	return fresh
end

return OwnHaul
