--!strict
-- Newborns: the beasts that have just come to the world, which block nobody. On the screens of who sees one
-- come it is a sprout first and grows then (Config/Births), so it turns solid once that is over on all of
-- them and nobody is where it lies: who was there would be stuck inside.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Births = require(ReplicatedStorage.Shared.Config.Births)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Models = require(script.Parent.Models)

local Newborns = {}

-- When each one may turn solid, by its id, on the server's clock. No other module writes it.
local solidAt: { [string]: number } = {}

-- The beast `beastId` was born at `now`.
function Newborns.track(beastId: string, now: number)
	solidAt[beastId] = now + Births.SolidSeconds
end

-- Whether nobody is within ClearStuds of `position`, on the ground.
local function isClear(ctx: Context.ServerContext, position: Vector3): boolean
	for _, session in ctx.PlayerSession.all() do
		local at = ctx.Movement.positionOf(session)
		if at then
			local gap = (at - position) * Vector3.new(1, 0, 1)
			if gap.Magnitude <= Births.ClearStuds then
				return false
			end
		end
	end
	return true
end

-- Turns solid those of `records` whose time came by `now` and that have nobody near, and forgets those that
-- do not sleep there any more: a beast sleeps in the world only once.
function Newborns.check(
	ctx: Context.ServerContext,
	records: { [string]: Beast.Record },
	now: number
)
	for beastId, at in solidAt do
		local record = records[beastId]
		if record == nil or record.state ~= "Sleeping" then
			solidAt[beastId] = nil
		elseif now >= at and isClear(ctx, record.position) then
			solidAt[beastId] = nil
			Models.harden(beastId)
		end
	end
end

return Newborns
