--!strict
-- CartView: draws each cart the server tags `Cart` over its invisible body, in the look of
-- Config/CartLooks for its `Index`, with wheels that turn as the cart goes (decisions D17, D50 and
-- D77). While the cart is `Restless` the drawing shakes; the body, which the server simulates, is
-- never touched. While something in it is `Awake` the rails pulse in the danger tone. The body
-- comes in by streaming: a cart without one yet is looked for again a few times per second.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local CartsConfig = require(ReplicatedStorage.Shared.Config.Carts)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Parent.UI.Theme)
local CartBlocks = require(script.CartBlocks)

type ClientContext = ClientContext.ClientContext

-- One tagged cart and what this client draws for it while its body is here.
type Cart = {
	model: Model,
	body: BasePart?,
	drawing: CartBlocks.Drawing?,
	restless: boolean,
	awake: boolean,
	-- How far the shake and the pulse have gone, in radians, and how far the wheels have turned.
	shake: number,
	pulse: number,
	spin: number,
	-- Where the body was on the last frame, to know how far it went, and whether the drawing must
	-- be put on it again even if it did not move: its shake just stopped.
	last: CFrame?,
	dirty: boolean,
	trove: Packages.Trove,
}

local TAG = "Cart"
local FOLDER_NAME = "CartViews"
-- How fast the rails of a cart with something awake in it pulse, in radians per second.
local PULSE_SPEED = 6
local DANGER = Theme.Colors.Tones.danger.Fill.Keypoints[1].Value
local WHEEL_RADIUS = CartLooks.WheelSize / 2

local CartView = {}

CartView.name = "CartView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local carts: { [Model]: Cart } = {}
local folder: Folder? = nil
local sinceCheck = 0

-- Puts the drawing of `cart` on `body`, shaken while the cart is restless.
local function place(cart: Cart, drawing: CartBlocks.Drawing, body: BasePart)
	local base = body.CFrame
	if cart.restless then
		base *= CFrame.new(CartLooks.ShakeStuds * math.sin(cart.shake), 0, 0)
	end
	CartBlocks.place(drawing, base, cart.spin)
end

local function draw(cart: Cart, body: BasePart, root: Folder)
	local index = cart.model:GetAttribute("Index")
	local look = if type(index) == "number" then CartLooks.Looks[index] else nil
	if look == nil then
		return
	end
	local slots = cart.model:GetAttribute("Slots")
	local drawing = CartBlocks.build(
		look,
		if type(slots) == "number" then slots else 0,
		`Cart_{cart.model:GetAttribute("OwnerUserId")}`
	)
	cart.body, cart.drawing, cart.last = body, drawing, body.CFrame
	place(cart, drawing, body)
	drawing.model.Parent = root
end

local function undraw(cart: Cart)
	if cart.drawing then
		cart.drawing.model:Destroy()
	end
	cart.drawing, cart.body, cart.last = nil, nil, nil
end

-- Reads again the flags the server shows on the model of `cart`.
local function refresh(cart: Cart)
	cart.restless = cart.model:GetAttribute("Restless") == true
	cart.awake = cart.model:GetAttribute("Awake") == true
	if not cart.restless then
		cart.shake = 0
		cart.dirty = true
	end
	local drawing = cart.drawing
	if not cart.awake and drawing then
		cart.pulse = 0
		CartBlocks.paintRails(drawing, drawing.look.Accent)
	end
end

-- Draws the carts whose body arrived, and drops the drawing of one whose body left.
local function check(root: Folder)
	for _, cart in carts do
		local body = cart.body
		if cart.drawing and (body == nil or body.Parent == nil) then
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

-- Moves one drawn cart on with its body: rolls its wheels by how far the body went forward, and
-- runs its shake and its pulse. A still, calm cart is left where it is.
local function follow(cart: Cart, drawing: CartBlocks.Drawing, body: BasePart, seconds: number)
	local now = body.CFrame
	local last = cart.last or now
	-- Rolling towards the front (-Z) turns the top of a wheel to the front: a negative turn on X.
	local forward = (now.Position - last.Position):Dot(now.LookVector)
	cart.spin = (cart.spin - forward / WHEEL_RADIUS) % (2 * math.pi)
	cart.last = now
	if cart.awake then
		cart.pulse += seconds * PULSE_SPEED
		local alpha = (1 - math.cos(cart.pulse)) / 2
		CartBlocks.paintRails(drawing, drawing.look.Accent:Lerp(DANGER, alpha))
	end
	if cart.restless then
		cart.shake += seconds * CartLooks.ShakeSpeed
	elseif now == last and not cart.dirty then
		return
	end
	cart.dirty = false
	place(cart, drawing, body)
end

-- The one loop of the module: which carts are here a few times per second, every drawing every
-- frame.
local function step(seconds: number)
	debug.profilebegin("CartView")
	sinceCheck += seconds
	local root = folder
	if root and sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		check(root)
	end
	for _, cart in carts do
		local body, drawing = cart.body, cart.drawing
		if drawing and body and body.Parent then
			follow(cart, drawing, body, seconds)
		end
	end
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
		body = nil,
		drawing = nil,
		restless = false,
		awake = false,
		shake = 0,
		pulse = 0,
		spin = 0,
		last = nil,
		dirty = false,
		trove = trove,
	}
	carts[instance] = cart
	for _, name in { "Restless", "Awake" } do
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
		undraw(cart)
		cart.trove:Destroy()
	end
end

-- Returns a drawing of cart `index`, empty and still, with its wheels on `ground`; nil for a cart that
-- does not exist. The caller owns it.
function CartView.display(index: number, ground: CFrame): Model?
	local look, cart = CartLooks.Looks[index], CartsConfig.Carts[index]
	if look == nil or cart == nil then
		return nil
	end
	local drawing = CartBlocks.build(look, cart.Slots, `Cart{index}`)
	CartBlocks.place(drawing, ground * CFrame.new(0, look.Size.Y / 2, 0), 0)
	return drawing.model
end

-- Stores dependencies and creates state. Must not yield.
function CartView.init(context: ClientContext)
	ctx = context
end

-- Makes the folder of the drawings, follows the tagged carts and starts the loop.
function CartView.start()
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
