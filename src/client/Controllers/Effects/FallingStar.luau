--!strict
-- FallingStar: the star that crosses the sky over the whole map and falls on a sleeping beast when the
-- server says (spec 007, J4). It comes from behind the plots, so that who is home sees it go to its biome.
-- When its beast changes on the way, it turns to the other one little by little. It ends in a ball of light
-- over the beast, which changes behind it. In `Low` its light is left, without specks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local Wonders = require(ReplicatedStorage.Shared.Config.Wonders)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Wonder = require(ReplicatedStorage.Shared.Types.Wonder)
local Assets = require(script.Parent.Parent.Parent.UI.Assets)
local Ribbons = require(script.Parent.Ribbons)
local Rings = require(script.Parent.Rings)
local Specks = require(script.Parent.Specks)

local LOOK = WonderLooks.Star
local FLIGHT = Wonders.Star.FlightSeconds
local NAME = "FallingStar"
-- How fast it turns to another beast: the share of the way that is left after a second.
local TURN_LEFT = 0.05
-- How fast its rays turn, in degrees per second, and how big each of the two is next to the head.
local SPIN = 70
local RAYS = table.freeze({
	table.freeze({ Size = 1, Clear = 0.35, Color = Color3.fromRGB(255, 196, 64), Turn = 1 }),
	table.freeze({ Size = 0.55, Clear = 0, Color = Color3.fromRGB(255, 250, 226), Turn = -1.6 }),
})

local BALL_COLOR = Color3.fromRGB(255, 246, 214)
-- The ring that closes on where it falls: its color, how small it ends, its band and how high it is.
local RING_COLOR = Color3.fromRGB(255, 176, 40)
local RING_END, RING_WIDTH, RING_UP = 3, 1.6, 0.4
-- The share of its time the ball takes to grow; the rest, it fades.
local BALL_GROWS = 0.22

type Star = {
	read tail: Ribbons.Stack,
	read halo: BillboardGui,
	read rays: { ImageLabel },
	read specks: ParticleEmitter,
	-- The ring that closes on where it will fall, and the ball it ends in.
	read mark: Part,
	read ring: Rings.Ring,
	read ball: Part,
	read plain: SphereHandleAdornment,
}

local FallingStar = {}

local ctx: ClientContext.ClientContext
local parent: Instance? = nil
local detail: Creature.Detail = "High"
local star: Star? = nil
-- When the star it draws falls, and where it heads now; nil while it draws none.
local flying: number? = nil
local goal = Vector3.zero
local elapsed = 0
-- How long the ball of light has left.
local ballLeft = 0

local function buildBall(folder: Instance): (Part, SphereHandleAdornment)
	local ball = Ribbons.spot("StarBall")
	ball.Shape = Enum.PartType.Ball
	ball.Color = BALL_COLOR
	-- What `Low` shows in its place: a part without Neon goes dark at night.
	local plain = Instance.new("SphereHandleAdornment")
	plain.Name = "Plain"
	plain.Color3 = BALL_COLOR
	plain.Visible = false
	plain.Adornee = ball
	plain.Parent = ball
	ball.Material = Enum.Material.Neon
	ball.Parent = folder
	return ball, plain
end

local function build(folder: Instance): Star
	local tail = Ribbons.build(NAME, LOOK.Tail, "tail")
	local spot = tail.spot
	local halo = Instance.new("BillboardGui")
	halo.Name = "Halo"
	halo.LightInfluence = 0
	halo.Brightness = 1.5
	halo.Enabled = false
	halo.Adornee = spot
	local rays: { ImageLabel } = {}
	for index, ray in RAYS do
		local image = Instance.new("ImageLabel")
		image.Name = `Rays{index}`
		image.BackgroundTransparency = 1
		image.Image = Assets.Textures.Sunburst
		image.ImageColor3 = ray.Color
		image.ImageTransparency = ray.Clear
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.Position = UDim2.fromScale(0.5, 0.5)
		image.Size = UDim2.fromScale(ray.Size, ray.Size)
		image.Parent = halo
		table.insert(rays, image)
	end
	halo.Parent = spot
	local specks = Specks.build(LOOK.Specks)
	specks.Parent = spot
	spot.Parent = folder
	local mark = Ribbons.spot("StarMark")
	mark.Parent = folder
	local ball, plain = buildBall(folder)
	return {
		tail = tail,
		halo = halo,
		rays = rays,
		specks = specks,
		mark = mark,
		ring = Rings.build(mark, RING_COLOR, 0),
		ball = ball,
		plain = plain,
	}
