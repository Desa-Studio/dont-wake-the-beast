--!strict
-- BeastArrow: a pin with a paw at the edge of the screen that points at the nearest sleeping beast the player
-- can carry, once they have seen none for a while in a biome (spec 009, F). It follows the camera, stays clear
-- of the rest of the HUD and leaves as soon as they see one (Hud/BeastFinder). It takes no press.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local OneMove = require(script.Parent.Parent.Motion.OneMove)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local BeastFinder = require(script.Parent.BeastFinder)
local EdgePlace = require(script.Parent.EdgePlace)
local Film = require(script.Parent.Film)
local HudLayout = require(script.Parent.HudLayout)
local HudPieces = require(script.Parent.HudPieces)

type ClientContext = ClientContext.ClientContext
type NearBeast = ClientContext.NearBeast

local NAME = "BeastArrow"
local LOOK = Theme.Guide.Finder
local TIMING = Theme.Motion
local CENTER = Vector2.new(0.5, 0.5)
-- How many px the tip sticks out of the disc: half the diagonal of its square, from its middle.
local TIP_REACH = LOOK.Size * (LOOK.TipOut + LOOK.Tip * math.sqrt(0.5) - 0.5)
-- The beast it points at, for the tests and for who looks in Studio.
local POINTS = "Points"

-- What moves of the pin: all of it, what turns with the way it points, and the scale it pops with.
type View = { read root: Frame, read pin: Frame, read tip: Frame, read pop: UIScale }

-- The HUD in real px, where in it the middle of the pin may be, and how many of them one of its own takes.
type Room = { read screen: Rect, read area: Rect, read scale: number }

-- What it does now: the HUD as it was in the last look, which is dear to measure in every frame; the beast it
-- points at, for how long none has been seen, where it is, in real px, and which way it points; what of the
-- HUD it stays clear of and how far its sway has gone.
type State = {
	room: Room,
	target: NearBeast?,
	unseen: number,
	at: Vector2?,
	pointing: Vector2,
	pieces: { Rect },
	sway: number,
}

local BeastArrow = {}

local function centered(piece: GuiObject, side: number)
	piece.AnchorPoint = CENTER
	piece.Position = UDim2.fromScale(0.5, 0.5)
	piece.Size = UDim2.fromScale(side, side)
end

-- The pin: a disc with a paw over a corner that sticks out of it, both with a dark edge.
local function build(trove: Packages.Trove): View
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.ZIndex = 0
	HudPieces.float(root)
	local pin = Layers.frame("Pin", root)
	pin.AnchorPoint = CENTER
	pin.Size = UDim2.fromOffset(LOOK.Size, LOOK.Size)
	pin.Visible = false
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = pin
	local tip = Layers.frame("Tip", pin)
	local corner = Layers.frame("Corner", tip)
	centered(corner, LOOK.Tip)
	corner.Position = UDim2.fromScale(0.5, 0.5 - LOOK.TipOut)
	corner.Rotation = 45
	Layers.corner(corner, LOOK.TipCorner)
	Layers.paint(corner, ColorSequence.new(LOOK.Color.Keypoints[1].Value), 0)
	Layers.stroke(corner, LOOK.Outline, LOOK.Stroke)
	local disc = Layers.frame("Disc", pin)
	disc.ZIndex = Layers.Z.Gloss
	Layers.corner(disc, LOOK.Size / 2)
	Layers.paint(disc, LOOK.Color)
	Layers.stroke(disc, LOOK.Outline, LOOK.Stroke)
	local ring = Layers.frame("Ring", disc)
	centered(ring, LOOK.Ring)
	Layers.corner(ring, LOOK.Size / 2)
	Layers.stroke(ring, Theme.Colors.White, 2, LOOK.RingFade)
	local paw = Icon.new(disc, { name = "Paw", size = LOOK.Size * LOOK.Icon })
	Layers.own(trove, paw)
	paw.instance.AnchorPoint = CENTER
	paw.instance.Position = UDim2.fromScale(0.5, 0.5)
	return { root = root, pin = pin, tip = tip, pop = pop }
end

-- The HUD as it is now, in real px, and how many of them one of its own takes.
local function roomOf(hud: GuiObject): Room
	local width, size = HudLayout.sizeOf(hud).X, hud.AbsoluteSize
	local scale = if width > 0 then size.X / width else 1
	local from, margin = hud.AbsolutePosition, Vector2.one * LOOK.Margin * scale
	return {
		screen = Rect.new(from, from + size),
		area = Rect.new(from + margin, from + size - margin),
		scale = scale,
	}
end

