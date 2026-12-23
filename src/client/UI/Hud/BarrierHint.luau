--!strict
-- BarrierHint: the price of the biome behind the closed barrier the player walks up to (decision
-- D78), under whatever hangs from the top center of the HUD; on a phone, where that is the character
-- and Calm, a tile with a lock and the price in the place of the cart button, which only shows at
-- home. It is a button that opens the biomes panel, where the biome is bought; it pops in when the
-- barrier is near and pulses while it shows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BiomePrices = require(ReplicatedStorage.Shared.Config.BiomePrices)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Button = require(script.Parent.Parent.Primitives.Button)
local KeyHint = require(script.Parent.Parent.Primitives.KeyHint)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local ChatRoom = require(script.Parent.ChatRoom)
local HudLayout = require(script.Parent.HudLayout)
local ShopButton = require(script.Parent.ShopButton)

type ClientContext = ClientContext.ClientContext

local NAME = "BarrierHint"
local ICON = "Lock"
local THEME = "yellow"
local PLACE = Theme.Cart
local TIMING = Theme.Motion

-- A barrier: the biome behind it and the z of the face a player walks up to.
type Gate = { read biome: string, read face: number }

-- What the screen changes after it is built, and the biome it shows.
type View = {
	root: Frame,
	button: Button.Handle,
	pulse: UIScale,
	pop: UIScale,
	popIn: Tween,
	biome: string?,
	-- Whether it is a tile now, or nil before it has a place.
	tile: boolean?,
	stopPulse: (() -> ())?,
}

local BarrierHint = {}

-- The barrier of every biome but the first, which has none.
local function gates(): { Gate }
	local found = {}
	for index, biome in WorldLayout.biomes() do
		if index > 1 then
			local gate = WorldLayout.gate(biome)
			table.insert(found, { biome = biome, face = gate.center.z + gate.size.z / 2 })
		end
	end
	return found
end

-- The closed biome whose barrier the character is within HintDistance of, or nil.
local function closedNear(ctx: ClientContext, all: { Gate }): string?
	local here = OwnPlot.standing(ctx)
	if here == nil then
		return nil
	end
	for _, gate in all do
		if
			math.abs(here.z - gate.face) <= PLACE.HintDistance
			and not ctx.BiomeControls.isOpen(gate.biome)
		then
			return gate.biome
		end
	end
	return nil
end

local function build(ctx: ClientContext, trove: Packages.Trove): View
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.Visible = false
	local pulse = Instance.new("UIScale")
	pulse.Name = "Pulse"
	pulse.Parent = root
	local holder = Layers.frame("Holder", root)
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = holder
	local button = Button.new(holder, {
		text = "",
		theme = THEME,
		style = "Stud",
		icon = ICON,
		onActivated = function()
			ctx.PanelControls.open("Biomes")
		end,
	})
	Layers.own(trove, button)
	button.instance.Name = "HintButton"
	-- The keyboard has the number of the panel it opens; the gamepad gets here through the menu.
	Layers.own(trove, KeyHint.new(button.instance, ctx, "Biomes", "Menu"))
	return {
		root = root,
		button = button,
		pulse = pulse,
		pop = pop,
		popIn = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 })),
		biome = nil,
		tile = nil,
		stopPulse = nil,
	}
end

-- Puts the hint `top` px from the top of `layer` or, on a phone, in the place of the cart button.
local function arrange(view: View, layer: Instance, compact: boolean, top: number)
	if compact ~= view.tile then
		view.tile = compact
		view.button.setTile(compact)
		view.button.instance.Size = UDim2.fromScale(1, 1)
	end
	if compact then
		ShopButton.under(view.root, layer, Theme.Compact.CartRow, PLACE.Hint)
		return
	end
	view.root.Size = UDim2.fromOffset(PLACE.Hint.X, PLACE.Hint.Y)
	view.root.AnchorPoint = Vector2.new(0.5, 0)
	view.root.Position = UDim2.new(0.5, 0, 0, top)
end

-- Shows the price of `biome`, or hides the hint.
local function show(view: View, biome: string?)
	if biome then
		local price = Format.thousands(BiomePrices[biome])
		view.button.setText(if view.tile then price else `Unlock {biome} for {price} coins`)
	end
	if biome == view.biome then
		return
	end
	view.biome = biome
	view.root.Visible = biome ~= nil
	Pulse.toggle(view, view.pulse, biome ~= nil)
	if biome then
		view.pop.Scale = TIMING.Toast.InScale
		view.popIn:Play()
	end
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function BarrierHint.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local view = build(ctx, trove)
	local all = gates()
	local edge = ChatRoom.holder(parent, trove)
	trove:Add(function()
		show(view, nil)
	end)
	local function look()
		local compact = HudLayout.isCompact(parent)
		arrange(view, parent, compact, HudLayout.underCart(ctx, compact))
		view.root.Parent = if compact then edge else parent
		show(view, closedNear(ctx, all))
	end
	trove:Connect(ctx.BiomeControls.Changed, look)
	trove:Connect(ctx.TripControls.CargoChanged, look)
	trove:Connect(ctx.CartControls.Changed, look)
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock and frame then
		local lastLook = clock()
		trove:Connect(frame, function()
			if clock() - lastLook >= Theme.Progress.CheckSeconds then
				lastLook = clock()
				look()
			end
		end)
	end
	HudLayout.follow(parent, trove, look)
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return BarrierHint
