--!strict
-- World: owns who has which plot and builds the grey map. The map and its pace are in World/Map;
-- where each character goes, in World/Characters; what every client sees of each pen, in
-- World/PenShow, and of each treadmill, in World/TreadmillShow; the biomes and their gates, in
-- World/Strips. World updates them when a plot changes hands, when a session gets ready, when Pen
-- says a pen changed, when somebody gets on or off a treadmill and when somebody is reborn, and
-- moves a character into the collision group of its biomes when its session gets ready and when
-- Biomes opens one (decision D78).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.World)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Characters = require(script.Characters)
local Map = require(script.Map)
local PenShow = require(script.PenShow)
local TreadmillShow = require(script.TreadmillShow)

type ServerContext = Context.ServerContext
type Session = Context.Session

local SCOPE = "World"

local World = {}

World.name = "World"

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- Who has each plot, and the plot of each session. No other module writes them.
local owners: { [number]: Session } = {}
local plotOfSession: { [Session]: number } = {}

-- What plot `index` shows of its owner's pen. A spec that boots World without Pen or Rebirth
-- shows the owner alone.
local function viewOf(session: Session): PenShow.View
	local pen: Context.PenService? = ctx.Pen
	local rebirth: Context.RebirthService? = ctx.Rebirth
	local player = session.player
	-- The username: Roblox moderates it, and it is no text the player typed in this game.
	return {
		userId = player.UserId,
		name = player.Name,
		entries = if pen then pen.entriesOf(session) else {},
		coins = if pen then pen.uncollectedOf(session) else nil,
		rate = if pen then pen.rateOf(session) else nil,
		rebirths = if rebirth then rebirth.rebirthsOf(session) else nil,
		bed = if pen then pen.bedOf(session) else nil,
	}
end

-- What plot `index` shows of its owner's treadmill. A spec that boots World without Treadmill
-- shows that of a new player: level 0, nobody training.
local function treadmillViewOf(session: Session): TreadmillShow.View
	local treadmill: Context.TreadmillService? = ctx.Treadmill
	if treadmill == nil then
		return { level = 0, trainingUserId = nil }
	end
	return {
		level = treadmill.levelOf(session),
		trainingUserId = if treadmill.isTraining(session) then session.player.UserId else nil,
	}
end

-- Shows on plot `index` its owner's pen as it is now, or a free plot. Without a map, nothing.
local function showPen(index: number)
	if not PenShow.has(index) then
		return
	end
	local owner = owners[index]
	PenShow.write(index, if owner then viewOf(owner) else nil)
end

-- Shows on plot `index` its owner's treadmill as it is now, or a free plot's.
local function showTreadmill(index: number)
	if not TreadmillShow.has(index) then
		return
	end
	local owner = owners[index]
	TreadmillShow.write(index, if owner then treadmillViewOf(owner) else nil)
end

local function showPlot(index: number)
	showPen(index)
	showTreadmill(index)
end

-- A listener that runs `show` on the plot of the session it hears of, if it has one.
local function onPlotOf(show: (index: number) -> ()): (session: Session) -> ()
	return function(session: Session)
		local index = plotOfSession[session]
		if index then
			show(index)
		end
	end
end

local function onPlot(index: number, model: Model)
	PenShow.plot(index, model)
	TreadmillShow.plot(index, model)
	showPlot(index)
end

local function onSign(index: number, labels: Map.SignLabels)
	PenShow.sign(index, labels)
end

-- Runs `clear` on plot `index`, which is being freed. A throw is counted and logged instead of
-- raised, so that the plot is freed and the rest of the session closes anyway.
local function clearSafely(index: number, what: string, clear: () -> ())
	local ok, failure = pcall(clear)
	if not ok then
		Log.count(SCOPE, "release_failed")
		Log.warn(SCOPE, `clearing the {what} of plot {index} failed: {failure}`)
	end
end

-- Frees plot `index` of `session`. What the plot showed goes before the plot is free (focus 4 of
-- plan.md).
local function release(index: number, session: Session)
	clearSafely(index, "pen", function()
		PenShow.write(index, nil)
	end)
	clearSafely(index, "treadmill", function()
		TreadmillShow.write(index, nil)
	end)
	owners[index] = nil
	plotOfSession[session] = nil
end

