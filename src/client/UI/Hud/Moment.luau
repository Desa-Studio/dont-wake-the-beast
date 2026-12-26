--!strict
-- Moment: what the player is doing, which says what of the HUD serves them now (spec 005): at home, on a
-- trip or training. Carrying a beast or pulling the cart is a trip until it is over, also at home. A phone
-- has no room for what serves somewhere else: out in a biome its corner is free (spec 011, AA).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local OffTreadmill = require(script.Parent.OffTreadmill)

type ClientContext = ClientContext.ClientContext

export type Kind = "home" | "trip" | "training"

local PROFILE_LABEL = "HudMoment"
-- How many studs past the line between the plaza and the first biome the player is out, and back: who stands
-- on it does not have the HUD come and go.
local EDGE = 4

local Moment = {}

-- Whether the player was past the plaza the last time somebody asked.
local wasPast = false

-- What the player is doing now.
function Moment.of(ctx: ClientContext): Kind
	if ctx.ProgressControls.training() then
		return "training"
	end
	local cart = ctx.CartControls.view()
	local isLoaded = #ctx.TripControls.cargo() > 0 or (cart ~= nil and cart.mode == "out")
	return if not isLoaded and OwnPlot.isHome(ctx) then "home" else "trip"
end

-- Whether `layer` is a phone's and the player is out in a biome: neither the plaza nor a plot, where what they
-- have is spent.
function Moment.isOut(ctx: ClientContext, layer: Instance): boolean
	local here = OwnPlot.standing(ctx)
	-- The biomes go one after another from the end of the plaza on.
	local past = if here then -here.z - WorldConfig.PlazaDepth else -math.huge
	wasPast = past > (if wasPast then -EDGE else EDGE)
	return wasPast and HudLayout.isCompact(layer)
end

-- Whether the goal goes in a tile beside the menu on `layer`, which has the shop then: a phone's, out in a biome or while the
-- player trains on with something to do elsewhere, once it called them (Hud/OffTreadmill).
function Moment.folds(ctx: ClientContext, layer: Instance): boolean
	-- Asked first: it has to have seen what there was to know what is new.
	local isCalled = OffTreadmill.calls(ctx)
	return Moment.isOut(ctx, layer)
		or (HudLayout.isCompact(layer) and OffTreadmill.isDue(ctx) and not isCalled)
end

-- Calls `look` when what the player does changes, and a few times per second: where they stand changes
-- without an event.
function Moment.follow(ctx: ClientContext, trove: Packages.Trove, look: () -> ())
	trove:Connect(ctx.ProgressControls.TrainingChanged, look)
	trove:Connect(ctx.TripControls.CargoChanged, look)
	trove:Connect(ctx.CartControls.Changed, look)
	trove:Connect(ctx.ClientState.changed("plot"), look)
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock and frame then
		local lastLook = clock()
		trove:Connect(frame, function()
			debug.profilebegin(PROFILE_LABEL)
			if clock() - lastLook >= Theme.Progress.CheckSeconds then
				lastLook = clock()
				look()
			end
			debug.profileend()
		end)
	end
end

return Moment
