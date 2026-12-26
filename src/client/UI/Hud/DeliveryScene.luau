--!strict
-- DeliveryScene: three seconds of film for the first beast of its kind that the player brings home (J3-T2 of
-- spec 007): each Epic or Legendary species, and each species in Crystal or in Shadow. And for the very first
-- beast of a player, whatever it is, in the middle of the tutorial (T6 of spec 008). Over their own pen, a
-- shadow; then the beast in its light, its name and what it adds each second, counting up. Who asked Roblox
-- for less motion sees the same without the camera. Who has a window open, trains or still carries something
-- is left alone: the tag over the pen tells them (World/DeliveryTag).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local MomentsTypes = require(ReplicatedStorage.Shared.Types.Moments)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local CollectionBurst = require(script.Parent.Parent.Panels.CollectionBurst)
local CollectionDrawing = require(script.Parent.Parent.Panels.CollectionDrawing)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local Film = require(script.Parent.Film)

type ClientContext = ClientContext.ClientContext
type Party = MomentsTypes.Party
type Trove = Packages.Trove

local NAME = "DeliveryScene"
local LOOK = Theme.Hud.Premiere
local TEXTS = Copy.Home.Party

-- What plays: the party, since when, over which place, its drawing and whether the beast already showed.
type Show = {
	read party: Party,
	read since: number,
	read at: Vector3,
	read drawing: CollectionDrawing.Handle,
	isRevealed: boolean,
}

local DeliveryScene = {}

-- The name of `entry` as the game says it out loud: "Crystal Snorehorn".
function DeliveryScene.nameOf(entry: Economy.PenEntry): string
	local name = BeastRegistry.get(entry.species).name
	return if entry.mutation then string.format(TEXTS.Mutated, entry.mutation, name) else name
end

-- The light behind `entry`: that of its mutation, or that of its rarity.
local function lightOf(entry: Economy.PenEntry): Color3
	local mutation = entry.mutation
	local look = if mutation then BeastLook.Mutations[mutation] else nil
	if look then
		return look.Accent:Lerp(Theme.Colors.White, LOOK.Tint)
	end
	return Theme.Rarities[BeastRegistry.get(entry.species).rarity].Face.Keypoints[1].Value
end

-- Whether nothing the player does would be lost by looking away at `party`. The cart they came with may still be
-- out.
local function isFree(ctx: ClientContext, film: Film.Handle, party: Party): boolean
	return ctx.ProgressControls.training() == nil
		and #ctx.TripControls.cargo() == 0
		and Film.isClear(ctx, film, party.isFirst)
end

-- Where the beast is drawn, in the middle of `film`.
local function buildStage(film: Film.Handle): Frame
	local stage = Layers.frame("Beast", film.root)
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, LOOK.At)
	stage.Size = UDim2.fromScale(LOOK.Share, LOOK.Share)
	stage.SizeConstraint = Enum.SizeConstraint.RelativeYY
	stage.ZIndex = Layers.Z.Icon
	return stage
end

-- What `party` adds, `count` of the way up; whole from the start for so few that it would count in tenths. And what
-- its new species paid as it came.
local function gainOf(party: Party, count: number): string
	local share = if party.coins < LOOK.Least then 1 else count
	local gain = string.format(TEXTS.Gain, Format.perSecond(party.coins * math.clamp(share, 0, 1)))
	return if party.found > 0
		then string.format(TEXTS.Both, gain, Format.short(party.found))
		else gain
end

-- The functions that open the film of a party, move it on and end it.
type Acts = {
	read open: (party: Party) -> boolean,
	read step: (show: Show) -> (),
	read stop: () -> (),
	read current: () -> Show?,
}

-- Turns the light on: the beast in its colors, its name and what it adds, with `burst` for who has motion.
local function reveal(film: Film.Handle, show: Show, burst: () -> ())
	local best = show.party.best
	show.isRevealed = true
	film.rays.ImageColor3 = if show.party.isFirst then LOOK.First else lightOf(best)
	film.name.say(DeliveryScene.nameOf(best))
	film.line.say(gainOf(show.party, 0))
	show.drawing.setFound(true)
	if film.hasCamera() then
		show.drawing.hop()
		burst()
	end
end

local function actsOf(ctx: ClientContext, film: Film.Handle, trove: Trove): Acts
	local clock, stage = ctx.deps.clock or os.clock, buildStage(film)
	local burst, drawn = CollectionBurst.new(stage, trove), trove:Extend()
	local show: Show? = nil
	local function stop()
		show = nil
		film.close()
		drawn:Clean()
	end
	trove:Add(stop)
	return {
		open = function(party: Party): boolean
			local layout = OwnPlot.layout(ctx)
			local at = if layout then Vector3.new(layout.pen.x, 0, layout.pen.z) else nil
			if at == nil or not film.open(Film.cameraAt(at, 0, LOOK), true) then
				return false
			end
			film.rays.ImageColor3 = LOOK.Dim
			local drawing = CollectionDrawing.new(stage, party.best, ctx.BeastView, drawn)
			show =
				{ party = party, since = clock(), at = at, drawing = drawing, isRevealed = false }
			return true
		end,
		step = function(current: Show)
			local passed = clock() - current.since
			if passed >= LOOK.Reveal then
				if not current.isRevealed then
					reveal(film, current, burst)
				end
				film.line.update(gainOf(current.party, (passed - LOOK.Reveal) / LOOK.Count))
			end
			film.shoot(Film.cameraAt(current.at, math.min(passed / LOOK.Seconds, 1), LOOK))
			if passed >= LOOK.Seconds or not isFree(ctx, film, current.party) then
				stop()
			end
		end,
		stop = stop,
		current = function(): Show?
			return show
		end,
	}
end

-- Has the film follow the deliveries and the time.
local function follow(ctx: ClientContext, film: Film.Handle, trove: Trove)
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock == nil or frame == nil then
		return
	end
	local acts = actsOf(ctx, film, trove)
	-- A premiere the player had a window over, as that of a full pen, which is about to close.
	local waiting: Party?, askedAt = nil, 0
	local function try()
		if waiting then
			local isOpen = isFree(ctx, film, waiting) and acts.open(waiting)
			if isOpen or clock() - askedAt > LOOK.Wait then
				waiting = nil
			end
		end
	end
	trove:Connect(ctx.Moments.Partied, function(party: Party)
		if (party.isPremiere or party.isFirst) and acts.current() == nil then
			waiting, askedAt = party, clock()
			try()
		end
	end)
	-- Before the camera of the training looks at where this one is.
	trove:Connect(ctx.ProgressControls.TrainingChanged, function()
		if ctx.ProgressControls.training() then
			acts.stop()
		end
	end)
	trove:Connect(frame, function()
		local current = acts.current()
		if current == nil and waiting == nil then
			return
		end
		debug.profilebegin(NAME)
		if current then
			acts.step(current)
		else
			try()
		end
		debug.profileend()
	end)
end

-- Builds the scene under `parent`, the root of the layer that covers the whole screen, for the time it
-- hides `hud`, the root of the HUD; returns its handle.
function DeliveryScene.build(
	parent: Instance,
	hud: Instance,
	ctx: ClientContext
): ClientContext.ScreenHandle
	local trove = Trove.new()
	local film = Film.new(parent, ctx, { name = NAME, hud = hud, raysAt = LOOK.At }, trove)
	follow(ctx, film, trove)
	return table.freeze({
		instance = film.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return DeliveryScene
