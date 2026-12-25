--!strict
-- MoonBall: a round moon with its craters and its eyes shut, drawn with plain frames: that of the cover and that of
-- the clock of the night (UI/Hud/Moon), which turns it red or golden.
local CoverLook = require(script.Parent.CoverLook)
local Shapes = require(script.Parent.Shapes)

local LOOK = CoverLook.Moon
-- Its craters: where the middle of each is and how wide, in shares of the moon.
local CRATERS = { { 0.24, 0.27, 0.16 }, { 0.78, 0.68, 0.2 }, { 0.68, 0.2, 0.1 } }
-- Its shut eyes and its mouth: x, y, width, height and turn.
local FACE = {
	{ 0.31, 0.52, 0.2, 0.07, 14 },
	{ 0.69, 0.52, 0.2, 0.07, -14 },
	{ 0.5, 0.7, 0.12, 0.1, 0 },
}
table.freeze(CRATERS)
table.freeze(FACE)

local MoonBall = {}

-- Draws the ball as large as `parent`; returns it and what colours it.
function MoonBall.new(parent: Frame): (Frame, UIGradient)
	local middle = Vector2.new(0.5, 0.5)
	local ball = Shapes.oval("Ball", middle, Vector2.one, Color3.new(1, 1, 1), 0.5)
	Shapes.outline(ball, LOOK.Ink, LOOK.Outline)
	local skin = Instance.new("UIGradient")
	skin.Color = LOOK.Skin
	skin.Rotation = 60
	skin.Parent = ball
	for _, place in CRATERS do
		local at, size = Vector2.new(place[1], place[2]), Vector2.new(place[3], place[3])
		local crater = Shapes.oval("Crater", at, size, LOOK.Crater, 0.5)
		crater.BackgroundTransparency = LOOK.CraterFade
		crater.Parent = ball
	end
	for _, place in FACE do
		local at, size = Vector2.new(place[1], place[2]), Vector2.new(place[3], place[4])
		local line = Shapes.oval("Face", at, size, LOOK.Ink, 0.5)
		line.Rotation = place[5]
		line.Parent = ball
	end
	ball.Parent = parent
	return ball, skin
end

return MoonBall
