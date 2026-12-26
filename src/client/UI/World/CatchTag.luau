--!strict
-- CatchTag: what the player has just taken (spec 012, BG): its name, in the color of its rarity, over what it will
-- make each second, on the beast for a moment. Of a species they never brought home it only says New!, in that
-- color: what it is, they find out at home. Of a cart it tells the last one in. It is on the body of the beast, so
-- the bars, the orders and the arrows on the way stay in sight, and never over a piece of the HUD; while the camera
-- looks at something else, as the mother that wakes up, its time waits.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local DeliveryScene = require(script.Parent.Parent.Hud.DeliveryScene)
local Film = require(script.Parent.Parent.Hud.Film)
local HudLayout = require(script.Parent.Parent.Hud.HudLayout)
local HudPieces = require(script.Parent.Parent.Hud.HudPieces)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local FloatingGain = require(script.Parent.FloatingGain)
local Overhead = require(script.Parent.Overhead)

type ClientContext = ClientContext.ClientContext

local NAME = "CatchTag"
local LOOK = Theme.Guide.Catch
local GAIN = Theme.Guide.Gain

-- The catch being told: the beast, whether the player never brought one home, for how long it was in sight, for how
-- long it was not, whether what it is was written already, where there is room for it on the screen, nil without
-- any, and how long until the next look at that. That place is how far from the beast it goes, right and down, in its
-- own widths and heights.
type Catch = {
	read id: string,
	read species: string,
	read isNew: boolean,
	shown: number,
	waited: number,
	isWritten: boolean,
	room: Vector2?,
	untilLook: number,
}

local CatchTag = {}

local function newCatch(ctx: ClientContext, beast: TripTypes.TripBeast): Catch
	local collection = ctx.CollectionControls
	return {
		id = beast.id,
		species = beast.species,
		isNew = collection.isLoaded() and collection.view().obtained[beast.species] == nil,
		shown = 0,
		waited = 0,
		isWritten = false,
		room = nil,
		untilLook = 0,
	}
end

-- The model of the beast `id` that somebody carries, or nil until the server shows it.
local function modelOf(ctx: ClientContext, id: string): Model?
	for model in ctx.BeastView.carried() do
		if model:GetAttribute("BeastId") == id then
			return model
		end
	end
	return nil
end

-- The mutation the server shows on `model`, or nil.
local function mutationOf(model: Model): Beast.Mutation?
	local value = model:GetAttribute("Mutation")
	-- Reason: it is one of the keys of Mutations, which are the mutations there are.
	return if type(value) == "string" and (Mutations :: any)[value] then value :: any else nil
end

-- What `entry` will make each second in the own pen, as its delivery will say.
local function rateOf(ctx: ClientContext, entry: Economy.PenEntry): number
	local passes = ctx.ShopControls.view().passes
	local bonus = ShopRules.coinsMultiplier(
		table.find(passes, "DoubleCoins") ~= nil,
		table.find(passes, "Vip") ~= nil
	)
	return EconomyRules.rate({ entry }, ctx.EconomyControls.upgrades().Feeder, bonus)
end

-- Writes on `label` what `catch`, the beast of `model`, is.
local function write(label: FloatingGain.Label, ctx: ClientContext, catch: Catch, model: Model)
	local species = catch.species
	label.nameFill.Color = Theme.Rarities[BeastRegistry.get(species).rarity].Label
	FloatingGain.alone(label, catch.isNew)
	if catch.isNew then
		Layers.write(label.name, Copy.Home.Catch.New)
		Layers.write(label.number, "")
		return
	end
	local size = model:GetAttribute(CreatureView.SizeAttribute)
	local entry: Economy.PenEntry = {
		species = species,
		mutation = mutationOf(model),
		size = SizeRules.read(if type(size) == "string" then size else nil),
	}
	local name = DeliveryScene.nameOf(entry)
	if entry.size then
		name = string.format(Copy.Home.Party.Mutated, Copy.Sizes[entry.size].Name, name)
	end
	Layers.write(label.name, name)
	Layers.write(
		label.number,
		string.format(Copy.Home.Party.Gain, Format.perSecond(rateOf(ctx, entry)))
	)
end

-- Whether a box of `size` px around `middle` is whole on the screen of `hud` and touches none of `places`.
local function fits(hud: GuiObject, places: { Rect }, middle: Vector2, size: Vector2): boolean
	local from, to = hud.AbsolutePosition, hud.AbsolutePosition + hud.AbsoluteSize
	local low, high = middle - size / 2, middle + size / 2
	local isInside = low.X >= from.X and low.Y >= from.Y and high.X <= to.X and high.Y <= to.Y
	return isInside and not HudPieces.covers(places, middle, size)
end

