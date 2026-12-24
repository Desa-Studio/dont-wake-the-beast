--!strict
-- LegendaryScene: under four seconds of film for a player with nothing in their hands when a Legendary
-- appears (spec 005): the HUD goes, the camera circles the beast where it lies and its name and its
-- biome show over two dark bars; then everything comes back. Who carries, pulls the cart, captures, trains,
-- is out in the biomes, in a panel or in the tutorial is not interrupted, nor is who asked Roblox for less
-- motion: the banner tells them (Announcement), as when the beast, asked for, does not come in time.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Legendary = require(ReplicatedStorage.Shared.Config.Legendary)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local BiomeTypes = require(ReplicatedStorage.Shared.Types.Biome)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Assets = require(script.Parent.Parent.Assets)
local Motion = require(script.Parent.Parent.Motion)
local BigText = require(script.Parent.Parent.Primitives.BigText)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local Moment = require(script.Parent.Moment)

type ClientContext = ClientContext.ClientContext
type Trove = Packages.Trove

local NAME = "LegendaryScene"
local PLACE = Theme.Hud.Scene
local CENTER = Vector2.new(0.5, 0.5)
local COLORS = Theme.Colors

-- The parts of the scene that move or change.
type View = {
	read root: Frame,
	read bars: { Frame },
	read name: BigText.Handle,
	read biome: BigText.Handle,
}

-- What is on screen: nothing, a beast this client looks for since `since`, or the film of one.
type Phase = "none" | "looking" | "playing"
type State = {
	phase: Phase,
	news: BiomeTypes.LegendaryView?,
	since: number,
	at: Vector3,
}

local LegendaryScene = {}

-- Whether the scene tells the last news, or is about to: then the banner says nothing.
local tells = false
function LegendaryScene.tells(): boolean
	return tells
end

-- Whether nothing the player does would be lost by looking away.
local function isFree(ctx: ClientContext): boolean
	return Moment.of(ctx) == "home"
		-- A gamepad that goes through the buttons of the HUD would lose its place.
		and GuiService.SelectedObject == nil
		and ctx.PanelControls.current() == nil
		and ctx.ShopControls.escape() == nil
		and ctx.TutorialView.view() == nil
		and not ctx.Carry.canCapture()
end

-- A dark bar across the top or the bottom of the screen, out of it until the scene starts.
local function buildBar(root: Frame, edge: number): Frame
	local bar = Layers.frame("Bar", root)
	bar.AnchorPoint = Vector2.new(0, edge)
	bar.Position = UDim2.fromScale(0, edge)
	bar.Size = UDim2.fromScale(1, PLACE.Bar)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = PLACE.Dark
	return bar
end

-- Light that turns behind the name.
local function buildRays(root: Frame, trove: Trove)
	local rays = Instance.new("ImageLabel")
	rays.Name = "Rays"
	rays.BackgroundTransparency = 1
	rays.Image = Assets.Textures.Sunburst
	rays.ImageColor3 = PLACE.Glow
	rays.ImageTransparency = PLACE.RaysFade
	rays.AnchorPoint = CENTER
	rays.Position = UDim2.fromScale(0.5, PLACE.Title)
	rays.Size = UDim2.fromOffset(PLACE.Rays, PLACE.Rays)
	rays.Parent = root
	local stopSpin = Motion.spin(rays)
	trove:Add(function()
		stopSpin()
	end)
end

-- A line of `size` px of letters in `fill`, `down` px under the place of the title.
local function buildLine(
	root: Frame,
	name: string,
	size: number,
	down: number,
	fill: ColorSequence,
	trove: Trove
): BigText.Handle
	local line = BigText.new(root, {
		name = name,
		size = size,
		stroke = PLACE.Stroke,
		fill = fill,
		tint = COLORS.StrokeDark,
	})
	Layers.own(trove, line)
	line.instance.AnchorPoint = CENTER
	line.instance.Position = UDim2.new(0.5, 0, PLACE.Title, down)
	line.instance.Size = UDim2.new(0.9, 0, 0, size + PLACE.Room)
	line.instance.ZIndex = Layers.Z.Text
	return line
end

local function build(parent: Instance, trove: Trove): View
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.Visible = false
	buildRays(root, trove)
	local view: View = {
		root = root,
		bars = { buildBar(root, 0), buildBar(root, 1) },
		name = buildLine(root, "Beast", PLACE.Name, 0, Theme.Hud.Counter.Coins, trove),
		biome = buildLine(root, "Place", PLACE.Place, PLACE.Down, COLORS.TextFill, trove),
	}
	root.Parent = parent
	return view
end

