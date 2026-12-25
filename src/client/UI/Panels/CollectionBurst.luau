--!strict
-- CollectionBurst: the sparks that fly out of a piece of the collection panel when a reward is paid.
-- They are made once, with their tweens, and played again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

local BURST = Theme.Collection.Burst
local COLORS = Theme.Colors
local MIDDLE = UDim2.fromScale(0.5, 0.5)
-- The sparks take these in turns.
local TINTS = { COLORS.Highlight, COLORS.White, COLORS.Selection }
table.freeze(TINTS)

local CollectionBurst = {}

-- Puts `spark` in the middle, as it starts. It also waits like this: what has just been shown is drawn once as it
-- was, and one as large as its holder is a white square over all of it.
local function rest(spark: Frame)
	spark.Position, spark.Rotation = MIDDLE, BURST.Tilt
	spark.Size = UDim2.fromOffset(BURST.Size, BURST.Size)
end

-- Prepares the sparks over the middle of `holder`, owned by `trove`, and returns the function that
-- has them fly.
function CollectionBurst.new(holder: Frame, trove: Packages.Trove): () -> ()
	local sparks: Frame = trove:Add(Layers.frame("Burst", nil))
	sparks.ZIndex = Layers.Z.Sticker
	sparks.Visible = false
	local plays: { () -> () } = {}
	for index = 1, BURST.Count do
		local spark = Layers.frame("Spark", sparks)
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.BackgroundColor3 = TINTS[index % #TINTS + 1]
		Layers.corner(spark, BURST.Corner)
		rest(spark)
		local angle = 2 * math.pi * index / BURST.Count
		-- Every other one stops nearer, so they do not fly as a ring.
		local reach = BURST.Reach * (if index % 2 == 0 then 1 else BURST.Near)
		local flight = trove:Add(TweenService:Create(spark, BURST.Time, {
			Position = MIDDLE
				+ UDim2.fromOffset(math.cos(angle) * reach.X, math.sin(angle) * reach.Y),
			Size = UDim2.fromOffset(BURST.EndSize, BURST.EndSize),
			Rotation = BURST.Tilt + BURST.Turn,
			BackgroundTransparency = 1,
		}))
		table.insert(plays, function()
			rest(spark)
			spark.BackgroundTransparency = 0
			flight:Play()
		end)
	end
	sparks.Parent = holder
	return function()
		sparks.Visible = true
		for _, play in plays do
			play()
		end
	end
end

return CollectionBurst
