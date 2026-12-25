--!strict
-- LoadingCover: what covers the screen from when the interface comes until the world is drawn (T6 of spec 008): a
-- beast that sleeps before the moon and "Shh…". It goes up like a curtain, once the pieces of the map have had a
-- moment to stand, and after Theme.Cover.Most seconds at most: a world half drawn is better than no game.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local BigText = require(script.Parent.Parent.Primitives.BigText)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local Film = require(script.Parent.Film)
local Moon = require(script.Parent.Moon)
local SleepingBeast = require(script.Parent.SleepingBeast)

type ClientContext = ClientContext.ClientContext

local NAME = "LoadingCover"
local LOOK = Theme.Cover
local CENTER = Vector2.new(0.5, 0.5)

local LoadingCover = {}

-- Whether there is something to see: the pieces of the map came and the player stands somewhere.
local function isDrawn(ctx: ClientContext): boolean
	local ownPosition = ctx.deps.ownPosition
	return ctx.MapPieceView.isReady() and ownPosition ~= nil and ownPosition() ~= nil
end

-- A night that hides everything and takes the touches meant for what is under it.
local function buildNight(trove: Packages.Trove): Frame
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 0
	root.BackgroundColor3 = Color3.new(1, 1, 1)
	-- A frame lets the touches through to the buttons of the HUD, which is under it.
	local shield = Instance.new("TextButton")
	shield.Name = "Shield"
	shield.BackgroundTransparency = 1
	shield.Text = ""
	shield.Selectable = false
	shield.Size = UDim2.fromScale(1, 1)
	shield.Parent = root
	local sky = Instance.new("UIGradient")
	sky.Color = LOOK.Sky
	sky.Rotation = 90
	sky.Parent = root
	return root
end

-- The ground, and the beast that sleeps on it before the moon. Returns what has it breathe.
local function buildSleeper(root: Frame, trove: Packages.Trove): (seconds: number) -> ()
	local ground: Frame = trove:Add(Layers.frame("Ground", root))
	ground.Position = UDim2.fromScale(0, LOOK.Ground)
	ground.Size = UDim2.fromScale(1, 1 - LOOK.Ground)
	ground.BackgroundTransparency = 0
	ground.BackgroundColor3 = LOOK.Soil
	local stage: Frame = trove:Add(Layers.frame("Sleeper", root))
	stage.AnchorPoint = Vector2.new(0.5, 1)
	stage.Position = UDim2.fromScale(0.5, LOOK.Ground + LOOK.Sunk)
	stage.Size = UDim2.fromScale(LOOK.Share, LOOK.Share)
	stage.SizeConstraint = Enum.SizeConstraint.RelativeYY
	stage.ZIndex = Layers.Z.Icon
	local moon = Moon.new(stage, trove).instance
	moon.Position = UDim2.fromScale(LOOK.MoonAt.X, LOOK.MoonAt.Y)
	moon.Size = UDim2.fromScale(LOOK.Moon, LOOK.Moon)
	moon.ZIndex = 0
	return SleepingBeast.new(stage, trove).step
end

local function buildHush(root: Frame, trove: Packages.Trove)
	local hush = BigText.new(root, {
		name = "Hush",
		size = LOOK.Text,
		stroke = LOOK.Stroke,
		fill = Theme.Colors.TextFill,
		tint = Theme.Colors.StrokeDark,
	})
	Layers.own(trove, hush)
	hush.instance.AnchorPoint = CENTER
	hush.instance.Position = UDim2.fromScale(0.5, LOOK.TextAt)
	hush.instance.Size = UDim2.new(1, 0, 0, 2 * LOOK.Text)
	hush.instance.ZIndex = Layers.Z.Text
	hush.say(Copy.Hud.Hush)
end

-- Has `root` stay until the world is drawn and go up, in one step for who asked for less motion. `stay` holds what
-- is only there until then.
local function follow(
	root: Frame,
	ctx: ClientContext,
	breathe: (seconds: number) -> (),
	stay: Packages.Trove
)
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock == nil or frame == nil then
		root.Visible = false
		return
	end
	local since, drawnAt = clock(), nil :: number?
	local function step()
		local now = clock()
		if not Film.isStill() then
			breathe(now - since)
		end
		if drawnAt == nil and isDrawn(ctx) then
			drawnAt = now
		end
		local leaves =
			math.min(if drawnAt then drawnAt + LOOK.Settle else math.huge, since + LOOK.Most)
		local share = math.clamp((now - leaves) / LOOK.Leave, 0, 1)
		if share >= 1 or (share > 0 and Film.isStill()) then
			root.Visible = false
			-- Never again in this session.
			stay:Clean()
			return
		end
		local up = TweenService:GetValue(share, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		root.Position = UDim2.fromScale(0, -up)
	end
	stay:Connect(frame, function()
		debug.profilebegin(NAME)
		step()
		debug.profileend()
	end)
end

-- Builds the cover under `parent`, the root of the layer over all the others, and returns its handle.
function LoadingCover.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root = buildNight(trove)
	if isDrawn(ctx) then
		root.Visible = false
	else
		local stay = trove:Extend()
		buildHush(root, stay)
		follow(root, ctx, buildSleeper(root, stay), stay)
	end
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return LoadingCover
