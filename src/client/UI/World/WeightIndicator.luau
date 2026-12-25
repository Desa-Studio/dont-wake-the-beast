--!strict
-- WeightIndicator: a mark over each sleeping beast near the camera that says whether the local
-- player would bring it home asleep (Easy), restless (Risky) or not at all (Too heavy), after
-- HaulRules: with the player's Speed, the size of the beast, the straight way to the delivery zone of
-- their own plot and everything they already carry (decision D124). The marks are BillboardGuis
-- in a holder of their own under the PlayerGui, made as more beasts come near and reused after
-- that. Of two that would cover each other only the one of the nearer beast shows, and it stays until
-- the other is clearly nearer. One that heard the player does not let them take it: its mark says so instead, and
-- trembles, until it forgets. Nothing shows for a player with no room for another beast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Tremble = require(script.Parent.Parent.Motion.Tremble)
local HudLayout = require(script.Parent.Parent.Hud.HudLayout)
local HudPieces = require(script.Parent.Parent.Hud.HudPieces)
local OwnHaul = require(script.Parent.Parent.OwnHaul)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local Overhead = require(script.Parent.Overhead)
local WeightMark = require(script.Parent.WeightMark)

type ClientContext = ClientContext.ClientContext
type NearBeast = ClientContext.NearBeast
type Indicator = WeightMark.Indicator

local NAME = "WeightIndicator"
local HOLDER_NAME = "WeightMarks"
local MARK = Theme.Sizes.WeightMark

-- What a beast gets: its mark, how far from the player it counts as, and whether its mark shows now.
type Marked = {
	read beast: NearBeast,
	read indicator: Indicator,
	read away: number,
	read shows: boolean,
}

local WeightIndicator = {}

-- Whether the local player has room for one more beast: in their cart, if it is out, or in their arms.
local function hasRoom(ctx: ClientContext): boolean
	local cart = ctx.CartControls.view()
	local slots = if cart and cart.mode == "out" then cart.slots else Trip.ArmSlots
	return #ctx.TripControls.cargo() < slots
end

-- The sleeping beasts near the camera with their marks for `haul`, the nearest to the player first. One
-- of `shown`, the beasts whose marks show now, counts as a little nearer: walking between two whose
-- marks cover each other does not swap them back and forth.
local function markedOf(
	ctx: ClientContext,
	haul: HaulRules.Haul,
	shown: { [string]: boolean }
): { Marked }
	local ownPosition = ctx.deps.ownPosition
	local here = if ownPosition then ownPosition() else nil
	local marked: { Marked } = {}
	for _, beast in ctx.BeastView.sleepingNear(BeastLook.MarkDistance) do
		if BeastRegistry.has(beast.species) then
			local at = { x = beast.position.X, z = beast.position.Z }
			local find = { species = beast.species, size = SizeRules.read(beast.size), at = at }
			local away = if here then (beast.position - here).Magnitude else 0
			local says: Indicator = HaulRules.mark(haul, find)
			if ctx.BeastView.hasHeard(beast.body) then
				says = "heard"
			end
			table.insert(marked, {
				beast = beast,
				indicator = says,
				away = if shown[beast.id] then away - MARK.KeepStuds else away,
				shows = shown[beast.id] == true,
			})
		end
	end
	table.sort(marked, function(a: Marked, b: Marked): boolean
		return if a.away == b.away then a.beast.id < b.beast.id else a.away < b.away
	end)
	return marked
end

-- Those of `marked` whose marks, at `factor` times their size, show whole: in front of the camera,
-- clear of every nearer one and not under a button, a bar or a counter of `hud`. One that does not
-- show yet also needs a gap around it: walking along the edge does not have it come and go.
local function clearOf(
	ctx: ClientContext,
	marked: { Marked },
	factor: number,
	hud: Instance
): { Marked }
	local toScreen = ctx.deps.toScreen
	if toScreen == nil or #marked == 0 then
		return marked
	end
	local pieces = HudPieces.places(hud)
	local shown: { Marked }, places: { { read at: Vector2, read size: Vector2 } } = {}, {}
	for _, one in marked do
		-- The outline goes around the pill.
		local size = (WeightMark.sizeOf(one.indicator) + Vector2.one * 2 * MARK.Stroke) * factor
		local lift = Vector3.new(0, WeightMark.liftOf(one.beast), 0)
		local at = toScreen(one.beast.position + lift)
		local room = if one.shows then size else size + Vector2.one * MARK.Gap
		local isClear = at ~= nil and not HudPieces.covers(pieces, at, room)
		for _, place in places do
			local off = if at then (at - place.at):Abs() else Vector2.zero
			local apart = room + (place.size - size) / 2
			isClear = isClear and (off.X >= apart.X or off.Y >= apart.Y)
		end
		if at and isClear then
			table.insert(shown, one)
			table.insert(places, { at = at, size = size })
		end
	end
	return shown
