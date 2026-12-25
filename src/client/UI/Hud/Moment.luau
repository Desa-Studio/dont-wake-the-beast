--!strict
-- Moment: what the player is doing, which says what of the HUD serves them now (spec 005): at home, on a
-- trip or training. Carrying a beast or pulling the cart is a trip until it is over, also at home. A phone
-- has no room for what serves somewhere else: out in a biome its corner is free (spec 011, AA).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)

type ClientContext = ClientContext.ClientContext

export type Kind = "home" | "trip" | "training"

local PROFILE_LABEL = "HudMoment"

local Moment = {}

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
	return here ~= nil and HudLayout.isCompact(layer) and WorldLayout.biomeAt(here.z) ~= nil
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
