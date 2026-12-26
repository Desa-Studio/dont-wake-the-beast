--!strict
-- LegendaryScene: under four seconds of film for a player with nothing in their hands when a Legendary
-- appears (spec 005): the HUD goes, the camera circles the beast where it lies and its name and its
-- biome show over two dark bars; then everything comes back. Who carries, pulls the cart, captures, trains,
-- is out in the biomes, in a panel or in the tutorial is not interrupted, nor is who asked Roblox for less
-- motion: the banner tells them (Announcement), as when the beast, asked for, does not come in time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Legendary = require(ReplicatedStorage.Shared.Config.Legendary)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local BiomeTypes = require(ReplicatedStorage.Shared.Types.Biome)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Parent.Theme)
local Film = require(script.Parent.Film)
local FilmWay = require(script.Parent.FilmWay)
local Moment = require(script.Parent.Moment)

type ClientContext = ClientContext.ClientContext
type Trove = Packages.Trove

local NAME = "LegendaryScene"
local PLACE = Theme.Hud.Scene

-- What is on screen: nothing, a beast this client looks for since `since`, or the film of one.
type Phase = "none" | "looking" | "playing"
type State = {
	phase: Phase,
	news: BiomeTypes.LegendaryView?,
	since: number,
	at: Vector3,
	-- The place whose ground the map draws for the film, and since when.
	visited: Vector3?,
	visitedSince: number,
	-- The side it is seen from.
	way: Film.Way,
}

local function newState(): State
	return {
		phase = "none",
		news = nil,
		since = 0,
		at = Vector3.zero,
		visited = nil,
		visitedSince = 0,
		way = PLACE,
	}
end

local LegendaryScene = {}

-- Whether the scene told of the last Legendary, or is about to: then the banner does not. It stays so until
-- the next one.
local tells = false
function LegendaryScene.tells(): boolean
	return tells
end

-- Whether nothing the player does would be lost by looking away. While this film plays, it is the one that
-- does.
local function isFree(ctx: ClientContext, film: Film.Handle?): boolean
	return Moment.of(ctx) == "home" and Film.isClear(ctx, film)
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

-- Whether the ground around the beast at `at` is drawn: from home, the player's client draws none of it, and
-- it comes a few pieces each frame. After `DressSeconds` the film goes on without what is missing. `now` is
-- the time of the clock.
local function isDressed(ctx: ClientContext, state: State, at: Vector3, now: number): boolean
	if state.visited ~= at then
		state.visited, state.visitedSince = at, now
		ctx.MapPieceView.visit(at)
	end
	return ctx.MapPieceView.isDressed() or now - state.visitedSince >= PLACE.DressSeconds
end

-- The functions that start `film`, once it is open, and that end it.
local function filmOf(
	ctx: ClientContext,
	film: Film.Handle,
	state: State,
	trove: Trove
): ((news: BiomeTypes.LegendaryView) -> (), () -> ())
	local function start(news: BiomeTypes.LegendaryView)
		state.phase = "playing"
		film.name.say(BeastRegistry.get(news.species).name)
		film.line.say(string.format(Copy.Hud.Scene, news.biome))
	end
	local function stop()
		film.close()
		state.phase, state.visited = "none", nil
		ctx.MapPieceView.visit(nil)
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
	film: Film.Handle,
	state: State,
	acts: {
		read start: (news: BiomeTypes.LegendaryView) -> (),
		read stop: () -> (),
	}
): (() -> (), (passed: number) -> ())
	local clock = ctx.deps.clock or os.clock
	-- Ends the film for who got busy; one that hardly began told nothing, and the banner does.
	local function cut()
		if state.phase ~= "none" then
			tells = state.phase == "playing" and clock() - state.since >= PLACE.Told
			acts.stop()
		end
	end
	-- Looks for the beast, `passed` seconds after the news, and starts the film of it.
	local function look(passed: number)
		local news = state.news
		local at = if news then find(ctx, news) else nil
		if not isFree(ctx, film) or (at == nil and passed >= PLACE.FindSeconds) then
			cut()
		elseif news and at and isDressed(ctx, state, at, clock()) then
			local way = FilmWay.clear(at, PLACE, ctx.MapPieceView.around(at, PLACE.Far))
			if film.open(Film.cameraAt(at, 0, way)) then
				state.at, state.since, state.way = at, clock(), way
				acts.start(news)
			else
				cut()
			end
		end
	end
	return cut, look
end

-- Has the film follow the news and the time.
local function follow(ctx: ClientContext, film: Film.Handle, trove: Trove)
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock == nil or ctx.deps.film == nil or frame == nil then
		return
	end
	local state = newState()
	local start, stop = filmOf(ctx, film, state, trove)
	local cut, look = cutterOf(ctx, film, state, { start = start, stop = stop })
	-- Whether the player was already in the game in the last frame: their pen had come.
	local isIn = false
	-- Before the camera of the training looks at where this one is: this module is the last to connect.
	trove:Connect(ctx.ProgressControls.TrainingChanged, cut)
	trove:Connect(ctx.BiomeControls.LegendaryChanged, function(news: BiomeTypes.LegendaryView?)
		stop()
		-- One that waited since before the player joined is no news: it comes with all the rest.
		tells = news ~= nil
			and isIn
			and not Film.isStill()
			and isFree(ctx, film)
			and BeastRegistry.has((news :: any).species)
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
		elseif not isFree(ctx, film) then
			cut()
		else
			film.shoot(Film.cameraAt(state.at, passed / PLACE.Seconds, state.way))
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
	local film = Film.new(parent, ctx, { name = NAME, hud = hud, raysAt = PLACE.Title }, trove)
	follow(ctx, film, trove)
	return table.freeze({
		instance = film.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return LegendaryScene
