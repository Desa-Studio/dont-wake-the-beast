--!strict
-- Veil: lets the player see themself through the night peddler, his cart (spec 012, BF) and his sign (BL): nothing bumps
-- into them, so the camera of who turns their back to him goes into the cart. Only this client sees through them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.PeddlerLooks)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

-- How far over the middle of the character its head is.
local HEAD = Vector3.new(0, 1.5, 0)

local Veil = {}

-- Returns what looks again at how much of each of `covers`, of what stands at `at`, is seen through, `seconds` after the
-- last time, and has `fade` show it.
function Veil.new(
	covers: { [string]: Looks.Cover },
	fade: (cover: string, share: number) -> (),
	ctx: ClientContext.ClientContext
): (at: CFrame, seconds: number) -> ()
	local faded: { [string]: number } = {}
	for name in covers do
		faded[name] = 0
	end
	return function(at: CFrame, seconds: number)
		local ownPosition, cameraPosition = ctx.deps.ownPosition, ctx.deps.cameraPosition
		local own = if ownPosition then ownPosition() else nil
		local camera = if cameraPosition then cameraPosition() else nil
		local most = if CameraShot.isStill() then 1 else Looks.Fade * seconds
		for name, cover in covers do
			local before = faded[name]
			local wanted = if own and camera
				then PeddlerRules.coverOf(at, cover, own + HEAD, camera)
				else 0
			if wanted ~= before then
				faded[name] = before + math.clamp(wanted - before, -most, most)
				fade(name, faded[name])
			end
		end
	end
end

return Veil