-- Where the camera is after `share` of the film: it comes closer and round, always on the beast.
local function cameraAt(at: Vector3, share: number): CFrame
	local eased = TweenService:GetValue(share, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	local angle = math.rad(PLACE.From + (PLACE.To - PLACE.From) * eased)
	local away = PLACE.Far + (PLACE.Near - PLACE.Far) * eased
	local from = at + Vector3.new(math.sin(angle) * away, PLACE.Height, math.cos(angle) * away)
	return CFrame.lookAt(from, at + Vector3.yAxis * PLACE.Look)
end

-- Asks for the ground where a Legendary of `biome` may lie: from home the far biomes are not on this
-- client. Two places reach from side to side of it.
local function ask(ctx: ClientContext, biome: string)
	local bring = ctx.deps.bring
	if bring == nil then
		return
	end
	local strip = WorldLayout.biome(biome)
	local along = strip.start + strip.length * (Legendary.From + Legendary.To) / 2
	for _, side in { -1, 1 } do
		bring(Vector3.new(side * strip.width / 4, 0, -along))
	end
end

-- Where the beast of `news` lies, once its body is on this client.
local function find(ctx: ClientContext, news: BiomeTypes.LegendaryView): Vector3?
	for _, beast in ctx.BeastView.sleepingNear(math.huge) do
		if beast.species == news.species then
			return beast.position
		end
	end
	return nil
end

-- The tweens that bring the bars in from out of the screen.
local function buildSlides(view: View, trove: Trove): { Tween }
	local slides: { Tween } = {}
	for index, bar in view.bars do
		local goal = { Position = UDim2.fromScale(0, index - 1) }
		table.insert(slides, trove:Add(TweenService:Create(bar, Theme.Motion.WindowSlide, goal)))
	end
	return slides
end

-- The functions that start and end the film over `hud`, the root of the HUD.
local function filmOf(
	ctx: ClientContext,
	view: View,
	hud: Instance,
	state: State,
	trove: Trove
): ((news: BiomeTypes.LegendaryView) -> (), () -> ())
	local film, slides = ctx.deps.film, buildSlides(view, trove)
	local function show(isOn: boolean)
		view.root.Visible = isOn
		if hud:IsA("GuiObject") then
			hud.Visible = not isOn
		end
	end
	local function start(news: BiomeTypes.LegendaryView)
		state.phase = "playing"
		show(true)
		for index, tween in slides do
			view.bars[index].Position =
				UDim2.fromScale(0, if index == 1 then -PLACE.Bar else 1 + PLACE.Bar)
			tween:Play()
		end
		view.name.say(BeastRegistry.get(news.species).name)
		view.biome.say(string.format(Copy.Hud.Scene, news.biome))
	end
	local function stop()
		if state.phase == "playing" then
			view.name.say(nil)
			view.biome.say(nil)
			show(false)
			if film then
				film(nil)
			end
		end
		state.phase = "none"
	end
	trove:Add(function()
		stop()
		tells = false
	end)
	return start, stop
end

-- The functions that end the film early and that look for its beast, some seconds after the news.
local function cutterOf(
	ctx: ClientContext,
	state: State,
	start: (news: BiomeTypes.LegendaryView) -> (),
	stop: () -> ()
): (() -> (), (passed: number) -> ())
	local clock, film = ctx.deps.clock or os.clock, ctx.deps.film
	-- Ends the film for who got busy; one that hardly began told nothing, and the banner does.
	local function cut()
		if state.phase ~= "none" then
			tells = state.phase == "playing" and clock() - state.since >= PLACE.Told
			stop()
		end
	end
	-- Looks for the beast, `passed` seconds after the news, and starts the film of it.
	local function look(passed: number)
		local news = state.news
		local at = if news then find(ctx, news) else nil
		if news and at and isFree(ctx) and film and film(cameraAt(at, 0)) then
			state.at, state.since = at, clock()
			start(news)
		elseif at or not isFree(ctx) or passed >= PLACE.FindSeconds then
			cut()
		end
	end
	return cut, look
end

-- Has the film follow the news and the time.
local function follow(ctx: ClientContext, view: View, hud: Instance, trove: Trove)
	local clock, film, frame = ctx.deps.clock, ctx.deps.film, ctx.deps.frame
	if clock == nil or film == nil or frame == nil then
		return
	end
	local state: State = { phase = "none", news = nil, since = 0, at = Vector3.zero }
	local start, stop = filmOf(ctx, view, hud, state, trove)
	local cut, look = cutterOf(ctx, state, start, stop)
	-- Whether the player was already in the game in the last frame: their pen had come.
	local isIn = false
	-- Before the camera of the training looks at where this one is: this module is the last to connect.
	trove:Connect(ctx.ProgressControls.TrainingChanged, cut)
	trove:Connect(ctx.BiomeControls.LegendaryChanged, function(news: BiomeTypes.LegendaryView?)
		stop()
		-- One that waited since before the player joined is no news: it comes with all the rest.
		tells = news ~= nil and isIn and isFree(ctx) and BeastRegistry.has((news :: any).species)
		if tells and news then
			state.phase, state.news, state.since = "looking", news, clock()
			ask(ctx, news.biome)
		end
	end)
	trove:Connect(frame, function()
		isIn = isIn or ctx.ClientState.get("pen") ~= nil
		if state.phase == "none" then
			return
		end
		debug.profilebegin(NAME)
		local passed = clock() - state.since
		if state.phase == "looking" then
			look(passed)
		elseif passed >= PLACE.Seconds then
			stop()
		elseif not isFree(ctx) then
			cut()
		else
			film(cameraAt(state.at, passed / PLACE.Seconds))
		end
		debug.profileend()
	end)
end

-- Builds the scene under `parent`, the root of the layer that covers the whole screen, for the time it
-- hides `hud`, the root of the HUD; returns its handle.
function LegendaryScene.build(
	parent: Instance,
	hud: Instance,
	ctx: ClientContext
): ClientContext.ScreenHandle
	local trove = Trove.new()
	local view = build(parent, trove)
	follow(ctx, view, hud, trove)
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return LegendaryScene