-- Gives `session` the first free plot, if any, until the session closes, puts the character it
-- already has there and tells its client the plot's number. A session that has a plot, or that
-- is no longer the open session of its player, is left as it is.
local function assign(session: Session)
	if plotOfSession[session] or ctx.PlayerSession.get(session.player) ~= session then
		return
	end
	for index = 1, Config.PlotCount do
		if owners[index] == nil then
			owners[index] = session
			plotOfSession[session] = index
			-- Before anything that can throw, so that the plot is freed whatever happens next.
			session.trove:Add(function()
				release(index, session)
			end)
			showPlot(index)
			local character = session.player.Character
			if character then
				-- Through Movement: a player who waited for a plot may be carrying a beast (D57).
				Characters.place(index, character, session, ctx.Movement)
			end
			ctx.PlayerStateSync.set(session, "plot", index)
			return
		end
	end
end

-- Puts the characters of `session` in the collision group of the biomes its player has open. A
-- spec that boots World without Biomes leaves everybody in the group of the first biome.
local function applyGroup(session: Session)
	local biomes: Context.BiomesService? = ctx.Biomes
	if biomes then
		Characters.setGroup(session, Characters.groupFor(biomes.ownedOf(session)))
	end
end

-- Hands out a plot to `session` and follows its characters.
local function admit(session: Session)
	assign(session)
	Characters.follow(session, function(): number?
		return plotOfSession[session]
	end)
end

-- Stores dependencies and creates state. Must not yield.
function World.init(context: ServerContext)
	ctx = context
end

-- Starts building the map, where the server has a root for it, hands out the plots and shows
-- each plot again when its session gets ready and each pen, treadmill and sign when they change;
-- keeps each character in the collision group of its player's biomes.
function World.start()
	Characters.registerGroup()
	Map.build(ctx.deps, connections, { plot = onPlot, sign = onSign })
	connections:Add(ctx.PlayerSession.observe(admit))
	connections:Connect(ctx.PlayerSession.SessionReady, onPlotOf(showPlot))
	connections:Connect(ctx.PlayerSession.SessionReady, applyGroup)
	local biomes: Context.BiomesService? = ctx.Biomes
	if biomes then
		connections:Connect(biomes.BiomeOpened, applyGroup)
	end
	local pen: Context.PenService? = ctx.Pen
	local treadmill: Context.TreadmillService? = ctx.Treadmill
	local rebirth: Context.RebirthService? = ctx.Rebirth
	if pen then
		connections:Connect(pen.PenChanged, onPlotOf(showPen))
	end
	if treadmill then
		connections:Connect(treadmill.TrainingChanged, onPlotOf(showTreadmill))
	end
	if rebirth then
		-- The level of the treadmill and the rebirths on the sign.
		connections:Connect(rebirth.Rebirthed, onPlotOf(showPlot))
	end
end

-- The plot of `session`, from 1 to PlotCount, or nil when the row was full or the session has
-- closed. A session gets its plot here if it has none yet: a module that hears of a session
-- before this one does can already ask.
function World.plotOf(session: Session): number?
	assign(session)
	return plotOfSession[session]
end

-- Whether `position` is inside the zone that `pick` takes from the plot of `session`. The plot
-- of another player does not count. Only the place on the ground matters, not the height.
local function isInOwnZone(
	session: Session,
	position: Vector3,
	pick: (plot: WorldLayout.Plot) -> WorldLayout.Zone
): boolean
	local index = World.plotOf(session)
	if index == nil then
		return false
	end
	local zone = pick(WorldLayout.plot(index))
	return WorldLayout.inRectangle({ x = position.X, z = position.Z }, zone.center, zone.size)
end

-- Whether `position` is inside the delivery zone of the plot of `session`.
function World.isInDeliveryZone(session: Session, position: Vector3): boolean
	return isInOwnZone(session, position, function(plot)
		return plot.delivery
	end)
end

-- Whether `position` is on the collect plate of the plot of `session` (decision D62).
function World.isOnCollectPlate(session: Session, position: Vector3): boolean
	return isInOwnZone(session, position, function(plot)
		return plot.plate
	end)
end

-- Whether `position` is inside the plot of `session`, PlotWidth by PlotDepth around its middle.
function World.isInOwnPlot(session: Session, position: Vector3): boolean
	return isInOwnZone(session, position, function(plot)
		return { center = plot.origin, size = { x = Config.PlotWidth, z = Config.PlotDepth } }
	end)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.WorldService = World

return service
