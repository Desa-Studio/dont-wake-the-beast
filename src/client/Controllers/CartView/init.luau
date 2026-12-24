--!strict
-- CartView: draws each cart the server tags `Cart` over its invisible body, as the model its `Index` has
-- in Config/CartModels, with wheels that turn as the cart goes and a handle in the hands of who pulls it
-- (decisions D17, D50 and D77, and D11 of spec 005). Until its meshes are here it is drawn with blocks.
-- While the cart is `Restless` the drawing shakes; the body, which the server simulates, is never
-- touched. While something in it is `Awake` what glows pulses in the danger tone. The body comes in by
-- streaming: a cart without one yet is looked for again a few times per second.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local CartsConfig = require(ReplicatedStorage.Shared.Config.Carts)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Parent.UI.Theme)
local CartBlocks = require(script.CartBlocks)
local CartDrawing = require(script.CartDrawing)
local CartMeshes = require(script.CartMeshes)
local CartWreck = require(script.CartWreck)
local PullCamera = require(script.PullCamera)

type ClientContext = ClientContext.ClientContext

-- One tagged cart and what this client draws for it while its body is here.
type Cart = {
	model: Model,
	index: number,
	body: BasePart?,
	drawing: CartDrawing.Drawing?,
	restless: boolean,
	awake: boolean,
	-- How far the shake and the pulse have gone, in radians, and how many studs it has rolled.
	shake: number,
	pulse: number,
	rolled: number,
	-- Where the body was on the last frame, to know how far it went, and the root of who pulls it, and
	-- whether the drawing must be put there again even if neither moved: its shake just stopped.
	last: CFrame?,
	lastRoot: CFrame?,
	dirty: boolean,
	-- The life of its cage as a function of server time, as its model says it, and when it is whole.
	cage: CartTypes.CageState?,
	cageMax: number,
	trove: Packages.Trove,
}

-- A cart on show: whose model it is, which one, and what it is drawn with.
type Shown = { model: Model, index: number, ground: CFrame, drawing: CartDrawing.Drawing }

local TAG = "Cart"
-- What the server shows on the model of a cart and may change.
local SHOWN = table.freeze({ "Restless", "Awake", "Mode", "Cage", "CageAt", "CageRate", "CageMax" })
local FOLDER_NAME = "CartViews"
-- How fast the rails of a cart with something awake in it pulse, in radians per second.
local PULSE_SPEED = 6
-- How many chips jump when the damage takes a step, and how little of its cage is left to a cart that
-- goes because it broke: the clock of a client is a little behind the server.
local CHIPS = 5
local BROKEN_SHARE = 0.03
local DANGER = Theme.Colors.Tones.danger.Fill.Keypoints[1].Value

local CartView = {}

CartView.name = "CartView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local carts: { [Model]: Cart } = {}
-- The carts on show that still are blocks because their meshes had not come.
local onShow: { Shown } = {}
local folder: Folder? = nil
local sinceCheck = 0

-- Where the root of who pulls `cart` is, or nil while nobody does.
local function pullerOf(cart: Cart): CFrame?
	local owner = cart.model:GetAttribute("OwnerUserId")
	local find = ctx.deps.rootOf
	if find == nil or type(owner) ~= "number" or cart.model:GetAttribute("Mode") ~= "out" then
		return nil
	end
	local root = find(owner)
	return if root then root.CFrame else nil
end

-- Puts the drawing of `cart` on `body`, shaken while the cart is restless.
local function place(cart: Cart, drawing: CartDrawing.Drawing, body: BasePart, root: CFrame?)
	local base = body.CFrame
	if cart.restless then
		base *= CFrame.new(CartLooks.ShakeStuds * math.sin(cart.shake), 0, 0)
	end
	CartDrawing.place(drawing, base, cart.rolled, root)
end

-- The drawing of cart `index` with `slots` slots: its meshes, or blocks until they come.
local function drawingOf(index: number, slots: number, name: string): CartDrawing.Drawing?
	local look = CartLooks.Looks[index]
	if look == nil then
		return nil
	end
	return CartMeshes.build(index, name) or CartBlocks.build(look, slots, name)
end

-- The share of the life of its cage `cart` has left now, 1 while its model says nothing of it.
local function cageShare(cart: Cart): number
	local cage, now = cart.cage, ctx.deps.serverTime
	if cage == nil or now == nil or cart.cageMax <= 0 then
		return 1
	end
	return CartRules.cageAt(cage, now()) / cart.cageMax
