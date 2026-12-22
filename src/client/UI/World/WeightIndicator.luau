--!strict
-- WeightIndicator: a mark over each sleeping beast near the camera that says whether the local
-- player would bring it home asleep (Easy), restless (Risky) or not at all (Too heavy), after
-- MovementRules with the player's Speed (the state key `speed`), the species' weight and drain,
-- and the straight way to the delivery zone of the player's own plot. With the cart out a beast
-- counts half its weight, as it would ride in it (decision D77). The marks are BillboardGuis
-- in a folder of their own under the PlayerGui, made as more beasts come near and reused after
-- that.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext
type Indicator = MovementRules.Indicator

local NAME = "WeightIndicator"
local FOLDER_NAME = "WeightMarks"
local MARK = Theme.Sizes.WeightMark
local COLORS = Theme.Colors
-- The Speed of a new player, while the server has sent none or sent one that is not a number.
local NEW_PLAYER_SPEED = 0

-- What a mark shows for each indicator: its icon in Assets, its text and its colors.
type Look = { read icon: string, read text: string, read colors: ColorSequence }

local LOOKS: { [Indicator]: Look } = {
	reach = table.freeze({ icon = "Reach", text = "Easy", colors = COLORS.Marks.reach }),
	tight = table.freeze({ icon = "Tight", text = "Risky", colors = COLORS.Marks.tight }),
	heavy = table.freeze({ icon = "Heavy", text = "Too heavy", colors = COLORS.Marks.heavy }),
}
table.freeze(LOOKS)

-- One mark: the billboard, what changes in it, what it says now and the pulse it has while that is
-- heavy.
type Mark = {
	gui: BillboardGui,
	fill: UIGradient,
	scale: UIScale,
	text: Layers.Text,
	icons: { [string]: GuiObject },
	indicator: Indicator?,
	stopPulse: (() -> ())?,
}

local WeightIndicator = {}

-- The pill of a mark: a gradient under studs, an outline, an inner line and its text.
local function buildPanel(body: Frame): (UIGradient, Layers.Text)
	local panel = Layers.frame("Panel", body)
	Layers.corner(panel, MARK.Corner)
	local fill = Layers.paint(panel, COLORS.Marks.reach)
	Layers.stroke(panel, COLORS.StrokeDark, MARK.Stroke)
	Layers.studs(panel, true)
	Layers.line(panel, Theme.Sizes.Bevel.Inset, COLORS.White, Theme.Sizes.Bevel.Fade)
	local text = Layers.text(panel, {
		name = "Text",
		text = "",
		font = Theme.Fonts.Hud,
		size = MARK.Text,
		stroke = MARK.TextStroke,
		tint = COLORS.StrokeDark,
		extruded = true,
	})
	local left = MARK.Icon + MARK.Padding
	text.box.Position = UDim2.fromOffset(left, 0)
	text.box.Size = UDim2.new(1, -(left + MARK.Padding), 1, 0)
	return fill, text
end

-- The three icons of a mark, stacked at its left as a tilted sticker; one shows at a time.
local function buildIcons(body: Frame, trove: Packages.Trove): { [string]: GuiObject }
	local holder = Layers.frame("Icons", body)
	holder.Size = UDim2.fromOffset(MARK.Icon, MARK.Icon)
	holder.AnchorPoint = Vector2.new(0, 0.5)
	holder.Position = UDim2.new(0, MARK.Padding / 2, 0.5, 0)
	holder.Rotation = MARK.Tilt
	holder.ZIndex = Layers.Z.Sticker
	local icons: { [string]: GuiObject } = {}
	for _, look in LOOKS do
		local icon = Icon.new(holder, { name = look.icon, size = MARK.Icon })
		Layers.own(trove, icon)
		icon.instance.Name = look.icon
		icon.instance.Visible = false
		icons[look.icon] = icon.instance
	end
	return icons
end

