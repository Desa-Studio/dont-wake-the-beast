--!strict
-- SpeedNumbers: the Speed the player gains as they train, in numbers that go up by their head: one now and
-- then with everything gained since the last, so that there are never more than two. Each comes from a
-- reserve and goes back to it. They live in the world and not in the PlayerGui, which a new character empties.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.TreadmillEffects)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Icon = require(script.Parent.Parent.Parent.UI.Primitives.Icon)
local Layers = require(script.Parent.Parent.Parent.UI.Primitives.Layers)
local Theme = require(script.Parent.Parent.Parent.UI.Theme)

type ClientContext = ClientContext.ClientContext

-- A number: its billboard, what grows and shrinks in it, and for how long it has shown; nil while it waits.
type Number = {
	read gui: BillboardGui,
	read scale: UIScale,
	read text: Layers.Text,
	side: number,
	-- Its size on this screen, over that of a big one.
	factor: number,
	shown: number?,
}

local FOLDER_NAME = "SpeedNumbers"
local ICON = "Speed"
local SIZE = Vector2.new(134, 44)
local ICON_SIZE = 34
local TEXT_SIZE = 32
local STROKE = 3
-- How high the screen is on which a number has its whole size, in pixels, and the least it shrinks to.
local WHOLE_AT, LEAST = 800, 0.6
-- The share of its time a number takes to pop in, and the share after which it shrinks away.
local POP_SHARE = 0.15
local KEEP_SHARE = 0.75
local NUMBERS = Config.Numbers

local SpeedNumbers = {}

local ctx: ClientContext
local trove: Packages.Trove
local folder: Folder? = nil
local reserve: { Number } = {}
-- The Speed at the last number and how long ago that was; nil while the player does not train.
local last: number? = nil
local since = 0
local side = 1

local function build(parent: Folder): Number
	local gui: BillboardGui = trove:Add(Instance.new("BillboardGui"))
	gui.Name = "SpeedNumber"
	gui.LightInfluence = 0
	-- Not AlwaysOnTop: the capture of Studio leaves those out, though the game draws them (spec 008, T10).
	gui.Enabled = false
	local body = Layers.frame("Body", gui)
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.fromOffset(SIZE.X, SIZE.Y)
	local scale = Instance.new("UIScale")
	scale.Parent = body
	local icon = Icon.new(body, { name = ICON, size = ICON_SIZE })
	Layers.own(trove, icon)
	icon.instance.Position = UDim2.new(0, 0, 0.5, -ICON_SIZE / 2)
	local text = Layers.text(body, {
		name = "Text",
		text = "",
		font = Theme.Fonts.Hud,
		size = TEXT_SIZE,
		stroke = STROKE,
		tint = Theme.Colors.StrokeDark,
		extruded = true,
		align = Enum.TextXAlignment.Left,
	})
	text.box.Position = UDim2.fromOffset(ICON_SIZE, 0)
	text.box.Size = UDim2.new(1, -ICON_SIZE, 1, 0)
	gui.Parent = parent
	return { gui = gui, scale = scale, text = text, side = 1, factor = 1, shown = nil }
end

local function hide(number: Number)
	number.shown = nil
	number.gui.Enabled = false
end

-- Puts `number`, which shows since `shown` seconds ago, where it is by now.
local function place(number: Number, shown: number)
	local share = shown / NUMBERS.Seconds
	local pop = math.min(share / POP_SHARE, (1 - share) / (1 - KEEP_SHARE))
	number.scale.Scale = number.factor * math.clamp(pop, 0, 1)
	local lift = NUMBERS.Lift + NUMBERS.Rise * share
	number.gui.StudsOffset = Vector3.new(number.side * NUMBERS.Side, lift, 0)
end

-- How big a number is on a screen `height` pixels high: on a phone it would cover its runner.
function SpeedNumbers.factorFor(height: number): number
	return math.clamp(height / WHOLE_AT, LEAST, 1)
end

-- Shows `gained` by the head of `root`.
local function show(gained: number, root: BasePart, parent: Folder)
	local number: Number? = nil
	for _, one in reserve do
		number = number or if one.shown == nil then one else nil
	end
	local found = number or build(parent)
	if number == nil then
		table.insert(reserve, found)
	end
	local camera = Workspace.CurrentCamera
	local factor = SpeedNumbers.factorFor(if camera then camera.ViewportSize.Y else WHOLE_AT)
	found.factor = factor
	found.gui.Size = UDim2.fromOffset(SIZE.X * factor, SIZE.Y * factor)
	Layers.write(found.text, `+{Format.short(gained)}`)
	side = -side
	found.side = side
	found.shown = 0
	found.gui.Adornee = root
	found.gui.Enabled = true
	place(found, 0)
end

-- The Speed the player has now, if they train.
local function trained(): number?
	local progress, serverTime = ctx.ProgressControls, ctx.deps.serverTime
	return if progress.training() and serverTime then progress.speedAt(serverTime()) else nil
end

-- Makes the folder of the numbers in `worldRoot`, owned by `owner`.
function SpeedNumbers.start(context: ClientContext, owner: Packages.Trove, worldRoot: Instance)
	ctx, trove = context, owner
	local made: Folder = owner:Add(Instance.new("Folder"))
	made.Name = FOLDER_NAME
	made.Parent = worldRoot
	folder = made
end

-- Moves the numbers on by `seconds` and shows the next one when its time comes.
function SpeedNumbers.step(seconds: number)
	for _, number in reserve do
		if number.shown then
			local shown = number.shown + seconds
			number.shown = shown
			if shown >= NUMBERS.Seconds then
				hide(number)
			else
				place(number, shown)
			end
		end
	end
	local speed, before, parent = trained(), last, folder
	if speed == nil or before == nil or parent == nil then
		last, since = speed, 0
		return
	end
	since += seconds
	-- Whole steps: what a number does not say goes in the next one.
	local gained = math.floor(speed) - math.floor(before)
	if since >= NUMBERS.Every and gained > 0 then
		local rootOf, userId = ctx.deps.rootOf, ctx.deps.userId
		local root = if rootOf and userId then rootOf(userId) else nil
		since, last = 0, speed
		if root then
			show(gained, root, parent)
		end
	end
end

return SpeedNumbers
