--!strict
-- WeightIndicator: a mark over each sleeping beast near the camera that says whether the local
-- player would bring it home asleep (Easy), restless (Risky) or not at all (Too heavy), after
-- HaulRules: with the player's Speed, the size of the beast, the straight way to the delivery zone of
-- their own plot and everything they already carry (decision D124). The marks are BillboardGuis
-- in a folder of their own under the PlayerGui, made as more beasts come near and reused after
-- that. Of two that would cover each other only the one of the nearer beast shows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local HudLayout = require(script.Parent.Parent.Hud.HudLayout)
local HudPieces = require(script.Parent.Parent.Hud.HudPieces)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local WeightMark = require(script.Parent.WeightMark)

type ClientContext = ClientContext.ClientContext
type NearBeast = ClientContext.NearBeast
type Indicator = MovementRules.Indicator

local NAME = "WeightIndicator"
local FOLDER_NAME = "WeightMarks"
local MARK = Theme.Sizes.WeightMark
-- The Speed of a new player, while the server has sent none or sent one that is not a number.
local NEW_PLAYER_SPEED = 0

-- What a beast gets: its mark, and how far it is from the player.
type Marked = { read beast: NearBeast, read indicator: Indicator, read away: number }

local WeightIndicator = {}

-- The Speed the server sent for the local player: that of a new player while it is missing or is
-- not a finite number of 0 or more (NaN compares false).
local function speedOf(speed: unknown): number
	return if type(speed) == "number"
			and speed >= 0
			and speed < math.huge
		then speed
		else NEW_PLAYER_SPEED
end

-- The size of each beast the local player carries, by its id, as the server shows it on its model.
local function sizesOf(ctx: ClientContext): { [string]: Beast.Size }
	local sizes: { [string]: Beast.Size } = {}
	for model, carrier in ctx.BeastView.carried() do
		local id = model:GetAttribute("BeastId")
		local value = model:GetAttribute(CreatureView.SizeAttribute)
		local size = SizeRules.read(if type(value) == "string" then value else nil)
		if carrier == ctx.deps.userId and type(id) == "string" and size then
			sizes[id] = size
		end
	end
	return sizes
end

-- The beasts the local player carries, in their arms or in their cart, with their bars at `now`.
local function ridersOf(ctx: ClientContext, now: number): { HaulRules.Rider }
	local riders: { HaulRules.Rider } = {}
	local cargo = ctx.TripControls.cargo()
	local sizes: { [string]: Beast.Size } = if #cargo > 0 then sizesOf(ctx) else {}
	for _, bar in cargo do
		-- A species this client does not know, after an update of the server, has no weight here.
		if BeastRegistry.has(bar.species) then
			local rider: HaulRules.Rider = {
				species = bar.species,
				size = sizes[bar.id],
				sleep = SleepRules.meterAt(bar, now),
			}
			table.insert(riders, rider)
		end
	end
	return riders
end

-- The way home the local player would make now, or nil while they have no plot to go to.
local function haulOf(ctx: ClientContext): HaulRules.Haul?
	local plot = OwnPlot.layout(ctx)
	if plot == nil then
		return nil
	end
	local serverTime = ctx.deps.serverTime
	local now = if serverTime then serverTime() else 0
	local cart, levels = ctx.CartControls.view(), ctx.EconomyControls.upgrades()
	local inCart = cart ~= nil and cart.mode == "out"
	return {
		home = plot.delivery.center,
		speed = speedOf(ctx.ClientState.get("speed")),
		inCart = inCart,
		riders = ridersOf(ctx, now),
		calms = ctx.TripControls.calmCharges(),
		cage = if inCart then ctx.CartControls.cageAt(now) or 0 else 0,
		softGrip = UpgradeRules.effect("SoftGrip", levels.SoftGrip),
		suspension = UpgradeRules.effect("Suspension", levels.Suspension),
	}
end

-- The sleeping beasts near the camera with their marks for `haul`, the nearest to the player first.
local function markedOf(ctx: ClientContext, haul: HaulRules.Haul): { Marked }
	local ownPosition = ctx.deps.ownPosition
	local here = if ownPosition then ownPosition() else nil
	local marked: { Marked } = {}
	for _, beast in ctx.BeastView.sleepingNear(BeastLook.MarkDistance) do
		if BeastRegistry.has(beast.species) then
			local at = { x = beast.position.X, z = beast.position.Z }
			local find = { species = beast.species, size = SizeRules.read(beast.size), at = at }
			table.insert(marked, {
				beast = beast,
				indicator = HaulRules.mark(haul, find),
				away = if here then (beast.position - here).Magnitude else 0,
			})
		end
	end
	table.sort(marked, function(a: Marked, b: Marked): boolean
		return if a.away == b.away then a.beast.id < b.beast.id else a.away < b.away
	end)
	return marked
end

-- Those of `marked` whose marks, at `factor` times their size, show whole: in front of the camera,
-- clear of every nearer one and not under a button, a bar or a counter of `hud`.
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
	local size = MARK.Size * factor
	local room = size + Vector2.one * MARK.Gap
	local pieces = HudPieces.places(hud)
	local shown: { Marked }, places: { Vector2 } = {}, {}
	for _, one in marked do
		local lift = Vector3.new(0, WeightMark.liftOf(one.beast), 0)
		local at = toScreen(one.beast.position + lift)
		local isClear = at ~= nil and not HudPieces.covers(pieces, at, size)
		for _, place in places do
			local off = if at then (at - place):Abs() else Vector2.zero
			isClear = isClear and (off.X >= room.X or off.Y >= room.Y)
		end
		if at and isClear then
			table.insert(shown, one)
			table.insert(places, at)
		end
	end
	return shown
end

-- The marks there are, and what makes one more.
type Marks = { read all: { WeightMark.Mark }, read make: () -> WeightMark.Mark }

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

-- Builds the screen: an empty frame in the HUD, `parent`, and the folder of the marks under
-- `deps.guiRoot`. Without a guiRoot, as in the test of a controller, it shows no mark.
function WeightIndicator.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local folder: Folder = trove:Add(Instance.new("Folder"))
	folder.Name = FOLDER_NAME
	local all: { WeightMark.Mark } = {}
	local marks: Marks = {
		all = all,
		make = function(): WeightMark.Mark
			local mark = WeightMark.new(folder, trove)
			table.insert(all, mark)
			return mark
		end,
	}
	trove:Add(function()
		for _, mark in all do
			WeightMark.rest(mark)
		end
	end)
	local sinceCheck = 0
	local function refresh()
		local factor = if HudLayout.isCompact(parent) then MARK.Compact else 1
		local haul = haulOf(ctx)
		local marked = if haul then markedOf(ctx, haul) else {}
		showAll(marks, clearOf(ctx, marked, factor, parent), factor)
	end
	local frame = ctx.deps.frame
	if frame and ctx.deps.guiRoot then
		trove:Connect(frame, function(seconds: number)
			sinceCheck += seconds
			if sinceCheck >= BeastLook.ViewCheckSeconds then
				sinceCheck = 0
				refresh()
			end
		end)
	end
	root.Parent = parent
	folder.Parent = ctx.deps.guiRoot
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return WeightIndicator