-- A new mark in `folder`, hidden until it is put over a beast.
local function buildMark(folder: Folder, trove: Packages.Trove): Mark
	local gui = Instance.new("BillboardGui")
	gui.Name = "WeightMark"
	gui.Size = UDim2.fromOffset(MARK.Size.X, MARK.Size.Y)
	gui.LightInfluence = 0
	gui.MaxDistance = BeastLook.MarkDistance
	gui.Enabled = false
	local body = Layers.frame("Body", gui)
	local scale = Instance.new("UIScale")
	scale.Parent = body
	local fill, text = buildPanel(body)
	local icons = buildIcons(body, trove)
	gui.Parent = folder
	trove:Add(gui)
	return { gui = gui, fill = fill, scale = scale, text = text, icons = icons }
end

-- Puts `mark` over `beast`, clear of the top of its drawing, with the look of `indicator`, painted
-- again only when that changed.
local function show(mark: Mark, beast: ClientContext.NearBeast, indicator: Indicator)
	if mark.gui.Adornee ~= beast.body then
		mark.gui.Adornee = beast.body
	end
	local lift = math.max(MARK.Lift, beast.top + BeastLook.MarkClear)
	mark.gui.StudsOffset = Vector3.new(0, lift, 0)
	if mark.indicator ~= indicator then
		mark.indicator = indicator
		local look = LOOKS[indicator]
		mark.fill.Color = look.colors
		Layers.write(mark.text, look.text)
		for name, icon in mark.icons do
			icon.Visible = name == look.icon
		end
	end
	Pulse.toggle(mark, mark.scale, indicator == "heavy")
	mark.gui.Enabled = true
end

local function hide(mark: Mark)
	-- Disabled is enough: the next beast it shows over takes its Adornee.
	mark.gui.Enabled = false
	Pulse.toggle(mark, mark.scale, false)
end

-- What the marks are worked out for: the player's own delivery zone, their Speed and whether their
-- cart is out, in which a beast counts half its weight.
type Trip = { home: Vector2, speed: number, inCart: boolean }

-- The Speed the server sent for the local player: that of a new player while it is missing or is
-- not a finite number of 0 or more (NaN compares false).
local function speedOf(speed: unknown): number
	return if type(speed) == "number"
			and speed >= 0
			and speed < math.huge
		then speed
		else NEW_PLAYER_SPEED
end

-- The trip the local player would make now, or nil while they have no plot to go to.
local function tripOf(ctx: ClientContext): Trip?
	local plot = OwnPlot.layout(ctx)
	if plot == nil then
		return nil
	end
	local home, cart = plot.delivery.center, ctx.CartControls.view()
	return {
		home = Vector2.new(home.x, home.z),
		speed = speedOf(ctx.ClientState.get("speed")),
		inCart = cart ~= nil and cart.mode == "out",
	}
end

-- The indicator of a beast of `speciesId` at `position` for `trip`.
local function indicatorOf(speciesId: string, position: Vector3, trip: Trip): Indicator?
	if not BeastRegistry.has(speciesId) then
		return nil
	end
	local species = BeastRegistry.get(speciesId)
	local distance = (Vector2.new(position.X, position.Z) - trip.home).Magnitude
	local weight = if trip.inCart then CartRules.loadWeight(species.weight) else species.weight
	return MovementRules.indicator(trip.speed, weight, species.sleepDrain, distance)
end

-- Builds the screen: an empty frame in the HUD, `parent`, and the folder of the marks under
-- `deps.guiRoot`. Without a guiRoot, as in the test of a controller, it shows no mark.
function WeightIndicator.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local folder: Folder = trove:Add(Instance.new("Folder"))
	folder.Name = FOLDER_NAME
	local marks: { Mark } = {}
	trove:Add(function()
		-- What pulses leaves the loop of Motion with its mark.
		for _, mark in marks do
			Pulse.toggle(mark, mark.scale, false)
		end
	end)
	local sinceCheck = 0
	local function refresh()
		local trip = tripOf(ctx)
		local used = 0
		for _, beast in if trip then ctx.BeastView.sleepingNear(BeastLook.MarkDistance) else {} do
			local indicator = if trip then indicatorOf(beast.species, beast.position, trip) else nil
			if indicator then
				used += 1
				marks[used] = marks[used] or buildMark(folder, trove)
				show(marks[used], beast, indicator)
			end
		end
		for index = used + 1, #marks do
			hide(marks[index])
		end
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