-- Moves the pin on by `seconds` to where it has to be for its beast.
local function draw(view: View, state: State, ctx: ClientContext, beast: NearBeast, seconds: number)
	local toCamera, toScreen = ctx.deps.toCamera, ctx.deps.toScreen
	local toward = if toCamera then toCamera(beast.position) else nil
	if toward == nil then
		return
	end
	local area, scale = state.room.area, state.room.scale
	local over = beast.position + Vector3.new(0, beast.top + BeastLook.MarkClear, 0)
	local onScreen = if toScreen then toScreen(over) else nil
	-- The pin is bigger than a beast looks from there: it goes over it, not on it.
	local lifted = if onScreen then onScreen - Vector2.yAxis * LOOK.Lift * scale else nil
	local place = EdgePlace.of(area, toward, lifted)
	-- The disc with its sway, and the tip only where it is.
	local tip = place.pointing * TIP_REACH * scale
	local box = Vector2.one * (LOOK.Size + 2 * LOOK.Bob) * scale
	local goal = EdgePlace.clear(area, place.at, box, state.pieces, tip)
	local share = if state.at then 1 - math.exp(-LOOK.Speed * seconds) else 1
	local at = (state.at or goal):Lerp(goal, share)
	local pointing = state.pointing:Lerp(place.pointing, share)
	-- Half way between two opposite ones there is no way at all.
	pointing = if pointing.Magnitude > 0.05 then pointing.Unit else place.pointing
	state.at, state.pointing = at, pointing
	state.sway = (state.sway + LOOK.BobSpeed * seconds) % (2 * math.pi)
	local sway = if Film.isStill() then 0 else LOOK.Bob * math.sin(state.sway)
	local drawn = (at - state.room.screen.Min) / scale + pointing * sway
	view.pin.Position = UDim2.fromOffset(drawn.X, drawn.Y)
	view.tip.Rotation = math.deg(math.atan2(pointing.X, -pointing.Y))
end

-- What brings the pin in and takes it out.
local function moverOf(view: View, trove: Packages.Trove): (isIn: boolean) -> ()
	local move = OneMove.new(view.pop, trove)
	trove:Connect(view.pop:GetPropertyChangedSignal("Scale"), function()
		view.pin.Visible = view.pop.Scale > 0.01
	end)
	view.pop.Scale = 0
	return function(isIn: boolean)
		view.pin.Visible = isIn or view.pin.Visible
		move(if isIn then TIMING.Pop else TIMING.WindowClose, { Scale = if isIn then 1 else 0 })
	end
end

-- Looks again at which beast it points at, `seconds` after the last time.
local function look(state: State, hud: GuiObject, ctx: ClientContext, seconds: number): NearBeast?
	local here = if HudPieces.isAway(hud) then nil else BeastFinder.placeOf(ctx)
	if here == nil then
		state.unseen = 0
		return nil
	end
	local screen = state.room.screen
	local toScreen = ctx.deps.toScreen
	local function isOnScreen(point: Vector3): boolean
		local at = if toScreen then toScreen(point) else nil
		return at ~= nil
			and at.X >= screen.Min.X
			and at.X <= screen.Max.X
			and at.Y >= screen.Min.Y
			and at.Y <= screen.Max.Y
	end
	local kept = if state.target then state.target.id else nil
	local isSeen, nearest = BeastFinder.look(ctx, here, isOnScreen, kept)
	state.unseen = if isSeen then 0 else state.unseen + seconds
	return if state.unseen >= LOOK.Wait then nearest else nil
end

-- What the pin stays clear of: what the HUD draws and where the thumbs are.
local function takenOf(hud: GuiObject, ctx: ClientContext): { Rect }
	local pieces, thumbs = HudPieces.places(hud), HudPieces.thumbs(ctx.deps.guiRoot, hud)
	return table.move(thumbs, 1, #thumbs, #pieces + 1, pieces)
end

-- Has `view` look for a beast a few times per second and follow it in every frame, until `trove` is cleaned.
local function follow(
	view: View,
	hud: GuiObject,
	ctx: ClientContext,
	frame: Context.FrameSignal,
	trove: Packages.Trove
)
	local move = moverOf(view, trove)
	local state: State = {
		room = roomOf(hud),
		unseen = 0,
		pointing = Vector2.yAxis,
		pieces = {},
		sway = 0,
	}
	local sinceLook, isDue = 0, false
	local function refresh()
		local before = state.target
		state.room = roomOf(hud)
		local target = look(state, hud, ctx, sinceLook)
		state.target = target
		if (target == nil) ~= (before == nil) then
			move(target ~= nil)
			state.at = if target then nil else state.at
		end
		-- What the HUD draws is dear to go through, and changes little: every other look.
		isDue = not isDue or state.at == nil
		if target and isDue then
			state.pieces = takenOf(hud, ctx)
		end
		view.root:SetAttribute(POINTS, if target then target.id else nil)
	end
	-- On a phone that turns, everything has another place: it does not cross the screen to its own.
	trove:Connect(hud:GetPropertyChangedSignal("AbsoluteSize"), function()
		state.at, sinceLook = nil, BeastLook.ViewCheckSeconds
	end)
	trove:Connect(frame, function(seconds: number)
		debug.profilebegin(NAME)
		sinceLook += seconds
		if sinceLook >= BeastLook.ViewCheckSeconds then
			refresh()
			sinceLook = 0
		end
		if state.target then
			draw(view, state, ctx, state.target, seconds)
		end
		debug.profileend()
	end)
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function BeastArrow.build(
	parent: Instance,
	ctx: ClientContext.ClientContext
): ClientContext.ScreenHandle
	local trove = Trove.new()
	local view = build(trove)
	local frame = ctx.deps.frame
	if frame and parent:IsA("GuiObject") then
		follow(view, parent, ctx, frame, trove)
	end
	view.root.Parent = parent
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return BeastArrow