end

local function hide()
	flying = nil
	local made = star
	if made then
		Ribbons.hide(made.tail)
		made.halo.Enabled = false
		made.specks.Enabled = false
		Rings.hide(made.ring)
	end
end

-- Where the star is `share` of its way through, from 0 to 1.
local function placeAt(share: number): Vector3
	local way = math.clamp(share, 0, 1) ^ LOOK.Haste
	local arc = Vector3.yAxis * LOOK.Arc * math.sin(math.pi * way)
	return (goal + LOOK.From):Lerp(goal, way) + arc
end

local function draw(made: Star, share: number, camera: Vector3?)
	local head = placeAt(share)
	local at, scale = Ribbons.seen(head, camera)
	local back = Ribbons.seen(placeAt(share - LOOK.TailSeconds / FLIGHT), camera, head)
	Ribbons.draw(made.tail, at, back, scale, detail)
	made.halo.Enabled = true
	made.halo.Size = UDim2.fromScale(LOOK.Head * scale, LOOK.Head * scale)
	for index, image in made.rays do
		image.Rotation = elapsed * SPIN * RAYS[index].Turn
	end
	made.specks.Enabled = detail == "High"
	local closed = 1 - (1 - share) * FLIGHT / LOOK.GatherSeconds
	made.mark.CFrame = CFrame.new(goal + Vector3.yAxis * RING_UP)
	Rings.close(made.ring, closed, LOOK.GatherStuds, RING_END, RING_WIDTH)
end

-- Draws the ball of light it ends in: at its size almost at once, and then it fades.
local function drawBall(made: Star, seconds: number)
	ballLeft -= seconds
	local ball, plain = made.ball, made.plain
	plain.Visible = detail == "Low" and ballLeft > 0
	if ballLeft <= 0 then
		ball.Transparency = 1
		return
	end
	local done = 1 - ballLeft / LOOK.BallSeconds
	local grown = 1 - (1 - math.min(done / BALL_GROWS, 1)) ^ 3
	local gone = math.max(done - BALL_GROWS, 0) / (1 - BALL_GROWS)
	local across, clear = 2 + (LOOK.BallStuds - 2) * grown, 0.1 + 0.9 * gone
	ball.Size = Vector3.one * across
	ball.Transparency = if detail == "Low" then 1 else clear
	plain.Radius, plain.Transparency = across / 2, clear
	ball.CFrame = CFrame.new(goal + Vector3.yAxis * 2)
end

-- Says where the star goes in the world and who knows of it.
function FallingStar.mount(folder: Instance, context: ClientContext.ClientContext)
	parent, ctx = folder, context
end

-- Draws the star `view`, which was just called, once it is time for it to cross the sky.
function FallingStar.call(view: Wonder.StarView)
	flying = view.at
	goal = Vector3.new(view.x, 0, view.z)
end

-- Moves the star on by `seconds`.
function FallingStar.step(seconds: number, camera: Vector3?)
	if star and ballLeft > 0 then
		drawBall(star, seconds)
	end
	local at, folder, serverTime = flying, parent, ctx and ctx.deps.serverTime
	if at == nil or folder == nil or serverTime == nil then
		return
	end
	elapsed += seconds
	local view = ctx.WonderControls.star()
	if view then
		local wanted = Vector3.new(view.x, 0, view.z)
		goal = wanted:Lerp(goal, TURN_LEFT ^ seconds)
	end
	local share = 1 - (at - serverTime()) / FLIGHT
	if view and share >= 1 then
		-- Its beast may have been another one until the end.
		goal = Vector3.new(view.x, 0, view.z)
	end
	if share >= 1 or view == nil then
		ballLeft = if share >= 1 then LOOK.BallSeconds else 0
		hide()
	elseif share > 0 then
		local made = star or build(folder)
		star = made
		draw(made, share, camera)
	end
end

-- How much shows from now on.
function FallingStar.setDetail(wanted: Creature.Detail)
	detail = wanted
end

return FallingStar
