--!strict
-- PajamasShot: the last shot of the film of the first rebirth (UI/Hud/RebirthScene): the player, from the front, in
-- the pajamas they have just earned (spec 012, AL), with their plot behind and a light on their face. The camera
-- goes to the side of the plaza, or the nearest one where no sign, treadmill nor wall is before them. They turn to
-- it while the camera is still on the pen, so that their companion has gone round behind them. Who asked Roblox
-- for less motion keeps their camera and only reads it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Pajamas)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Stands = require(ReplicatedStorage.Shared.Config.Stands)
local PajamasRules = require(ReplicatedStorage.Shared.Rules.PajamasRules)
local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Theme = require(script.Parent.Parent.Theme)
local Film = require(script.Parent.Film)

type ClientContext = ClientContext.ClientContext

-- The body of the player, the side it is seen from, the light on it, and whether the camera is there.
export type Shot = {
	read root: BasePart,
	read side: Vector3,
	read light: BasePart,
	-- How much each part was hidden from its own player: whole, in first person.
	read hidden: { [Instance]: number },
	hasStarted: boolean,
}

local LOOK = Theme.Hud.Reborn.Dress
local TEXTS = Copy.Home.Reborn
-- How many ways it looks for walls.
local RAYS = 16

local PajamasShot = {}

-- Whether the rebirth number `rebirths` ends with this shot: it is the one that earns them, and the player
-- wears them.
function PajamasShot.belongsTo(ctx: ClientContext, rebirths: number): boolean
	return rebirths == Config.Rebirths and ctx.SettingsControls.get().pajamas
end

local function flat(way: Vector3): Vector3
	return way * Vector3.new(1, 0, 1)
end

-- The signs and the treadmill of the own plot, seen from `at`: a ray goes through them.
local function blocksOfPlot(ctx: ClientContext, at: Vector3): { PajamasRules.Block }
	local blocks: { PajamasRules.Block } = {}
	local layout, plot = OwnPlot.layout(ctx), ctx.ClientState.get("plot")
	if layout == nil or type(plot) ~= "number" then
		return blocks
	end
	local function add(x: number, z: number, radius: number)
		table.insert(blocks, { at = flat(Vector3.new(x, 0, z) - at), radius = radius })
	end
	add(layout.treadmill.x, layout.treadmill.z, LOOK.Treadmill)
	for _, stand in Stands.Stands do
		local sign = StandRules.place(plot, stand.Sign)
		add(sign.x, sign.z, LOOK.Sign)
	end
	return blocks
end

-- Adds to `blocks` what a ray from `root` finds before the camera would be.
local function addWalls(blocks: { PajamasRules.Block }, root: BasePart)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent or root }
	local from = root.Position + Vector3.yAxis * LOOK.Height
	for index = 1, RAYS do
		local way = CFrame.Angles(0, index * 2 * math.pi / RAYS, 0).LookVector
		local hit = Workspace:Raycast(from, way * (LOOK.Far + LOOK.Wall), params)
		if hit then
			table.insert(blocks, { at = way * hit.Distance, radius = LOOK.Wall })
		end
	end
end

-- A light at `at` that shows nothing of itself, owned by `trove`.
local function buildLight(at: Vector3, trove: Packages.Trove): BasePart
	local lamp: Part = trove:Add(Instance.new("Part"))
	lamp.Name = "PajamasLight"
	lamp.Anchored = true
	lamp.CanCollide, lamp.CanTouch, lamp.CanQuery = false, false, false
	lamp.Transparency = 1
	lamp.Size = Vector3.one
	lamp.Position = at
	local light = Instance.new("PointLight")
	light.Range = LOOK.LightRange
	light.Brightness = LOOK.LightPower
	light.Color = LOOK.LightColor
	light.Parent = lamp
	return lamp
end

-- Gets the player ready for it, or returns nil when there is no body or they asked for less motion. `trove` owns
-- what it makes.
function PajamasShot.new(ctx: ClientContext, trove: Packages.Trove): Shot?
	local rootOf, userId = ctx.deps.rootOf, ctx.deps.userId
	local root = if rootOf and userId then rootOf(userId) else nil
	if root == nil or Film.isStill() then
		return nil
	end
	local layout = OwnPlot.layout(ctx)
	local out = if layout
		then flat(root.Position - Vector3.new(layout.pen.x, 0, layout.pen.z))
		else Vector3.zero
	local ahead = if out.Magnitude > 1e-3 then out.Unit else -Vector3.zAxis
	local blocks = blocksOfPlot(ctx, root.Position)
	addWalls(blocks, root)
	local side = PajamasRules.side(ahead, LOOK.Far, blocks)
	local lamp =
		buildLight(root.Position + side * LOOK.LightAt.X + Vector3.yAxis * LOOK.LightAt.Y, trove)
	local hidden: { [Instance]: number } = {}
	trove:Add(function()
		for item, was in hidden do
			-- Reason: `show` noted this same property of it.
			(item :: any).LocalTransparencyModifier = was
		end
	end)
	return { root = root, side = side, light = lamp, hidden = hidden, hasStarted = false }
end

-- Has the body show to its own player: in first person the camera script of Roblox hides it, and leaves it hidden
-- while a film has the camera.
local function show(shot: Shot)
	local character = shot.root.Parent
	if character == nil then
		return
	end
	for _, item in character:GetDescendants() do
		if (item:IsA("BasePart") or item:IsA("Decal")) and item.LocalTransparencyModifier ~= 0 then
			shot.hidden[item] = shot.hidden[item] or item.LocalTransparencyModifier
			item.LocalTransparencyModifier = 0
		end
	end
end

-- Has the player look at where the camera is or will be, on this client alone. Every frame, before it is painted:
-- the simulation of the server turns the body back to where it last walked.
function PajamasShot.turn(shot: Shot)
	local root = shot.root
	if root.Parent then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + shot.side)
	end
end

-- Says in `film` what the shot is about.
function PajamasShot.say(film: Film.Handle)
	film.name.say(TEXTS.Pajamas)
	-- In the dark bar at the bottom: under the title it would cover the cap.
	film.line.instance.Position = UDim2.fromScale(0.5, 1 - Theme.Hud.Scene.Bar / 2)
	film.line.say(TEXTS.Earned)
end

-- Moves the camera on, `passed` seconds after the shot started; the first time, papers fly behind the player.
function PajamasShot.step(ctx: ClientContext, film: Film.Handle, shot: Shot, passed: number)
	local at = shot.root.Position
	if not shot.hasStarted then
		shot.hasStarted = true
		shot.light.Parent = Workspace
		ctx.Effects.cheer(CFrame.new(at - shot.side * LOOK.Behind), Config.Glitter)
	end
	PajamasShot.turn(shot)
	show(shot)
	local share = TweenService:GetValue(
		math.min(passed / LOOK.Seconds, 1),
		Enum.EasingStyle.Sine,
		Enum.EasingDirection.Out
	)
	local away = LOOK.Far + (LOOK.Near - LOOK.Far) * share
	local from = at + shot.side * away + Vector3.yAxis * LOOK.Height
	local view = CFrame.lookAt(from, at + Vector3.yAxis * LOOK.Look)
	if film.take(view) then
		film.shoot(view)
	end
end

return PajamasShot
