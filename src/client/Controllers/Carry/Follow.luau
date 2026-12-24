--!strict
-- Follow: draws every carried beast held by its carrier, on every client: across the chest, where
-- Poses has both arms round it and moves it with the body. It breathes asleep and stirs when it is restless; one of blocks, which
-- cannot, writhes. A beast the server put in slot `CartSlot` of its carrier's cart sits on that slot
-- instead, still (the cart shakes, decision D77), and the arms are free. In both places it is drawn no
-- bigger than its room, which is that of a large one: the sizes are told apart there too (D123). Carry
-- owns it and calls `check` a few times per second and `step` every frame. What a frame needs is kept
-- on the beast's entry: the carrier's root and the cart's slot, found again only when they go, and the
-- attributes, refreshed when the server changes them. It also reads how many beasts the local player
-- holds.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local PosesConfig = require(ReplicatedStorage.Shared.Config.Poses)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local HoldRules = require(ReplicatedStorage.Shared.Rules.HoldRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Handover = require(script.Parent.Handover)
local Shrink = require(script.Parent.Shrink)

type ClientContext = ClientContext.ClientContext

-- A carried beast this client draws, whose arms it is in and how it moves there.
type Held = {
	read model: Model,
	drawing: Model,
	-- The scale of its size, which it came with, how many times as big as it the largest one of its
	-- species is, and its box at that scale: as it lies, and as it stands if it can.
	scale: number,
	largest: number,
	lying: ClientContext.Box,
	standing: ClientContext.Box?,
	carrier: number,
	root: BasePart?,
	-- The slot of the carrier's cart the beast is in, and that slot's attachment once found.
	slot: number?,
	seat: Attachment?,
	-- How it is held while it is not in a seat.
	hold: HoldRules.Hold,
	-- Where the pivot of the drawing goes from the seat, or from the middle of the held beast.
	rest: CFrame,
	-- The scale it is drawn at, once it is no colossus.
	whole: number,
	-- Where that pivot was last put.
	place: CFrame?,
	restless: boolean,
	-- Whether it is up, which only happens in a cart.
	awake: boolean,
	-- Whether it is drawn with blocks: those have no clip to stir with.
	blocks: boolean,
	-- How far its writhe has gone, in radians of the wobble.
	phase: number,
	trove: Packages.Trove,
}

local CART_TAG = "Cart"
-- When, of the time it takes to put a beast down, it is on the ground.
local DOWN_SHARE = 0.6
local WRITHE = math.rad(BeastLook.WritheDegrees)

local Follow = {}

local ctx: ClientContext
local held: { [Model]: Held } = {}
-- The beasts on their way from the arms to the ground, delivered, and for how much longer.
local leaving: { [Held]: number } = {}

local function rootOf(userId: number): BasePart?
	local find = ctx.deps.rootOf
	return if find then find(userId) else nil
end

-- Stops drawing the beast of `model`. One that its carrier delivers from the arms goes down to the ground
-- with their hands first.
local function drop(model: Model)
	local entry = held[model]
	if entry == nil then
		return
	end
	held[model] = nil
	if entry.seat then
		entry.trove:Destroy()
		return
	end
	local root = entry.root
	local isDelivered = root ~= nil and root.Parent ~= nil and Handover.isDelivered(model, root)
	ctx.Poses.letGo(entry.carrier, model, isDelivered)
	if isDelivered then
		leaving[entry] = PosesConfig.Moments.DropSeconds * DOWN_SHARE
	else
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
local function boxOf(drawing: Model): ClientContext.Box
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
	return { low = low, high = high }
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

-- Looks for the seat of `entry` and draws its beast at the scale of its size, or smaller if the largest
-- one of its species does not fit its room: that of the seat, in the middle of it and on its floor, or
-- that of the arms, which hold it against the chest. One that is up in its seat takes more room than one
-- that lies.
local function settle(entry: Held)
	local seat, drawing = seatOf(entry), entry.drawing
	entry.seat = seat
	local found = if seat then seat:GetAttribute("Room") else BeastLook.CarryRoom
	local box = if seat and entry.awake and entry.standing then entry.standing else entry.lying
	local low, high = box.low, box.high
	local size = high - low
	-- How much of its own size there is room for. The scale it is drawn at is decided here alone.
	local share = if typeof(found) == "Vector3"
		then HoldRules.share(size, found, entry.largest)
		else 1
	entry.whole = entry.scale * share
	drawing:ScaleTo(entry.whole)
	local middle = (low + high) / 2
	if seat == nil then
		entry.hold = HoldRules.pose(size * share)
		entry.rest = CFrame.new(-middle * share)
	elseif found then
		entry.rest = CFrame.new(-Vector3.new(middle.X, low.Y, middle.Z) * share)
	else
		entry.rest = CFrame.identity
	end
	if seat == nil then
		ctx.Poses.hold(entry.carrier, entry.hold, entry.model)
	else
		ctx.Poses.letGo(entry.carrier, entry.model, false)
	end
end

-- Measures again the beast whose `drawing` has just changed into its mutation, and holds it as it is
-- now. One that is up cannot be measured as it lies: it is taken to have grown there as much as it has
-- standing.
local function onDressed(drawing: Model)
	for _, entry in held do
		if entry.drawing == drawing then
			drawing:ScaleTo(entry.scale)
			local before, now = entry.standing, ctx.BeastView.standingBox(drawing)
			entry.standing = now
			if not entry.awake then
				entry.lying = boxOf(drawing)
			elseif before and now then
				local grown = (now.high - now.low) / (before.high - before.low)
				entry.lying = { low = entry.lying.low * grown, high = entry.lying.high * grown }
			end
			settle(entry)
		end
	end
end

-- The clip of a carried beast in `mood`: in the arms even one that has just woken stirs, since the
-- server takes it out of them; in a cart it is awake (decisions D99 and D122 of spec 002).
local function clipFor(mood: unknown, inCart: boolean): string
	if mood == "Awake" and inCart then
		return "Awake"
	end
	return if mood == "Restless" or mood == "Awake" then "Stir" else "Sleep"
end

-- The slot of a cart the server shows for `model`, or nil for one in the arms.
local function slotOf(model: Model): number?
	local value = model:GetAttribute("CartSlot")
	return if type(value) == "number" then value else nil
end

-- Reads again what the server shows of `model`, and drops it once it is not in those arms.
local function refresh(model: Model, entry: Held)
	local carried = model:GetAttribute("State") == "Carried"
	if not carried or model:GetAttribute("Carrier") ~= entry.carrier then
		drop(model)
		return
	end
	local mood = model:GetAttribute("Mood")
	entry.restless = mood == "Restless"
	local slot = slotOf(model)
	local awake = mood == "Awake" and slot ~= nil
	if slot ~= entry.slot or awake ~= entry.awake then
		-- Another slot, or the arms, or another shape: the seat is looked for again.
		entry.slot, entry.awake = slot, awake
		settle(entry)
	end
	if not entry.restless then
		entry.phase = 0
	end
	ctx.BeastView.playDrawing(entry.drawing, clipFor(mood, slot ~= nil))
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
	local trove, species = Trove.new(), textAttribute(model, "Species")
	local drawing: Model = trove:Add(ctx.BeastView.buildDrawing({
		name = model.Name,
		species = species,
		mutation = textAttribute(model, "Mutation"),
		size = textAttribute(model, CreatureView.SizeAttribute),
		clip = "Sleep",
	}))
	local lying = boxOf(drawing)
	-- A creature turns about a part nobody sees; a drawing of blocks, about its body.
	local pivot = drawing.PrimaryPart
	local entry: Held = {
		model = model,
		drawing = drawing,
		scale = drawing:GetScale(),
		largest = SizeRules.largest(species) / drawing:GetScale(),
		lying = lying,
		standing = ctx.BeastView.standingBox(drawing),
		carrier = carrier,
		root = root,
		slot = slotOf(model),
		seat = nil,
		hold = HoldRules.pose(lying.high - lying.low),
		rest = CFrame.identity,
		whole = drawing:GetScale(),
		place = nil,
		restless = false,
		awake = false,
		blocks = pivot ~= nil and pivot.Transparency < 1,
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
	trove:Connect(model.AncestryChanged, function()
		if not model:IsDescendantOf(game) then
			drop(model)
		end
	end)
	settle(entry)
	Shrink.start(drawing, ctx.BeastView.takeColossus(model))
	refresh(model, entry)
	drawing.Parent = worldRoot
end

-- Stores the context. Must not yield.
function Follow.init(context: ClientContext)
	ctx = context
end

-- Follows the changes of the drawings from now on, with a connection of the caller's.
function Follow.start(connections: Packages.Trove)
	connections:Connect(ctx.BeastView.Dressed, onDressed)
end

-- Whether `entry` wears blocks because the meshes of the creature of `model` had not arrived, and now
-- they have.
local function isOutdated(model: Model, entry: Held): boolean
	return entry.blocks and ctx.BeastView.isCreature(textAttribute(model, "Species"))
end

-- Starts drawing the beasts that became carried by somebody with a character, and drops the ones
-- BeastView no longer sees carried. One whose creature has just arrived is drawn again at once.
function Follow.check()
	local worldRoot = ctx.deps.worldRoot
	if worldRoot == nil then
		return
	end
	local carried = ctx.BeastView.carried()
	for model, entry in held do
		if carried[model] == nil or isOutdated(model, entry) then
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

-- Where the pivot of the drawing of `entry` goes now, `seconds` after the last frame: on its seat, or
-- against the chest of the carrier, whose root is `root`.
local function placeOf(entry: Held, root: BasePart, seconds: number): CFrame
	local seat = entry.seat
	local body = bodyOf(seat)
	if seat and body then
		return body.CFrame * seat.CFrame * entry.rest
	end
	local chest = root.CFrame * ctx.Poses.swayOf(entry.carrier) * entry.hold.beast
	if entry.restless and entry.blocks then
		entry.phase += seconds * BeastLook.WritheSpeed
		chest *= CFrame.Angles(0, 0, WRITHE * math.sin(entry.phase))
	end
	return chest * entry.rest
end

-- Moves every carried beast with its carrier or its cart, and drops it once its carrier has no
-- character.
function Follow.step(seconds: number)
	for model, entry in held do
		local root = rootFor(entry)
		if root == nil then
			drop(model)
			continue
		end
		-- Moving a drawing is nearly all this loop costs: one whose carrier stands still stays.
		local grown = Shrink.step(entry.drawing, entry.whole, seconds) - 1
		local place = placeOf(entry, root, seconds) + (entry.rest.Position * grown)
		if place ~= entry.place then
			entry.place = place
			entry.drawing:PivotTo(place)
		end
	end
	for entry, left in leaving do
		local root = entry.root
		if left <= 0 or root == nil or root.Parent == nil then
			leaving[entry] = nil
			entry.trove:Destroy()
		else
			leaving[entry] = left - seconds
			entry.drawing:PivotTo(placeOf(entry, root, seconds))
		end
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
