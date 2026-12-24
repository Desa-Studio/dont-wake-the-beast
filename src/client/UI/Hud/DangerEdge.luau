--!strict
-- DangerEdge: the soft red edge of the whole screen while a beast is about to wake up, and only then
-- (Hud/Danger). Four bands that fade towards the middle, which breathe; they take no input.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local Danger = require(script.Parent.Danger)

local NAME = "DangerEdge"
local PLACE = Theme.Hud.Danger

-- A side of the screen: its corner, whether it lies along the top or the bottom, and the turn of its
-- gradient, which is whole at the edge.
type Side = { read corner: Vector2, read isFlat: boolean, read turn: number }

local SIDES: { Side } = {
	{ corner = Vector2.new(0, 0), isFlat = true, turn = 90 },
	{ corner = Vector2.new(0, 1), isFlat = true, turn = -90 },
	{ corner = Vector2.new(0, 0), isFlat = false, turn = 0 },
	{ corner = Vector2.new(1, 0), isFlat = false, turn = 180 },
}
table.freeze(SIDES)
local FADE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.4, 0.66),
	NumberSequenceKeypoint.new(1, 1),
})

local DangerEdge = {}

local function buildBand(root: Frame, side: Side): Frame
	local band = Layers.frame("Band", root)
	band.AnchorPoint = side.corner
	band.Position = UDim2.fromScale(side.corner.X, side.corner.Y)
	band.Size = if side.isFlat
		then UDim2.fromScale(1, PLACE.Depth.Y)
		else UDim2.fromScale(PLACE.Depth.X, 1)
	local gradient = Layers.paint(band, ColorSequence.new(PLACE.Color), side.turn)
	gradient.Transparency = FADE
	band.BackgroundTransparency = 1
	return band
end

-- The functions that bring the bands in, where they breathe, and take them out.
local function moverOf(root: Frame, bands: { Frame }, trove: Packages.Trove): (() -> (), () -> ())
	local playing: { Tween } = {}
	local function play(info: TweenInfo, fade: number)
		for _, tween in playing do
			tween:Cancel()
			tween:Destroy()
		end
		table.clear(playing)
		for _, band in bands do
			local tween = TweenService:Create(band, info, { BackgroundTransparency = fade })
			table.insert(playing, tween)
			tween:Play()
		end
	end
	trove:Add(function()
		for _, tween in playing do
			tween:Destroy()
		end
	end)
	local isIn = false
	return function()
		isIn = true
		root.Visible = true
		for _, band in bands do
			band.BackgroundTransparency = PLACE.Faintest
		end
		play(PLACE.Breathe, PLACE.Strongest)
	end, function()
		isIn = false
		play(PLACE.Leave, 1)
		playing[1].Completed:Connect(function(playback: Enum.PlaybackState)
			if playback == Enum.PlaybackState.Completed and not isIn then
				root.Visible = false
			end
		end)
	end
end

-- Builds the screen under `parent`, the root of the layer that covers the whole screen, and returns its
-- handle.
function DangerEdge.build(
	parent: Instance,
	ctx: ClientContext.ClientContext
): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.Visible = false
	local bands: { Frame } = {}
	for _, side in SIDES do
		table.insert(bands, buildBand(root, side))
	end
	local enter, leave = moverOf(root, bands, trove)
	local isShown = false
	Danger.follow(ctx, trove, function(order: string?)
		local shows = order ~= nil
		if shows ~= isShown then
			isShown = shows
			if shows then
				enter()
			else
				leave()
			end
		end
	end)
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return DangerEdge