end

-- Shows on the drawing of `cart` how broken its cage is. A step further, some chips jump off it, unless
-- it is `new` here: it came in broken.
local function wound(cart: Cart, drawing: CartDrawing.Drawing, body: BasePart, new: boolean?)
	local share, reached = cageShare(cart), 0
	for k, at in CartLooks.DamageAt do
		reached = if share <= at then k else reached
	end
	if reached == drawing.wound then
		return
	end
	local worse, look = reached > drawing.wound, CartLooks.Looks[cart.index]
	CartDrawing.setWound(drawing, reached, body.CFrame)
	if worse and not new and look and folder then
		CartWreck.chips(folder, { base = body.CFrame, size = body.Size, color = look.Body }, CHIPS)
	end
end

local function draw(cart: Cart, body: BasePart, root: Folder)
	local slots = cart.model:GetAttribute("Slots")
	local name = `Cart_{cart.model:GetAttribute("OwnerUserId")}`
	local drawing = drawingOf(cart.index, if type(slots) == "number" then slots else 0, name)
	if drawing then
		cart.body, cart.drawing, cart.last = body, drawing, body.CFrame
		place(cart, drawing, body, pullerOf(cart))
		wound(cart, drawing, body, true)
		drawing.model.Parent = root
	end
end

-- Leaves the wreck of `cart` where its body last was, if it left because its cage ran out.
local function breakIfSpent(cart: Cart)
	local drawing, at, look = cart.drawing, cart.last, CartLooks.Looks[cart.index]
	if drawing and at and look and folder and cageShare(cart) <= BROKEN_SHARE then
		cart.drawing = nil
		CartWreck.start(folder, drawing, { base = at, size = look.Size, color = look.Body })
	end
end

local function undraw(cart: Cart)
	if cart.drawing then
		CartDrawing.destroy(cart.drawing)
	end
	cart.drawing, cart.body, cart.last = nil, nil, nil
end

local function numberOn(model: Model, name: string): number?
	local value = model:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- Reads again what the server shows on the model of `cart`.
local function refresh(cart: Cart)
	cart.restless = cart.model:GetAttribute("Restless") == true
	cart.awake = cart.model:GetAttribute("Awake") == true
	cart.index = numberOn(cart.model, "Index") or 0
	local value, at = numberOn(cart.model, "Cage"), numberOn(cart.model, "CageAt")
	local rate = numberOn(cart.model, "CageRate")
	cart.cage = if value and at and rate then { value = value, at = at, rate = rate } else nil
	cart.cageMax = numberOn(cart.model, "CageMax") or 0
	if not cart.restless then
		cart.shake = 0
		cart.dirty = true
	end
	local drawing = cart.drawing
	if not cart.awake and drawing then
		cart.pulse = 0
		CartDrawing.light(drawing, DANGER, 0)
	end
end

-- Gives the carts on show their meshes as they come.
local function dress()
	for k = #onShow, 1, -1 do
		local shown = onShow[k]
		local drawing = CartMeshes.build(shown.index, shown.model.Name)
		if drawing then
			drawing.isOnShow = true
			CartDrawing.place(drawing, shown.ground, 0, nil)
			CartDrawing.moveInto(drawing, shown.drawing, shown.model)
			table.remove(onShow, k)
		end
	end
end

-- Draws the carts whose body arrived or whose meshes did, and drops the drawing of one whose body left.
local function check(root: Folder)
	for _, cart in carts do
		local body = cart.body
		local drawing = cart.drawing
		local isGone = body == nil or body.Parent == nil
		if isGone and cart.model.Parent == nil then
			-- The whole cart left: `untrack` says whether it broke.
			continue
		end
		if drawing and (isGone or (drawing.isBlocks and CartMeshes.has(cart.index))) then
			undraw(cart)
		end
		if cart.drawing == nil then
			local found = cart.model:FindFirstChild("Body")
			if found and found:IsA("BasePart") then
				draw(cart, found, root)
			end
		end
	end
end

-- Has the camera show the cart the player pulls now, whole, or go back to them.
local function followOwn()
	local player = ctx.deps.inputOwner
	if player and player:IsA("Player") then
		PullCamera.follow(player, PullCamera.pulledBy(player.UserId, carts :: any)) -- Reason: only read there.
	end
end