end

-- The marks there are, and what makes one more.
type Marks = { read all: { WeightMark.Mark }, read make: () -> WeightMark.Mark }

-- The ids of the beasts that `all` are over now.
local function shownOf(all: { WeightMark.Mark }): { [string]: boolean }
	local shown: { [string]: boolean } = {}
	for _, mark in all do
		if mark.beast then
			shown[mark.beast] = true
		end
	end
	return shown
end

-- Has `marks` show `shown` and nothing else: a beast keeps the mark it had.
local function showAll(marks: Marks, shown: { Marked }, factor: number)
	local byBeast: { [string]: WeightMark.Mark }, free: { WeightMark.Mark } = {}, {}
	local isShown: { [string]: boolean } = {}
	for _, one in shown do
		isShown[one.beast.id] = true
	end
	for _, mark in marks.all do
		if mark.beast and isShown[mark.beast] then
			byBeast[mark.beast] = mark
		else
			table.insert(free, mark)
		end
	end
	for _, one in shown do
		local mark = byBeast[one.beast.id] or table.remove(free) or marks.make()
		WeightMark.show(mark, one.beast, one.indicator, factor)
	end
	for _, mark in free do
		WeightMark.hide(mark)
	end
end

-- No marks yet, with what makes them in `holder`; `trove` takes them out of the loop of Motion.
local function newMarks(holder: ScreenGui, trove: Packages.Trove): Marks
	local all: { WeightMark.Mark } = {}
	trove:Add(function()
		for _, mark in all do
			WeightMark.rest(mark)
		end
	end)
	return {
		all = all,
		make = function(): WeightMark.Mark
			local mark = WeightMark.new(holder, trove)
			table.insert(all, mark)
			return mark
		end,
	}
end

-- Shakes those of `all` that say that a beast heard the player, `phase` radians on.
local function tremble(all: { WeightMark.Mark }, phase: number)
	for index, mark in all do
		local isHeard = mark.gui.Enabled and mark.indicator == "heard"
		mark.whole.Rotation = if isHeard then Tremble.turn(phase, index) else 0
	end
end

-- Builds the screen: an empty frame in the HUD, `parent`, and the holder of the marks under
-- `deps.guiRoot`. Without a guiRoot, as in the test of a controller, it shows no mark.
function WeightIndicator.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local holder: ScreenGui = trove:Add(Overhead.new(HOLDER_NAME))
	local marks = newMarks(holder, trove)
	local sinceCheck, phase = 0, 0
	local function refresh()
		local factor = if HudLayout.isCompact(parent) then MARK.Compact else 1
		local shows = hasRoom(ctx) and not HudPieces.isAway(parent)
		local haul = if shows then OwnHaul.of(ctx) else nil
		local marked = if haul then markedOf(ctx, haul, shownOf(marks.all)) else {}
		showAll(marks, clearOf(ctx, marked, factor, parent), factor)
	end
	local frame = ctx.deps.frame
	if frame and ctx.deps.guiRoot then
		trove:Connect(frame, function(seconds: number)
			debug.profilebegin(NAME)
			sinceCheck += seconds
			if sinceCheck >= BeastLook.ViewCheckSeconds then
				sinceCheck = 0
				refresh()
			end
			phase = Tremble.pass(phase, seconds)
			tremble(marks.all, phase)
			debug.profileend()
		end)
	end
	-- The bars of the HUD move as soon as the load changes: the next frame looks, not the next check.
	trove:Connect(ctx.TripControls.CargoChanged, function()
		sinceCheck = BeastLook.ViewCheckSeconds
	end)
	root.Parent = parent
	holder.Parent = ctx.deps.guiRoot
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return WeightIndicator
