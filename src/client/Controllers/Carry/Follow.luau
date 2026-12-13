--!strict
-- Follow: draws every carried beast in its carrier's arms, on every client, and makes a restless
-- one writhe there; a beast the server put in slot `CartSlot` of its carrier's cart sits on that
-- slot instead, still (the cart shakes, decision D77). Carry owns it and calls `check` a few times
-- per second and `step` every frame. What a frame needs is kept on the beast's entry: the
-- carrier's root and the cart's slot, found again only when they go, and the attributes,
-- refreshed when the server changes them. It also reads how many beasts the local player holds.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext

-- A carried beast this client draws, whose arms it is in and how it moves there.
type Held = {
	drawing: Model,
	carrier: number,
	root: BasePart?,
	-- The slot of the carrier's cart the beast is in, and that slot's attachment once found.
	slot: number?,
	seat: Attachment?,
	restless: boolean,
	-- How far its writhe has gone, in radians of the wobble.
	phase: number,
	trove: Packages.Trove,
}

local CARRY_OFFSET = CFrame.new(BeastLook.CarryOffset)
local CART_TAG = "Cart"
local WRITHE = math.rad(BeastLook.WritheDegrees)

local Follow = {}

local ctx: ClientContext
local held: { [Model]: Held } = {}

local function rootOf(userId: number): BasePart?
	local find = ctx.deps.rootOf
	return if find then find(userId) else nil
end

local function drop(model: Model)
	local entry = held[model]
	if entry then
		held[model] = nil
		entry.trove:Destroy()
	end
end

-- The attachment of slot `entry.slot` on the body of the cart of the carrier of `entry`, or nil
-- while the beast is in the arms or the cart has not reached this client.
local function seatOf(entry: Held): Attachment?
	local slot = entry.slot
	if slot == nil then
		return nil
	end
	for _, cart in CollectionService:GetTagged(CART_TAG) do
		local body = if cart:GetAttribute("OwnerUserId") == entry.carrier
			then cart:FindFirstChild("Body")
			else nil
		local seat = if body then body:FindFirstChild(`Slot{slot}`) else nil
		if seat and seat:IsA("Attachment") then
			return seat
		end
	end
	return nil
end

-- Reads again what the server shows of `model`, and drops it once it is not in those arms.
local function refresh(model: Model, entry: Held)
	local carried = model:GetAttribute("State") == "Carried"
	if not carried or model:GetAttribute("Carrier") ~= entry.carrier then
		drop(model)
		return
	end
	entry.restless = model:GetAttribute("Mood") == "Restless"
	local value = model:GetAttribute("CartSlot")
	local slot = if type(value) == "number" then value else nil
	if slot ~= entry.slot then
		-- Another slot, or the arms: the seat is looked for again.
		entry.slot = slot
		entry.seat = seatOf(entry)
	end
	if not entry.restless then
		entry.phase = 0
	end
end

-- The text attribute `name` of `model`, or nil when it has none.
local function textAttribute(model: Model, name: string): string?
	local value = model:GetAttribute(name)
	return if type(value) == "string" then value else nil
end

-- Whether `seat` is still on a body in the world.
local function seated(seat: Attachment?): boolean
	local body = if seat then seat.Parent else nil
	return body ~= nil and body.Parent ~= nil
end

-- Starts drawing `model` in the arms of `carrier`, whose character root is `root`.
local function pickUp(model: Model, carrier: number, root: BasePart, worldRoot: Instance)
	local trove = Trove.new()
	local drawing = ctx.BeastView.buildDrawing(
		model.Name,
		textAttribute(model, "Species"),
		textAttribute(model, "Mutation")
	)
	trove:Add(drawing)
	local entry: Held = {
		drawing = drawing,
		carrier = carrier,
		root = root,
		slot = nil,
		seat = nil,
		restless = false,
		phase = 0,
		trove = trove,
	}
	held[model] = entry
	local function onChange()
		refresh(model, entry)
	end
	for _, name in { "State", "Carrier", "Mood", "CartSlot" } do
		trove:Connect(model:GetAttributeChangedSignal(name), onChange)
	end
	refresh(model, entry)
	drawing.Parent = worldRoot
end

-- Stores the context. Must not yield.
function Follow.init(context: ClientContext)
	ctx = context
end

-- Starts drawing the beasts that became carried by somebody with a character, and drops the ones
-- BeastView no longer sees carried.
function Follow.check()
	local worldRoot = ctx.deps.worldRoot
	if worldRoot == nil then
		return
	end
	local carried = ctx.BeastView.carried()
	for model in held do
		if carried[model] == nil then
			drop(model)
		end
	end
	for model, carrier in carried do
		local entry = held[model]
		local root = if entry == nil then rootOf(carrier) else nil
		if root then
			pickUp(model, carrier, root, worldRoot)
		elseif entry and entry.slot and not seated(entry.seat) then
			entry.seat = seatOf(entry)
		end
	end
end

-- The root of the carrier of `entry`, looked up again only when the one it had left the world,
-- as a character does when it dies.
local function rootFor(entry: Held): BasePart?
	local root = entry.root
	if root == nil or root.Parent == nil then
		root = rootOf(entry.carrier)
		entry.root = root
	end
	return root
end

-- Moves every carried beast to its carrier's chest, writhing if it is restless, and drops it
-- once its carrier has no character.
function Follow.step(seconds: number)
	for model, entry in held do
		local root = rootFor(entry)
		if root == nil then
			drop(model)
			continue
		end
		local seat = entry.seat
		if seat and seated(seat) then
			-- Reason: `seated` checked that the seat hangs from a body.
			entry.drawing:PivotTo((seat.Parent :: BasePart).CFrame * seat.CFrame)
			continue
		end
		local chest = root.CFrame * CARRY_OFFSET
		if entry.restless then
			entry.phase += seconds * BeastLook.WritheSpeed
			chest *= CFrame.Angles(0, 0, WRITHE * math.sin(entry.phase))
		end
		entry.drawing:PivotTo(chest)
	end
end

-- How many beasts the local player can hold: the slots of their cart while it is out (the state
-- key `cart`), and Config/Trip.ArmSlots otherwise.
function Follow.capacity(): number
	local cart = ctx.ClientState.get("cart")
	if type(cart) ~= "table" then
		return TripConfig.ArmSlots
	end
	-- Reason: the server's state sync sends the cart as a table of Types/Cart.CartView.
	local view = cart :: { mode: unknown, slots: unknown }
	local slots = view.slots
	return if view.mode == "out" and type(slots) == "number" then slots else TripConfig.ArmSlots
end

return Follow
