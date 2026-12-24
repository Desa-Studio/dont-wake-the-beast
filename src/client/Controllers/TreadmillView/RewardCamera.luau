--!strict
-- RewardCamera: shows the player the new treadmill while it is put up after their rebirth. From the circle
-- of the rebirth the beast gives its back, so the camera goes round to its face, stays and comes back where
-- it was. The player has it again as soon as they walk, press or look around. It never takes it from who
-- carries, pulls the cart, trains or has a window open, nor from who asked Roblox for less motion
-- (`film`), it leaves the scene of a Legendary (UI/Hud/LegendaryScene) alone, and it hands the camera over
-- to the one of the rebirth (UI/Hud/RebirthScene), which goes on to the pen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.TreadmillEffects)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Film = require(script.Parent.Parent.Parent.UI.Hud.Film)
local Moment = require(script.Parent.Parent.Parent.UI.Hud.Moment)
local OwnPlot = require(script.Parent.Parent.Parent.UI.OwnPlot)
local Theme = require(script.Parent.Parent.Parent.UI.Theme)

type ClientContext = ClientContext.ClientContext

-- What the camera does: goes from where it was to the treadmill, for the player who stands at `stood`.
type Shot = {
	read from: CFrame,
	read to: CFrame,
	read since: number,
	read stood: WorldLayout.Point,
}

local LOOK = Config.Reward
-- How long the shot waits for the window of the rebirth to close: later, the treadmill is already up.
local PATIENCE = 0.5
-- As far as this from where they stood the player walks, in studs; and in one frame, before the shot.
local WALKED, STIRRED = 0.5, 0.05
-- For how long after the news of a Legendary its scene may take the camera.
local SCENE_SECONDS = Theme.Hud.Scene.FindSeconds + Theme.Hud.Scene.Seconds

local RewardCamera = {}

local ctx: ClientContext
local shot: Shot? = nil
-- Since when a rebirth waits for its shot, and where the player was in the last frame of it.
local askedAt: number? = nil
local lastStood: WorldLayout.Point? = nil
-- Until when the camera may be of the scene of a Legendary.
local sceneUntil = -math.huge

local function apart(a: WorldLayout.Point, b: WorldLayout.Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- Gives the camera back, if there is a shot and no film took it over, and forgets the rebirth that waited for one.
function RewardCamera.stop()
	askedAt = nil
	local film = ctx.deps.film
	if shot and film then
		shot = nil
		if not Film.isShooting() then
			film(nil)
		end
	end
end

local function isFree(): boolean
	return Moment.of(ctx) == "home" and ctx.PanelControls.current() == nil
end

-- Starts the shot for the player, still at `stood`, if they are free and let the camera move.
local function begin(now: number, stood: WorldLayout.Point)
	local layout, camera, film = OwnPlot.layout(ctx), Workspace.CurrentCamera, ctx.deps.film
	if layout == nil or camera == nil or film == nil or not isFree() then
		return
	end
	askedAt = nil
	local from = camera.CFrame
	if film(from) then
		local treadmill = Vector3.new(layout.treadmill.x, 0, layout.treadmill.z)
		shot = {
			from = from,
			to = CFrame.lookAt(treadmill + LOOK.From, treadmill + LOOK.Look),
			since = now,
			stood = stood,
		}
	end
end

-- Waits, since `asked`, for the player to be free and still.
local function wait(now: number, asked: number, stood: WorldLayout.Point?)
	local before = lastStood
	lastStood = stood
	if now - asked > PATIENCE then
		askedAt = nil
	elseif stood and before and apart(stood, before) < STIRRED then
		begin(now, stood)
	end
end

-- Whether it shows the treadmill now.
function RewardCamera.isOn(): boolean
	return shot ~= nil
end

-- Moves the camera, if there is a shot; once a frame.
function RewardCamera.step()
	local current, asked = shot, askedAt
	local clock, film = ctx.deps.clock, ctx.deps.film
	if clock == nil or film == nil or (current == nil and asked == nil) then
		return
	end
	local now, stood = clock(), OwnPlot.standing(ctx)
	if current == nil then
		if asked then
			wait(now, asked, stood)
		end
		return
	end
	local passed = now - current.since
	local hasWalked = stood == nil or apart(stood, current.stood) > WALKED
	if passed >= LOOK.Seconds or hasWalked or Film.isShooting() or not isFree() then
		RewardCamera.stop()
		return
	end
	local share = math.min(passed, LOOK.Seconds - passed, LOOK.Glide) / LOOK.Glide
	film(current.from:Lerp(current.to, share * share * (3 - 2 * share)))
end

-- Follows the rebirths of the player, and what takes the camera back.
function RewardCamera.start(context: ClientContext, connections: Packages.Trove)
	ctx = context
	local clock, onInputTaken = ctx.deps.clock, ctx.deps.onInputTaken
	if clock == nil then
		return
	end
	connections:Connect(ctx.Moments.Rebirthed, function()
		if shot == nil and clock() >= sceneUntil then
			askedAt, lastStood = clock(), OwnPlot.standing(ctx)
		end
	end)
	connections:Connect(ctx.BiomeControls.LegendaryChanged, function(news: unknown)
		if news ~= nil then
			sceneUntil = clock() + SCENE_SECONDS
			RewardCamera.stop()
		end
	end)
	if onInputTaken then
		local stopListening = onInputTaken(RewardCamera.stop)
		connections:Add(function()
			stopListening()
		end)
	end
	connections:Add(function()
		RewardCamera.stop()
	end)
end

return RewardCamera
