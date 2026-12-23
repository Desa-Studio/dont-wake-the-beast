--!strict
-- CoinPile: the heap of coins beside a pen and the label with how many there are (D14). Its coins
-- come from a reserve shared by every pile and go back to it: a pile that shrinks or goes away
-- makes no garbage, and one that grows takes the coins another left. A new coin pops in, the top
-- one spins, and the label swells when the heap grows. However big its coins get, a heap stays
-- within CoinPile.Reach of its middle: it grows up instead.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local CoinPileRules = require(ReplicatedStorage.Shared.Rules.CoinPileRules)

export type Pile = {
	model: Model,
	-- Where the heap stands on the ground.
	base: CFrame,
	coins: { Part },
	scale: number,
	gui: BillboardGui,
	label: TextLabel,
	swell: UIScale,
	-- Seconds since each coin of `coins` came in, for its pop; the label's swell left; the spin.
	ages: { number },
	swelling: number,
	spin: number,
}

-- How big a coin is at scale 1: a flat disc.
local COIN_SIZE = Vector3.new(0.25, 1.2, 1.2)
local COIN_COLOR = Color3.fromRGB(255, 196, 45)
-- The heap, layer by layer from the ground: how many coins, how far from the middle, how high.
local LAYERS = table.freeze({
	{ count = 1, radius = 0, height = 0 },
	{ count = 6, radius = 0.9, height = 0 },
	{ count = 6, radius = 0.55, height = 0.22 },
	{ count = 4, radius = 0.35, height = 0.44 },
	{ count = 2, radius = 0.18, height = 0.66 },
	{ count = 1, radius = 0, height = 0.88 },
})
-- How far from the middle of a heap its coins reach at most, in studs.
local REACH = 3
-- How much higher than the one before each coin lies: two in the same plane would flicker.
local COIN_STEP = 0.02
-- How long a new coin takes to pop in and the label to swell back, and by how much it swells.
local POP_SECONDS = 0.2
local SWELL_SECONDS = 0.3
local SWELL = 0.25
-- How fast the top coin spins, in radians a second.
local SPIN_SPEED = 3
-- How high the heap is at scale 1, up to the edge of the coin that stands on it. The label floats
-- this far over it, and is this big, in studs.
local HEAP_HEIGHT = LAYERS[#LAYERS].height + COIN_SIZE.Y
local STEPS_HEIGHT = COIN_STEP * (Economy.MaxDrawnCoins - 1)
local LABEL_GAP = 0.6
local LABEL_SIZE = Vector2.new(6, 1.6)
local LABEL_COLORS = ColorSequence.new(Color3.fromRGB(255, 240, 160), Color3.fromRGB(255, 180, 30))

-- Where each coin lies in the heap at scale 1, around its middle: flat, a little turned.
local SPOTS: { CFrame } = {}
-- How much the scale of a heap has to change for its coins to be put again: a hundredth is not seen.
local SCALE_STEP = 0.01
local widest = 0
for layer, spec in LAYERS do
	widest = math.max(widest, spec.radius)
	for at = 1, spec.count do
		local angle = (at / spec.count + layer * 0.1) * 2 * math.pi
		local offset =
			Vector3.new(math.cos(angle) * spec.radius, spec.height, math.sin(angle) * spec.radius)
		local turn = CFrame.Angles(0, angle, 0)
		-- A cylinder's axis is X: laid on its side, the coin lies flat.
		table.insert(
			SPOTS,
			CFrame.new(offset + Vector3.new(0, COIN_SIZE.X / 2, 0))
				* turn
				* CFrame.Angles(0, 0, math.pi / 2)
		)
	end
end
assert(#SPOTS == Economy.MaxDrawnCoins, "CoinPile: the heap must have a spot for every drawn coin")
table.freeze(SPOTS)

local CoinPile = {}

-- Whoever places a heap leaves this much room around its middle.
CoinPile.Reach = REACH

-- Coins no pile is drawing, out of the world.
local reserve: { Part } = {}

local function newCoin(): Part
	local coin = Instance.new("Part")
	coin.Name = "Coin"
	coin.Shape = Enum.PartType.Cylinder
	coin.Color = COIN_COLOR
	coin.Material = Enum.Material.Metal
	coin.Reflectance = 0.2
	coin.Anchored = true
	coin.CanCollide = false
	coin.CanTouch = false
	coin.CanQuery = false
	coin.CastShadow = false
	return coin
end

-- Puts the label over a heap of `scale`: a big heap would hide one at a fixed height.
local function liftLabel(gui: BillboardGui, scale: number)
	local lift = HEAP_HEIGHT * scale + STEPS_HEIGHT + LABEL_GAP + LABEL_SIZE.Y / 2
	gui.StudsOffset = Vector3.new(0, lift, 0)
end

local function buildLabel(anchor: BasePart): (BillboardGui, TextLabel, UIScale)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(LABEL_SIZE.X, LABEL_SIZE.Y)
	liftLabel(gui, 1)
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Name = "Amount"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.TextScaled = true
	label.FontFace = BeastLook.LabelFont
	label.TextColor3 = Color3.new(1, 1, 1)
	local gradient = Instance.new("UIGradient")
	gradient.Color = LABEL_COLORS
	gradient.Rotation = 90
	gradient.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Color = BeastLook.LabelStroke
	stroke.Thickness = BeastLook.LabelStrokeThickness
	stroke.Parent = label
	local swell = Instance.new("UIScale")
	swell.Parent = label
	label.Parent = gui
	gui.Adornee = anchor
	gui.Parent = anchor
	return gui, label, swell
end

-- A new empty pile named `name` standing at `base`, under `parent`.
function CoinPile.new(name: string, base: CFrame, parent: Instance): Pile
	local model = Instance.new("Model")
	model.Name = name
	local anchor = Instance.new("Part")
	anchor.Name = "Anchor"
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Size = Vector3.one
	anchor.CFrame = base
	anchor.Parent = model
	local gui, label, swell = buildLabel(anchor)
	label.Text = "0"
	model.Parent = parent
	return {
		model = model,
		base = base,
		coins = {},
		scale = 1,
		gui = gui,
		label = label,
		swell = swell,
		ages = {},
		swelling = 0,
		spin = 0,
	}
end

-- Where the middle of coin `at` lies in a heap of `scale`, from the middle of the heap. Its coins lie
-- `scale` times as far apart, or as far as REACH lets coins that big.
local function lies(at: number, scale: number): Vector3
	local spot = SPOTS[at].Position
	local apart = math.min(scale, (REACH - COIN_SIZE.Y / 2 * scale) / widest)
	return Vector3.new(spot.X * apart, spot.Y * scale + COIN_STEP * (at - 1), spot.Z * apart)
end

-- Puts coin `at` of `pile` where it lies, at `grow` of its full size. The top coin stands on its
-- edge and turns by the pile's spin, so it shows its face and then its edge as it spins.
local function place(pile: Pile, at: number, grow: number)
	local coin = pile.coins[at]
	local size = pile.scale * math.max(grow, 0.05)
	coin.Size = COIN_SIZE * size
	local lift = pile.base * CFrame.new(lies(at, pile.scale))
	if at == #pile.coins then
		-- Standing, its middle is a radius above the ground instead of half its thickness.
		local stand = Vector3.new(0, (COIN_SIZE.Y - COIN_SIZE.X) / 2 * size, 0)
		coin.CFrame = lift * CFrame.new(stand) * CFrame.Angles(0, pile.spin, 0)
	else
		coin.CFrame = lift * SPOTS[at].Rotation
	end
end

-- Puts every coin of `pile` where it lies: a new top coin stands up and the old one lies down.
local function placeAll(pile: Pile)
	for at in pile.coins do
		place(pile, at, math.min(1, pile.ages[at] / POP_SECONDS))
	end
end

-- Shows `value` coins on `pile`: CoinPileRules.pile of them, the rest back in the reserve. A heap that
-- grows as its coins accrue takes its new size once it is different enough to be seen.
function CoinPile.set(pile: Pile, value: number)
	local wanted = CoinPileRules.pile(value)
	local changed = wanted.count ~= #pile.coins or math.abs(wanted.scale - pile.scale) >= SCALE_STEP
	pile.scale = if changed then wanted.scale else pile.scale
	if wanted.count > #pile.coins then
		pile.swelling = SWELL_SECONDS
	end
	while #pile.coins > wanted.count do
		local coin = table.remove(pile.coins) :: Part
		table.remove(pile.ages)
		coin.Parent = nil
		table.insert(reserve, coin)
	end
	while #pile.coins < wanted.count do
		local coin = table.remove(reserve) or newCoin()
		table.insert(pile.coins, coin)
		table.insert(pile.ages, 0)
		coin.Parent = pile.model
	end
	if changed then
		liftLabel(pile.gui, pile.scale)
		placeAll(pile)
	end
	pile.label.Text = Format.thousands(math.max(0, math.floor(value)))
end

-- Moves the pops, the spin of the top coin and the swell of the label on by `seconds`. Without `spins`,
-- for a pile too far to see it, the top coin stands still.
function CoinPile.step(pile: Pile, seconds: number, spins: boolean)
	if spins then
		pile.spin = (pile.spin + seconds * SPIN_SPEED) % (2 * math.pi)
	end
	local top = #pile.coins
	for at, age in pile.ages do
		if age < POP_SECONDS or (spins and at == top) then
			pile.ages[at] = math.min(age + seconds, POP_SECONDS)
			place(pile, at, pile.ages[at] / POP_SECONDS)
		end
	end
	if pile.swelling > 0 then
		pile.swelling = math.max(0, pile.swelling - seconds)
		pile.swell.Scale = 1 + SWELL * math.sin(math.pi * pile.swelling / SWELL_SECONDS)
	end
end

-- Puts every coin of `pile` back in the reserve and takes the pile out of the world.
function CoinPile.release(pile: Pile)
	for _, coin in pile.coins do
		coin.Parent = nil
		table.insert(reserve, coin)
	end
	table.clear(pile.coins)
	table.clear(pile.ages)
	pile.model:Destroy()
end

return CoinPile
