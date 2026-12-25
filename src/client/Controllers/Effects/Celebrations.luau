--!strict
-- Celebrations: which burst each moment of the player plays, and where: a capture where the beast
-- lay, a delivery over the pen, the coins from the plate to the player, and the rest on the
-- character. Moments and NetClient say what happened; nothing here works it out.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local MomentsTypes = require(ReplicatedStorage.Shared.Types.Moments)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
local Trip = require(ReplicatedStorage.Shared.Types.Trip)
local OwnPlot = require(script.Parent.Parent.Parent.UI.OwnPlot)
local Theme = require(script.Parent.Parent.Parent.UI.Theme)
local Bursts = require(script.Parent.Bursts)
local Flash = require(script.Parent.Flash)

type ClientContext = ClientContext.ClientContext

-- Where a beast lay, and how long ago it was last seen there.
type Place = { at: Vector3, age: number }

local CART_TAG = "Cart"
local RICH_ORDER = Theme.Rarities[EffectLooks.RichRarity].Order

local Celebrations = {}

local ctx: ClientContext
local detail: Creature.Detail = "High"
-- Where the beasts near the player lie, by id.
local places: { [string]: Place } = {}
local sinceLook = 0
-- The papers still to be thrown for the first beast of the player: how many times, in how long and where.
local waves, untilWave, wavesAt = 0, 0, CFrame.identity

-- The root of the local character, or nil while it has none.
local function ownRoot(): BasePart?
	local rootOf, userId = ctx.deps.rootOf, ctx.deps.userId
	return if rootOf and userId then rootOf(userId) else nil
end

local function remember(id: unknown, at: Vector3)
	if type(id) ~= "string" then
		return
	end
	local place = places[id]
	if place then
		place.at, place.age = at, 0
	else
		places[id] = { at = at, age = 0 }
	end
end

-- Notes where the beasts near the camera and the loose ones lie, and forgets those long gone.
local function look(seconds: number)
	for id, place in places do
		place.age += seconds
		if place.age > EffectLooks.PlaceSeconds then
			places[id] = nil
		end
	end
	for _, near in ctx.BeastView.sleepingNear(BeastLook.MarkDistance) do
		remember(near.id, near.position)
	end
	for model, body in ctx.BeastView.catchable() do
		remember(model:GetAttribute("BeastId"), body.Position)
	end
end

-- Takes the place of a beast of `species` that lay near and is in the cargo now, or nil.
local function takePlace(species: string): Vector3?
	local cargo = ctx.ClientState.get("trip")
	-- Reason: the value crossed the wire; each field is checked before it is used.
	for _, carried: any in if type(cargo) == "table" then cargo :: { any } else {} do
		local id = if type(carried) == "table" then carried.id else nil
		local place = if type(id) == "string" then places[id] else nil
		if place and carried.species == species then
			places[id] = nil
			return place.at
		end
	end
	return nil
end

local function onCaptured(species: string)
	local at, root = takePlace(species), ownRoot()
	if at then
		Bursts.play("Poof", CFrame.new(at))
	elseif root then
		-- It was never seen lying: it is in the arms now.
		Bursts.play("Poof", root.CFrame * CFrame.new(EffectLooks.HeldOffset))
	end
end