-- Moves one drawn cart on with its body: rolls its wheels by how far the body went forward, and
-- runs its shake and its pulse. A still, calm cart is left where it is.
local function follow(cart: Cart, drawing: CartDrawing.Drawing, body: BasePart, seconds: number)
	local now = body.CFrame
	local last = cart.last or now
	cart.rolled += (now.Position - last.Position):Dot(now.LookVector)
	cart.last = now
	local root = pullerOf(cart)
	local isStill = now == last and root == cart.lastRoot
	cart.lastRoot = root
	wound(cart, drawing, body)
	if cart.awake then
		cart.pulse += seconds * PULSE_SPEED
		local alpha = (1 - math.cos(cart.pulse)) / 2
		CartDrawing.light(drawing, DANGER, alpha)
	end
	if cart.restless then
		cart.shake += seconds * CartLooks.ShakeSpeed
	elseif isStill and not cart.dirty then
		return
	end
	cart.dirty = false
	place(cart, drawing, body, root)
end

-- The one loop of the module: which carts are here a few times per second, every drawing every
-- frame.
local function step(seconds: number)
	debug.profilebegin("CartView")
	sinceCheck += seconds
	-- Before `followOwn`: what it leaves, the camera has a frame to come back from.
	PullCamera.step(seconds)
	local root = folder
	if root and sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		check(root)
		dress()
		followOwn()
	end
	for _, cart in carts do
		local body, drawing = cart.body, cart.drawing
		if drawing and body and body.Parent then
			follow(cart, drawing, body, seconds)
		end
	end
	CartWreck.step(seconds)
	debug.profileend()
end

local function track(instance: Instance)
	if not instance:IsA("Model") or carts[instance] then
		return
	end
	-- Its own trove, not one of `connections`: carts come and go with streaming all session.
	local trove = Trove.new()
	local cart: Cart = {
		model = instance,
		index = 0,
		body = nil,
		drawing = nil,
		restless = false,
		awake = false,
		shake = 0,
		pulse = 0,
		rolled = 0,
		last = nil,
		lastRoot = nil,
		dirty = false,
		cage = nil,
		cageMax = 0,
		trove = trove,
	}
	carts[instance] = cart
	for _, name in SHOWN do
		trove:Connect(instance:GetAttributeChangedSignal(name), function()
			refresh(cart)
		end)
	end
	refresh(cart)
end

local function untrack(instance: Instance)
	local cart = if instance:IsA("Model") then carts[instance] else nil
	if cart then
		carts[cart.model] = nil
		-- What it says last may have come with its leave.
		refresh(cart)
		breakIfSpent(cart)
		undraw(cart)
		cart.trove:Destroy()
	end
end

-- Returns a drawing of cart `index`, empty and still, with its wheels on `ground`; nil for a cart that
-- does not exist. The caller owns it, and it turns from blocks into meshes once they come.
function CartView.display(index: number, ground: CFrame): Model?
	local cart = CartsConfig.Carts[index]
	local drawing = if cart then drawingOf(index, cart.Slots, `Cart{index}`) else nil
	if drawing == nil then
		return nil
	end
	local base = ground * CFrame.new(0, drawing.size.Y / 2, 0)
	drawing.isOnShow = true
	CartDrawing.place(drawing, base, 0, nil)
	if drawing.isBlocks then
		local model = drawing.model
		-- Its owner may take it away before its meshes come.
		model.Destroying:Once(function()
			for k, shown in onShow do
				if shown.model == model then
					table.remove(onShow, k)
					break
				end
			end
		end)
		table.insert(onShow, { model = model, index = index, ground = base, drawing = drawing })
	end
	return drawing.model
end

-- Stores dependencies and creates state. Must not yield.
function CartView.init(context: ClientContext)
	ctx = context
end

-- Asks for the meshes, makes the folder of the drawings, follows the tagged carts and starts the loop.
function CartView.start()
	local make = ctx.deps.createMeshPart
	if make then
		CartMeshes.start(make)
	end
	local worldRoot = ctx.deps.worldRoot
	if worldRoot then
		local views: Folder = connections:Add(Instance.new("Folder"))
		views.Name = FOLDER_NAME
		views.Parent = worldRoot
		folder = views
	end
	connections:Connect(CollectionService:GetInstanceAddedSignal(TAG), track)
	connections:Connect(CollectionService:GetInstanceRemovedSignal(TAG), untrack)
	for _, instance in CollectionService:GetTagged(TAG) do
		track(instance)
	end
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.CartViewController = CartView

return controller
