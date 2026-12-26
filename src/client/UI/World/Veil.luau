--!strict
-- Veil: lets the player see themself through what is between them and their camera: the night peddler, his cart (spec 012,
-- BF) and every sign of wood (BL, BM). Nothing bumps into them, so a camera goes behind or into them. Only this client sees
-- through them. What is farther from the camera than the player costs one distance per frame.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.PeddlerLooks)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local StandBoard = require(script.Parent.StandBoard)

-- How far over the middle of the character its head is.
local HEAD = Vector3.new(0, 1.5, 0)

local Veil = {}

-- The head of the player and their camera, nil without them: asked once in a frame for all that a controller has in the
-- world.
function Veil.sight(ctx: ClientContext.ClientContext): (Vector3?, Vector3?)
	local ownPosition, cameraPosition = ctx.deps.ownPosition, ctx.deps.cameraPosition
	local own = if ownPosition then ownPosition() else nil
	local camera = if cameraPosition then cameraPosition() else nil
	return if own then own + HEAD else nil, camera
end

-- How far from the foot of what stands there the farthest of `covers` gets.
local function reachOf(covers: { [string]: Looks.Cover }): number
	local reach = 0
	for _, cover in covers do
		reach = math.max(reach, cover.Middle.Magnitude + cover.Size.Magnitude / 2)
	end
	return reach
end

-- Returns what looks again at how much of each of `covers`, of what stands at `at`, is seen through, `seconds` after the
-- last time, and has `fade` show it.
function Veil.new(
	covers: { [string]: Looks.Cover },
	fade: (cover: string, share: number) -> ()
): (at: CFrame, eye: Vector3?, camera: Vector3?, seconds: number) -> ()
	local reach = reachOf(covers)
	local faded: { [string]: number } = {}
	for name in covers do
		faded[name] = 0
	end
	local isWhole = true
	return function(at: CFrame, eye: Vector3?, camera: Vector3?, seconds: number)
		local isNear = eye ~= nil
			and camera ~= nil
			and (at.Position - camera).Magnitude <= (eye - camera).Magnitude + reach
		if isWhole and not isNear then
			return
		end
		isWhole = true
		local most = if CameraShot.isStill() then 1 else Looks.Fade * seconds
		for name, cover in covers do
			local before = faded[name]
			local wanted = if eye
					and camera
					and isNear
				then PeddlerRules.coverOf(at, cover, eye, camera)
				else 0
			if wanted ~= before then
				faded[name] = before + math.clamp(wanted - before, -most, most)
				fade(name, faded[name])
			end
			isWhole = isWhole and faded[name] == 0
		end
	end
end

-- The same for the sign `board`, whose foot is `at`, made `scale` times as large.
function Veil.ofBoard(
	board: StandBoard.Handle,
	at: CFrame,
	scale: number
): (eye: Vector3?, camera: Vector3?, seconds: number) -> ()
	local cover = StandBoard.Cover
	local covers = { Board = { Middle = cover.Middle * scale, Size = cover.Size * scale } }
	local look = Veil.new(covers, function(_, share: number)
		board.fade(share)
	end)
	return function(eye: Vector3?, camera: Vector3?, seconds: number)
		look(at, eye, camera, seconds)
	end
end

return Veil