-- Where there is room on the screen for a label of `size` px about `place`, as a Catch says it; nil without any, or
-- while the player looks at something else. It stays at `last` while it fits there; to show anew it needs a gap around
-- it, so that it does not come and go.
local function roomFor(
	ctx: ClientContext,
	hud: Instance,
	place: Vector3,
	size: Vector2,
	last: Vector2?
): Vector2?
	local toScreen = ctx.deps.toScreen
	local middle = if toScreen then toScreen(place) else nil
	if middle == nil or not hud:IsA("GuiObject") or not hud.Visible then
		return nil
	elseif Film.isPlaying() or ctx.PanelControls.current() then
		return nil
	end
	local places = HudPieces.places(hud)
	table.move(HudPieces.thumbs(ctx.deps.guiRoot, hud), 1, 2, #places + 1, places)
	if last and fits(hud, places, middle + size * last, size) then
		return last
	end
	local roomy = size + Vector2.one * 2 * LOOK.Gap
	for _, aside in { 0, -LOOK.Aside } do
		for drop = 0, LOOK.Drop, LOOK.Step do
			local room = Vector2.new(aside, drop)
			if fits(hud, places, middle + size * room, roomy) then
				return room
			end
		end
	end
	return nil
end

-- `place`, nearer to the camera and at the same point of the screen: what stands between them does not cover it.
local function before(ctx: ClientContext, place: Vector3): Vector3
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	local way = if camera then camera - place else Vector3.zero
	return if way.Magnitude > 2 * LOOK.Near then place + way.Unit * LOOK.Near else place
end

-- How big a label that is in sight since `shown` seconds ago is, as a share of its size.
local function popOf(shown: number): number
	local share = math.min(1, shown / LOOK.PopSeconds)
	local popped = TweenService:GetValue(share, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	return LOOK.From + (1 - LOOK.From) * popped
end

-- Moves `label`, of `box` px, on by `seconds` for `catch`; false once it is told, or there is no telling it.
local function step(
	label: FloatingGain.Label,
	ctx: ClientContext,
	hud: Instance,
	box: Vector2,
	catch: Catch,
	seconds: number
): boolean
	if catch.shown >= LOOK.Seconds or catch.waited > LOOK.Wait then
		return false
	end
	local model, place = modelOf(ctx, catch.id), ctx.Carry.placeOf(catch.id)
	if model == nil or place == nil then
		label.gui.Enabled = false
		catch.waited += seconds
		return true
	end
	local share = catch.shown / LOOK.Seconds
	local risen = place + Vector3.yAxis * LOOK.Rise * share
	catch.untilLook -= seconds
	if catch.untilLook <= 0 then
		catch.untilLook = BeastLook.ViewCheckSeconds
		catch.room = roomFor(ctx, hud, risen, box, catch.room)
	end
	local room = catch.room
	label.gui.Enabled = room ~= nil
	if room then
		if not catch.isWritten then
			catch.isWritten = true
			write(label, ctx, catch, model)
		end
		catch.shown += seconds
		local size = box * popOf(catch.shown)
		label.gui.Size = UDim2.fromOffset(size.X, size.Y)
		label.anchor.Position = before(ctx, risen)
		label.gui.SizeOffset = Vector2.new(room.X, -room.Y)
		FloatingGain.fade(label, math.clamp((share - (1 - LOOK.Fade)) / LOOK.Fade, 0, 1))
	else
		catch.waited += seconds
	end
	return true
end

-- Has `label` tell each beast that comes into the cargo, in the px that `boxOf` says.
local function follow(
	label: FloatingGain.Label,
	ctx: ClientContext,
	hud: Instance,
	trove: Packages.Trove,
	boxOf: (isNew: boolean) -> Vector2
)
	local had: { [string]: true }, catch: Catch? = {}, nil
	local function look(cargo: { TripTypes.TripBeast }): Catch?
		local now: { [string]: true }, last: Catch? = {}, catch
		for _, beast in cargo do
			now[beast.id] = true
			if not had[beast.id] and BeastRegistry.has(beast.species) then
				last = newCatch(ctx, beast)
			end
		end
		had = now
		return if last and now[last.id] then last else nil
	end
	look(ctx.TripControls.cargo())
	trove:Connect(ctx.TripControls.CargoChanged, function()
		catch = look(ctx.TripControls.cargo())
		label.gui.Enabled = label.gui.Enabled and catch ~= nil
	end)
	trove:Connect(assert(ctx.deps.frame, "no frame"), function(seconds: number)
		if catch == nil then
			return
		end
		debug.profilebegin(NAME)
		if not step(label, ctx, hud, boxOf(catch.isNew), catch, seconds) then
			label.gui.Enabled = false
			catch = nil
		end
		debug.profileend()
	end)
end

-- Builds the screen: an empty frame in the HUD, `parent`, the label under `deps.guiRoot` and what it hangs
-- from under `deps.worldRoot`. Without those, as in the test of a controller, it shows nothing.
function CatchTag.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local guiRoot, worldRoot = ctx.deps.guiRoot, ctx.deps.worldRoot
	if guiRoot and worldRoot and ctx.deps.frame then
		local holder: ScreenGui = trove:Add(Overhead.new(NAME))
		local label = FloatingGain.new(holder, worldRoot, NAME)
		trove:Add(label.anchor)
		label.gui.Brightness = LOOK.Bright
		local factor = 1
		HudLayout.follow(parent, trove, function(compact: boolean)
			factor = if compact then GAIN.Compact else 1
		end)
		follow(label, ctx, parent, trove, function(isNew: boolean): Vector2
			return (if isNew then LOOK.New else LOOK.Size) * factor
		end)
		holder.Parent = guiRoot
	end
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return CatchTag
