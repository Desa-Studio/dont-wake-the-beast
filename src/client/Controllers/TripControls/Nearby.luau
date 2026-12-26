--!strict
-- Nearby: whom a press of Calm would help, of the players around the local one (decision D58), and whether they
-- need it. Only TripControls uses it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local HelpRules = require(ReplicatedStorage.Shared.Rules.HelpRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

local Nearby = {}

-- The nearest player other than the local one who carries a beast, within CalmDistance; nil without any.
function Nearby.carrier(ctx: ClientContext.ClientContext): number?
	local ownPosition, rootOf = ctx.deps.ownPosition, ctx.deps.rootOf
	local here = if ownPosition then ownPosition() else nil
	if here == nil or rootOf == nil then
		return nil
	end
	local nearest: number?, best = nil, TripConfig.CalmDistance
	for _, carrier in ctx.BeastView.carried() do
		local root = if carrier ~= ctx.deps.userId then rootOf(carrier) else nil
		local distance = if root then (root.Position - here).Magnitude else math.huge
		if distance <= best then
			nearest, best = carrier, distance
		end
	end
	return nearest
end

-- Whether a Calm would help what the player `userId` carries, as their beasts show it. The server looks at that a few
-- times a second: a beast that was just calmed may still show how it was.
function Nearby.isInNeed(ctx: ClientContext.ClientContext, userId: number): boolean
	for model, carrier in ctx.BeastView.carried() do
		local isInCart = model:GetAttribute("CartSlot") ~= nil
		if carrier == userId and HelpRules.isInNeed(model:GetAttribute("Mood"), isInCart) then
			return true
		end
	end
	return false
end

return Nearby
