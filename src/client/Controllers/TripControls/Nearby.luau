--!strict
-- Nearby: whom a press of Calm would help, of the players around the local one (decision D58). Only TripControls
-- uses it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local HelpWaits = require(script.Parent.HelpWaits)

local Nearby = {}

-- The nearest player other than the local one who carries a beast, within CalmDistance; one the local player
-- has to wait to help, only when there is no other. Nil without any.
function Nearby.carrier(ctx: ClientContext.ClientContext): number?
	local ownPosition, rootOf, serverTime =
		ctx.deps.ownPosition, ctx.deps.rootOf, ctx.deps.serverTime
	local here = if ownPosition then ownPosition() else nil
	if here == nil or rootOf == nil then
		return nil
	end
	local now = if serverTime then serverTime() else math.huge
	local nearest: number?, best = nil, math.huge
	for _, carrier in ctx.BeastView.carried() do
		local root = if carrier ~= ctx.deps.userId then rootOf(carrier) else nil
		local distance = if root then (root.Position - here).Magnitude else math.huge
		if distance <= TripConfig.CalmDistance then
			local isPaused = serverTime ~= nil and HelpWaits.left(carrier, now) > 0
			local order = if isPaused then distance + TripConfig.CalmDistance else distance
			if order < best then
				nearest, best = carrier, order
			end
		end
	end
	return nearest
end

return Nearby
