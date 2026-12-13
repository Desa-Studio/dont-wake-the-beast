--!strict
-- World: owns who has which plot and builds the grey map. The map and its pace are in World/Map;
-- where each character goes, in World/Characters; what every client sees of each pen, in
-- World/PenShow, which World updates when a plot changes hands and when Pen says a pen changed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Characters = require(script.Characters)
local Map = require(script.Map)
local PenShow = require(script.PenShow)

type ServerContext = Context.ServerContext
type Session = Context.Session

local World = {}

World.name = "World"

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- Who has each plot, and the plot of each session. No other module writes them.
local owners: { [number]: Session } = {}
local plotOfSession: { [Session]: number } = {}

-- What plot `index` shows of its owner's pen. A spec that boots World without Pen shows the
-- owner alone.
local function viewOf(session: Session): PenShow.View
	local pen: Context.PenService? = ctx.Pen
	local player = session.player
	-- The username: Roblox moderates it, and it is no text the player typed in this game.
	return {
		userId = player.UserId,
		name = player.Name,
		entries = if pen then pen.entriesOf(session) else {},
		coins = if pen then pen.uncollectedOf(session) else nil,
		rate = if pen then pen.rateOf(session) else nil,
	}
end

-- Shows on plot `index` its owner's pen as it is now, or a free plot. Without a map, nothing.
local function showPlot(index: number)
	if not PenShow.has(index) then
		return
	end
	local owner = owners[index]
	PenShow.write(index, if owner then viewOf(owner) else nil)
end

-- Shows the pen of `session` again, if it has a plot.
local function showPenOf(session: Session)
	local index = plotOfSession[session]
	if index then
		showPlot(index)
	end
end

local function onPlot(index: number, model: Model)
	PenShow.plot(index, model)
	showPlot(index)
end

local function onSign(index: number, labels: Map.SignLabels)
	PenShow.sign(index, labels)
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
			showPlot(index)
			session.trove:Add(function()
				-- What the plot showed goes before the plot is free (focus 4 of plan.md).
				PenShow.write(index, nil)
				owners[index] = nil
				plotOfSession[session] = nil
			end)
			local character = session.player.Character
			if character then
				Characters.place(index, character)
			end
			ctx.PlayerStateSync.set(session, "plot", index)
			return
		end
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
-- each pen again when it gets ready or changes.
function World.start()
	Characters.registerGroup()
	Map.build(ctx.deps, connections, { plot = onPlot, sign = onSign })
	connections:Add(ctx.PlayerSession.observe(admit))
	connections:Connect(ctx.PlayerSession.SessionReady, showPenOf)
	local pen: Context.PenService? = ctx.Pen
	if pen then
		connections:Connect(pen.PenChanged, showPenOf)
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

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.WorldService = World

return service
