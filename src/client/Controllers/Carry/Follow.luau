--!strict
-- Follow: draws every carried beast in its carrier's arms, on every client, and makes a restless
-- one writhe there; a beast the server put in slot `CartSlot` of its carrier's cart sits on that
-- slot instead, still (the cart shakes, decision D77) and no bigger than the room of that slot. Carry owns it and calls `check` a few times
-- per second and `step` every frame. What a frame needs is kept on the beast's entry: the
-- carrier's root and the cart's slot, found again only when they go, and the attributes,
-- refreshed when the server changes them. It also reads how many beasts the local player holds.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext

-- A carried beast this client draws, whose arms it is in and how it moves there.
type Held = {
	drawing: Model,
	-- The scale of its size, which it came with, and its box at that scale from its pivot.
	scale: number,
	low: Vector3,
	high: Vector3,
	carrier: number,
	root: BasePart?,
	-- The slot of the carrier's cart the beast is in, and that slot's attachment once found.
	slot: number?,
	seat: Attachment?,
	-- Where the pivot of the drawing goes from the seat, or from the chest, for the beast to rest there.
	rest: CFrame,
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

-- The least and the greatest corners of the parts of `drawing`, from its pivot along its axes.
local function boxOf(drawing: Model): (Vector3, Vector3)
	local pivot = drawing:GetPivot()
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in drawing:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local at, half = pivot:ToObjectSpace(part.CFrame), part.Size / 2
			local x, y, z = at.XVector * half.X, at.YVector * half.Y, at.ZVector * half.Z
			local reach = x:Abs() + y:Abs() + z:Abs()
			low = low:Min(at.Position - reach)
			high = high:Max(at.Position + reach)
		end
	end
	return low, high
end

-- Looks for the seat of `entry` and draws its beast at the scale of its size, or smaller if it does
-- not fit its room: that of the seat, in the middle of it and on its floor, or that of the arms,
-- where a big one goes in front of the carrier and not through them.
local function settle(entry: Held)
	local seat, drawing = seatOf(entry), entry.drawing
	entry.seat = seat
	entry.rest = CFrame.identity
	local found = if seat then seat:GetAttribute("Room") else BeastLook.CarryRoom
	local low, high = entry.low, entry.high
	local size = high - low
	-- How much of its own size there is room for. The scale it is drawn at is decided here alone.
	local share = 1
	if typeof(found) == "Vector3" and size.X > 0 and size.Y > 0 and size.Z > 0 then
		local fits = found / size
		share = math.min(1, fits.X, fits.Y, fits.Z)
	else
		seat = nil
	end
	drawing:ScaleTo(entry.scale * share)
	if seat then
		local middle = (low + high) / 2
		entry.rest = CFrame.new(-Vector3.new(middle.X, low.Y, middle.Z) * share)
	elseif share < 1 then
		-- One that fits the arms is held by its middle, as ever. The near end of a big one is
		-- `high.Z` behind its pivot, which goes to CarryOffset.
		local over = high.Z * share + BeastLook.CarryOffset.Z + BeastLook.CarryGap
		entry.rest = CFrame.new(0, 0, -math.max(0, over))
	end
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
		settle(entry)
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

-- The body `seat` is on, while that body is still in the world.
local function bodyOf(seat: Attachment?): BasePart?
	local body = if seat then seat.Parent else nil
	return if body and body:IsA("BasePart") and body.Parent then body else nil
end

-- Starts drawing `model` in the arms of `carrier`, whose character root is `root`.
local function pickUp(model: Model, carrier: number, root: BasePart, worldRoot: Instance)
	local trove = Trove.new()
	local drawing = ctx.BeastView.buildDrawing({
		name = model.Name,
		species = textAttribute(model, "Species"),
		mutation = textAttribute(model, "Mutation"),
		size = textAttribute(model, CreatureView.SizeAttribute),
	})
	trove:Add(drawing)
	local low, high = boxOf(drawing)
	local entry: Held = {
		drawing = drawing,
		scale = drawing:GetScale(),
		low = low,
		high = high,
		carrier = carrier,
		root = root,
		slot = nil,
		seat = nil,
		rest = CFrame.identity,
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
	settle(entry)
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
		elseif entry and entry.slot and bodyOf(entry.seat) == nil then
			settle(entry)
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
		local body = bodyOf(seat)
		if seat and body then
			entry.drawing:PivotTo(body.CFrame * seat.CFrame * entry.rest)
			continue
		end
		local chest = root.CFrame * CARRY_OFFSET
		if entry.restless then
			entry.phase += seconds * BeastLook.WritheSpeed
			chest *= CFrame.Angles(0, 0, WRITHE * math.sin(entry.phase))
		end
		entry.drawing:PivotTo(chest * entry.rest)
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
