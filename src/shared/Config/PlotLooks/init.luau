--!strict
-- PlotLooks: how the pen of a player looks after each of their rebirths (spec 007, P1): the pieces of the map
-- each client draws on their plot. The first look is `Pen`, as it always was, and `PenTint` goes over all of
-- them. It is only seen: what a plot has solid (World/Solids, that of `Pen`) and its sizes never change.
local PlotLook = require(script.Parent.Parent.Types.PlotLook)
local Bone = require(script.Bone)
local Carved = require(script.Carved)
local Crystal = require(script.Crystal)
local Gold = require(script.Gold)
local Kit = require(script.Kit)
local Timber = require(script.Timber)

export type PlotLooksConfig = {
	read Looks: { PlotLook.Look },
	-- How long a pen takes to be built again, in seconds, and how long each piece of it takes to stand.
	read GrowSeconds: number,
	read RiseSeconds: number,
	-- How long the player's own pen waits, after a rebirth, for the scene of that rebirth to have it
	-- built again (PlotView.grow) before it does so by itself.
	read HoldSeconds: number,
	-- Where the piece that stands for the next look floats, over the fence to the right of the mouth, and
	-- how high over it its label is.
	read TokenAt: Vector3,
	read TokenLabelUp: number,
	-- What an unlit piece is coloured with.
	read Unlit: Color3,
}

local First: PlotLook.Look = table.freeze({
	From = 0,
	Pen = Kit.whole("Pen"),
	Token = Kit.set({}, {}),
})

local PlotLooks: PlotLooksConfig = table.freeze({
	Looks = table.freeze({ First, Timber, Bone, Carved, Crystal, Gold }),
	GrowSeconds = 2,
	RiseSeconds = 0.45,
	HoldSeconds = 5,
	TokenAt = Vector3.new(19.5, 8.6, 11.5),
	TokenLabelUp = 5.4,
	Unlit = Color3.fromRGB(150, 146, 166),
})

return PlotLooks
