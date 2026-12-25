--!strict
-- Asked: what the arrow leads to for who asked for the way once the tutorial is over (R011-AK): for how long,
-- what ends it and, for a beast of a kind, whether it was lost on the way. TutorialView draws it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)
local Lead = require(script.Parent.Lead)

type ClientContext = ClientContext.ClientContext

-- How long it leads: to any beast, enough to cross the plaza; to one of a kind, which may sleep at the far end
-- of its biome, until they are there; and to something at home or a giant, to come back from a biome.
local BEAST_SECONDS = 30
local KIND_SECONDS = 120
local HOME_SECONDS = 60
-- How often it looks for where that is: few looks for a list of every beast.
local LOOK_SECONDS = 0.5
-- So near to a beast, over the ground, the player is there.
local THERE_STUDS = 7
-- For how long it still points to where a beast was that is there no more: at dawn others are born at once.
local GONE_SECONDS = 3

export type Asked = {
	read place: Goal.Place,
	read beasts: Tutorial.Wanted,
	-- Whether what they were led to do is already done; nil when nothing but the rest ends it.
	read isDone: (() -> boolean)?,
	left: number,
	untilLook: number,
	target: Vector3?,
	-- The last beast it led to, how far the player was from it then and for how long it has not been there.
	seen: ClientContext.NearBeast?,
	seenFrom: number,
	goneFor: number,
}

-- Hears that the beast is lost: another player took it, or it is just gone.
export type OnLost = (isTaken: boolean) -> ()

local Asked = {}

-- Whether `beasts` asks for some kind of beast, and not for any.
local function isKind(beasts: Tutorial.Wanted): boolean
	return beasts.species ~= nil
		or beasts.rarity ~= nil
		or beasts.biome ~= nil
		or beasts.isEpic == true
		or beasts.isMutant == true
end

-- What begins to lead to `place`.
function Asked.new(place: Goal.Place, beasts: Tutorial.Wanted, isDone: (() -> boolean)?): Asked
	local seconds = if place ~= "Beast"
		then HOME_SECONDS
		elseif isKind(beasts) then KIND_SECONDS
		else BEAST_SECONDS
	return {
		place = place,
		beasts = beasts,
		isDone = isDone,
		left = seconds,
		untilLook = 0,
		target = nil,
		seen = nil,
		seenFrom = 0,
		goneFor = 0,
	}
end

-- Whether another player carries the beast `id`.
local function isTaken(ctx: ClientContext, id: string): boolean
	for model, carrier in ctx.BeastView.carried() do
		if model:GetAttribute("BeastId") == id then
			return carrier ~= ctx.deps.userId
		end
	end
	return false
end

-- How far the player is from `beast` over the ground.
local function distanceTo(ctx: ClientContext, beast: ClientContext.NearBeast): number
	local ownPosition = ctx.deps.ownPosition
	local here = if ownPosition then ownPosition() else nil
	local ground = Vector3.new(1, 0, 1)
	return if here then ((beast.position - here) * ground).Magnitude else math.huge
end

-- What is left of leading to `last`, which does not sleep there any more, with no other one in sight. Returns
-- whether it still leads. For who walked away from it, it may only be too far to be on this client.
local function missBeast(
	asked: Asked,
	ctx: ClientContext,
	last: ClientContext.NearBeast,
	onLost: OnLost
): boolean
	if isTaken(ctx, last.id) then
		onLost(true)
		return false
	elseif asked.goneFor == 0 and distanceTo(ctx, last) > asked.seenFrom then
		asked.seen = nil
		asked.target = Lead.beastPlace(nil, asked.beasts)
		return true
	end
	asked.goneFor += LOOK_SECONDS
	if asked.goneFor > GONE_SECONDS then
		onLost(false)
		return false
	end
	return true
end

-- Looks for the beast again and points there. Returns whether it still leads to one.
local function lookForBeast(asked: Asked, ctx: ClientContext, onLost: OnLost): boolean
	local last, near = asked.seen, Lead.nearestBeast(ctx, asked.beasts)
	local isOfKind = isKind(asked.beasts)
	if near == nil and last and isOfKind then
		return missBeast(asked, ctx, last, onLost)
	elseif near and last and near.id ~= last.id and isOfKind and isTaken(ctx, last.id) then
		onLost(true)
	end
	asked.seen, asked.goneFor = near, 0
	asked.target = Lead.beastPlace(near, asked.beasts)
	if near then
		asked.seenFrom = distanceTo(ctx, near)
	end
	return not (isOfKind and near ~= nil and asked.seenFrom < THERE_STUDS)
end

-- Whether the player is at something else: they hold a beast, train or have a window open at home.
local function isBusy(asked: Asked, ctx: ClientContext): boolean
	return #ctx.TripControls.cargo() > 0
		or ctx.ProgressControls.training() ~= nil
		or (asked.place ~= "Beast" and ctx.PanelControls.current() ~= nil)
end

-- Goes on for `seconds`. Returns whether it still leads: until its time is up, the player is there or at something
-- else, what they were led to do is done or the beast is gone.
function Asked.step(asked: Asked, ctx: ClientContext, seconds: number, onLost: OnLost): boolean
	asked.left -= seconds
	asked.untilLook -= seconds
	if asked.left <= 0 or isBusy(asked, ctx) then
		return false
	elseif asked.untilLook > 0 then
		return true
	end
	asked.untilLook = LOOK_SECONDS
	if asked.isDone and asked.isDone() then
		return false
	elseif asked.place == "Beast" then
		return lookForBeast(asked, ctx, onLost)
	end
	asked.target = Lead.find(ctx, asked.place, asked.beasts)
	return true
end

return Asked