-- The colour of the papers for `entry`: that of its mutation, or that of a rarity from Rare up.
local function colorOf(entry: Economy.PenEntry): Color3?
	local mutation = entry.mutation
	local mutated = if mutation then BeastLook.Mutations[mutation] else nil
	if mutated then
		return mutated.Accent
	end
	local rarity = Theme.Rarities[BeastRegistry.get(entry.species).rarity]
	if rarity.Order < RICH_ORDER then
		return nil
	end
	local face = rarity.Face.Keypoints
	return face[math.ceil(#face / 2)].Value
end

-- Throws the papers of a delivery over the own pen, for the best beast of it: a full cart is one party, not
-- six.
local function onPartied(party: MomentsTypes.Party)
	local layout = OwnPlot.layout(ctx)
	if layout then
		local at = CFrame.new(layout.pen.x, EffectLooks.ConfettiHeight, layout.pen.z)
		Bursts.play("Confetti", at, colorOf(party.best))
		if party.isFirst then
			waves, untilWave = EffectLooks.FirstWaves - 1, EffectLooks.FirstWaveSeconds
			wavesAt = at
		end
		local mutation = party.best.mutation
		if mutation and party.isPremiere then
			ctx.Effects.burst(mutation, CFrame.new(layout.pen.x, 1, layout.pen.z))
		end
	end
end

local function onCollected(coins: number, inPerson: boolean)
	local layout, root = OwnPlot.layout(ctx), ownRoot()
	if not inPerson or layout == nil or root == nil then
		return
	end
	local plate = layout.plate.center
	local more = math.floor(math.log10(math.max(1, coins)) * EffectLooks.CoinsPerDigit)
	local count = math.min(EffectLooks.CoinsMin + more, EffectLooks.CoinsMax)
	Bursts.play("CoinFly", CFrame.new(plate.x, 1, plate.z), nil, { root = root, count = count })
end

-- Plays `name` on the local character and along with it.
local function onCharacter(name: string)
	local root = ownRoot()
	if root then
		Bursts.play(name, root.CFrame, nil, { root = root })
	end
end

local function onRebirthed()
	onCharacter("Rebirth")
	if detail == "High" then
		Flash.play()
	end
end

-- The body of the local player's cart when one of their beasts rides in it, or nil.
local function loadedCart(): BasePart?
	local me, rides = ctx.deps.userId, false
	for model, carrier in ctx.BeastView.carried() do
		rides = rides or (carrier == me and model:GetAttribute("CartSlot") ~= nil)
	end
	for _, cart in if rides then CollectionService:GetTagged(CART_TAG) else {} do
		local body = cart:FindFirstChild("Body")
		if cart:GetAttribute("OwnerUserId") == me and body and body:IsA("BasePart") then
			return body
		end
	end
	return nil
end

-- Wraps in a bubble the beast that fell asleep again, in the arms or in the cart.
local function wrapBeast()
	local cart, root = loadedCart(), ownRoot()
	if cart then
		Bursts.play("Rescue", cart.CFrame, nil, { root = cart, size = EffectLooks.BubbleCart })
	elseif root then
		local held = root.CFrame * CFrame.new(EffectLooks.HeldOffset)
		Bursts.play("Rescue", held, nil, { root = root, size = EffectLooks.BubbleArms })
	end
end

local function onPurchase(notice: Shop.PurchaseNotice)
	if notice.outcome == "rescued" or notice.outcome == "first" then
		wrapBeast()
	end
end

-- Throws a second cloud of papers, over the delivery zone, for a beast that got home by a hair; wraps the one
-- another player calmed, and has who calmed it glow. Who got away from a mother has papers over them.
local function onNoticed(notice: Trip.Notice)
	local layout = OwnPlot.layout(ctx)
	if notice.kind == "close" and layout then
		local center = layout.delivery.center
		Bursts.play("Confetti", CFrame.new(center.x, EffectLooks.ConfettiHeight, center.z))
	elseif notice.kind == "guard" and notice.event == "outran" then
		onCharacter("Confetti")
	elseif notice.kind == "helped" then
		wrapBeast()
	elseif notice.kind == "thanked" then
		onCharacter("Glow")
	end
end

-- Stars fly off the player a wild beast rammed.
function Celebrations.hit()
	onCharacter("Hit")
end

-- Listens to every moment worth celebrating; `trove` owns the connections.
function Celebrations.start(context: ClientContext, trove: Packages.Trove)
	ctx = context
	local moments = ctx.Moments
	trove:Connect(moments.Captured, onCaptured)
	trove:Connect(moments.Partied, onPartied)
	trove:Connect(moments.Collected, onCollected)
	trove:Connect(moments.Upgraded, function()
		onCharacter("Glow")
	end)
	trove:Connect(moments.SpeedStep, function()
		onCharacter("Glow")
	end)
	trove:Connect(moments.Rebirthed, onRebirthed)
	trove:Connect(ctx.NetClient.PurchaseNoticed, onPurchase)
	trove:Connect(ctx.NetClient.Noticed, onNoticed)
end

-- Looks, a few times per second, at where the beasts lie.
function Celebrations.step(seconds: number)
	if waves > 0 then
		untilWave -= seconds
		if untilWave <= 0 then
			waves, untilWave = waves - 1, EffectLooks.FirstWaveSeconds
			Bursts.play("Confetti", wavesAt)
		end
	end
	-- Only the cloud of a capture asks where a beast lay, and `Low` has none.
	if detail == "Low" then
		return
	end
	sinceLook += seconds
	if sinceLook >= BeastLook.ViewCheckSeconds then
		look(sinceLook)
		sinceLook = 0
	end
end

-- How much shows from now on: `Low` has no flash.
function Celebrations.setDetail(wanted: Creature.Detail)
	detail = wanted
	if wanted == "Low" then
		table.clear(places)
		Flash.stop()
	end
end

return Celebrations
