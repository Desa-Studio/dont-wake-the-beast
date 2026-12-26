--!strict
-- DeliveryTag: what a delivery adds to the pen each second (J3-T2 of spec 007): "+3/s" over the own pen, which
-- rises and fades in about a second, for every delivery. From Rare up, or with a mutation, the name of the
-- beast goes over it, in its color, and the number counts up. A cart says what all of it adds. Under it, what a new
-- species paid as it came (spec 013). It is silent while a film plays, which tells the same.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local MomentsTypes = require(ReplicatedStorage.Shared.Types.Moments)
local DeliveryScene = require(script.Parent.Parent.Hud.DeliveryScene)
local Film = require(script.Parent.Parent.Hud.Film)
local HudLayout = require(script.Parent.Parent.Hud.HudLayout)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local FloatingGain = require(script.Parent.FloatingGain)
local Overhead = require(script.Parent.Overhead)

type ClientContext = ClientContext.ClientContext
type Party = MomentsTypes.Party

local NAME = "DeliveryTag"
local LOOK = Theme.Guide.Gain
local RICH_ORDER = Theme.Rarities[EffectLooks.RichRarity].Order

local DeliveryTag = {}

-- The colors of the name of `entry`, or nil for one that is not worth its name.
local function colorsOf(entry: Economy.PenEntry): ColorSequence?
	local mutation = entry.mutation
	local look = if mutation then BeastLook.Mutations[mutation] else nil
	if look then
		return ColorSequence.new(Theme.Colors.White, look.Accent:Lerp(Theme.Colors.White, 0.3))
	end
	local rarity = Theme.Rarities[BeastRegistry.get(entry.species).rarity]
	return if rarity.Order >= RICH_ORDER then rarity.Label else nil
end

-- Shows `party` on `label`, `passed` seconds after it came, over `base`; false once its time is over.
local function show(label: FloatingGain.Label, party: Party, passed: number, base: Vector3): boolean
	local colors = colorsOf(party.best)
	local seconds = if colors or party.found > 0 then LOOK.Rich else LOOK.Seconds
	if passed >= seconds then
		label.gui.Enabled = false
		return false
	end
	local counted = if colors then math.min(1, passed / LOOK.Count) else 1
	Layers.write(
		label.number,
		string.format(Copy.Home.Party.Gain, Format.perSecond(party.total * counted))
	)
	Layers.write(label.name, if colors then DeliveryScene.nameOf(party.best) else "")
	local isPaid = party.found > 0
	Layers.write(
		assert(label.found, "expected a line for it"),
		if isPaid then string.format(Copy.Home.Party.Found, Format.short(party.found)) else ""
	)
	label.nameFill.Color = colors or LOOK.Fill
	local share = passed / seconds
	label.anchor.Position = base + Vector3.yAxis * LOOK.Rise * (1 - (1 - share) ^ 2)
	local fade = math.clamp((share - (1 - LOOK.Fade)) / LOOK.Fade, 0, 1)
	FloatingGain.fade(label, fade)
	label.gui.Enabled = true
	return true
end

-- Has `label` tell the deliveries, a frame after another.
local function follow(label: FloatingGain.Label, ctx: ClientContext, trove: typeof(Trove.new()))
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock == nil or frame == nil then
		return
	end
	local party: Party?, since, base = nil, 0, Vector3.zero
	trove:Connect(ctx.Moments.Partied, function(news: Party)
		local layout = OwnPlot.layout(ctx)
		if layout and not Film.isPlaying() then
			party, since = news, clock()
			local lift = if news.found > 0 then LOOK.FoundLift else LOOK.Lift
			base = Vector3.new(layout.pen.x, lift, layout.pen.z)
			show(label, news, 0, base)
		end
	end)
	trove:Connect(frame, function()
		if party == nil then
			return
		end
		debug.profilebegin(NAME)
		if Film.isPlaying() then
			label.gui.Enabled = false
			party = nil
		elseif not show(label, party, clock() - since, base) then
			party = nil
		end
		debug.profileend()
	end)
end

-- Builds the screen: an empty frame in the HUD, `parent`, the label under `deps.guiRoot` and what it hangs
-- from under `deps.worldRoot`. Without both, as in the test of a controller, it shows nothing.
function DeliveryTag.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local guiRoot, worldRoot = ctx.deps.guiRoot, ctx.deps.worldRoot
	if guiRoot and worldRoot then
		local holder: ScreenGui = trove:Add(Overhead.new(NAME))
		local label = FloatingGain.new(holder, worldRoot, NAME, true)
		trove:Add(label.anchor)
		HudLayout.follow(parent, trove, function(compact: boolean)
			local size = LOOK.Size * (if compact then LOOK.Compact else 1)
			label.gui.Size = UDim2.fromOffset(size.X, size.Y)
		end)
		follow(label, ctx, trove)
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

return DeliveryTag
