--!strict
-- HourTurns: the burst of each beast that turns Golden near the camera as a Golden Hour begins (spec 012, AS) or a
-- Golden Moon falls (spec 017, LU). The
-- server tells nobody of a Golden, so it is found by looking at the same beast twice. A Crystal and a Shadow are told
-- to all and have a show of their own, and so has what a star makes (Controllers/Effects).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

local KIND = "Golden"

local HourTurns = {}

-- The beasts without a mutation that slept near at the last look.
local plain: { [string]: boolean } = {}

-- Looks at `beasts`, those that sleep near the camera now.
function HourTurns.look(ctx: ClientContext, beasts: { ClientContext.NearBeast })
	local before = plain
	plain = {}
	if not ctx.NightControls.isGolden() then
		return
	end
	local star = ctx.WonderControls.star()
	for _, beast in beasts do
		if beast.mutation == nil then
			plain[beast.id] = true
		elseif
			beast.mutation == KIND
			and before[beast.id]
			and not (star and star.id == beast.id)
		then
			ctx.Effects.burst(KIND, CFrame.new(beast.position))
		end
	end
end

-- Forgets what it saw.
function HourTurns.clear()
	plain = {}
end

return HourTurns
