--!strict
-- StandRules: where the stands of a plot are (Config/Stands) and what standing in the circle of one does:
-- its window opens for who stops, closes when they leave and does not come back for who closed it until
-- they step out and in again. Time and place arrive as parameters.
local Stands = require(script.Parent.Parent.Config.Stands)
local World = require(script.Parent.Parent.Config.World)
local InputTypes = require(script.Parent.Parent.Types.Input)
local WorldLayout = require(script.Parent.WorldLayout)

type PanelName = InputTypes.PanelName

-- The circle a player is in, and since when they stand still there, at `from`. `isSpent`: it opened already, or may not open, until they
-- leave it. `isOpen`: the window it opened is still there.
export type State = {
	read panel: PanelName?,
	read since: number,
	read from: WorldLayout.Point?,
	read isSpent: boolean,
	read isOpen: boolean,
}

-- What is known of the player at `now`: their plot, where they stand, whether they carry a beast, pull the
-- cart or train, and the panel that is open. No plot or no character is nil.
export type Look = {
	read plot: number?,
	read at: WorldLayout.Point?,
	read now: number,
	read isBusy: boolean,
	read current: PanelName?,
}

-- What to do with the window of the circle: the one of `State.panel` opens; the one that shows closes.
export type Act = "open" | "close"

local StandRules = {}

-- Nobody in a circle.
local away: State =
	table.freeze({ panel = nil, since = 0, from = nil, isSpent = false, isOpen = false })
StandRules.away = away

local function exists(plot: number): boolean
	return plot % 1 == 0 and plot >= 1 and plot <= World.PlotCount
end

-- Where `spot`, in studs from the middle of the front edge of plot `plot`, is in the world.
function StandRules.place(plot: number, spot: Vector2): WorldLayout.Point
	return { x = WorldLayout.plot(plot).origin.x + spot.X, z = spot.Y }
end

-- The ground the stand of `panel` takes on plot `plot`: the square around its circle. Nil for a panel
-- without a stand and for a plot that does not exist.
function StandRules.spot(plot: number, panel: PanelName): WorldLayout.Zone?
	if not exists(plot) then
		return nil
	end
	for _, stand in Stands.Stands do
		if stand.Panel == panel then
			return {
				center = StandRules.place(plot, stand.At),
				size = { x = Stands.Size, z = Stands.Size },
			}
		end
	end
	return nil
end

-- The panel whose circle on plot `plot` holds `at`; that of `kept`, where the player already was, is wider.
local function holding(plot: number, at: WorldLayout.Point, kept: PanelName?): PanelName?
	-- The place of the player on the plot: one look per frame builds one layout.
	local here = Vector2.new(at.x - WorldLayout.plot(plot).origin.x, at.z)
	for _, stand in Stands.Stands do
		local margin = if stand.Panel == kept then Stands.LeaveMargin else 0
		if (here - stand.At).Magnitude <= Stands.Size / 2 + margin then
			return stand.Panel
		end
	end
	return nil
end

-- Who is in the circle of `panel`, and stands still since `look`.
local function inside(panel: PanelName?, look: Look, isSpent: boolean, isOpen: boolean): State
	return { panel = panel, since = look.now, from = look.at, isSpent = isSpent, isOpen = isOpen }
end

-- Whether who was at `from` still is, give or take.
local function isStill(from: WorldLayout.Point?, at: WorldLayout.Point?): boolean
	if from == nil or at == nil then
		return false
	end
	return Vector2.new(at.x - from.x, at.z - from.z).Magnitude <= Stands.StillStuds
end

-- The state of who is in the circle of `here`, or in none, after `look`, and what to do with its window, or nil.
function StandRules.follow(state: State, here: PanelName?, look: Look): (State, Act?)
	local isAway = here == nil
	local isShown = state.isOpen and look.current == state.panel
	if here ~= state.panel then
		local act: Act? = if isShown then "close" else nil
		if isAway then
			return away, act
		end
		-- Whoever comes in busy or with a window open is not here for this one.
		local isSpent = look.isBusy or (look.current ~= nil and not isShown)
		return inside(here, look, isSpent, false), act
	elseif isAway then
		return away, nil
	end
	if state.isSpent then
		local act: Act? = if isShown and look.isBusy then "close" else nil
		local isOpen = isShown and not look.isBusy
		if isOpen == state.isOpen then
			return state, act
		end
		return inside(here, look, true, isOpen), act
	elseif look.isBusy or look.current ~= nil then
		return inside(here, look, true, false), nil
	elseif not isStill(state.from, look.at) then
		return inside(here, look, false, false), nil
	elseif look.now - state.since < Stands.OpenSeconds then
		return state, nil
	end
	return inside(here, look, true, true), "open"
end

-- As `follow`, for the circles of the plot of `look`.
function StandRules.step(state: State, look: Look): (State, Act?)
	local plot, at = look.plot, look.at
	local here = if plot and at and exists(plot) then holding(plot, at, state.panel) else nil
	return StandRules.follow(state, here, look)
end

-- How full the circle that the player of `state` is in is at `now`, from 0 to 1: as long as they have stood in it.
function StandRules.fullness(state: State, now: number): number
	if state.panel == nil then
		return 0
	elseif state.isSpent then
		return if state.isOpen then 1 else 0
	end
	return math.clamp((now - state.since) / Stands.OpenSeconds, 0, 1)
end

return StandRules
