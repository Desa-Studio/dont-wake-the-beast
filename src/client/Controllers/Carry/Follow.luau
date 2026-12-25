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
local Seats = require(script.Parent.Seats)
local Shrink = require(script.Parent.Shrink)

type ClientContext = ClientContext.ClientContext

-- A carried beast this client draws, whose arms it is in and how it moves there.
type Held = {
	read model: Model,
	drawing: Model,
	read id: string?,
	read species: string?,
	-- The mood the server shows.
	mood: string?,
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
	-- Where that pivot was last put, and the seconds since it was last worked out.
	place: CFrame?,
	waited: number,
	restless: boolean,
	-- Whether it is up, which only happens in a cart.
	awake: boolean,
	-- Whether it is drawn with blocks: those have no clip to stir with.
	blocks: boolean,
	-- How far its writhe has gone, in radians of the wobble.
	phase: number,
	trove: Packages.Trove,
}

-- When, of the time it takes to put a beast down, it is on the ground.
local DOWN_SHARE = 0.6
local WRITHE = math.rad(BeastLook.WritheDegrees)

local Follow = {}

local ctx: ClientContext
local held: { [Model]: Held } = {}
-- The beasts on their way from the arms to the ground, delivered, and for how much longer.
local leaving: { [Held]: number } = {}
-- The drawings that move in a frame and where to: the step fills them again every frame.
local moved: { Model }, places: { CFrame } = {}, {}
local oddFrame = false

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
	local seat, drawing = Seats.find(entry.carrier, entry.slot), entry.drawing
	-- It moves in the next frame, however far it is: its size changes here.
	entry.seat, entry.place = seat, nil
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
				entry.lying = ctx.BeastView.boxOf(drawing)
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
local function clipFor(mood: string?, inCart: boolean): string
	if mood == "Awake" and inCart then
		return "Awake"
	end
	return if mood == "Restless" or mood == "Awake" then "Stir" else "Sleep"
end

-- The text attribute `name` of `model`, or nil when it has none.
local function textAttribute(model: Model, name: string): string?
	local value = model:GetAttribute(name)
	return if type(value) == "string" then value else nil
end

-- Reads again what the server shows of `model`, and drops it once it is not in those arms.
local function refresh(model: Model, entry: Held)
	local mood = textAttribute(model, "Mood")
	entry.mood = mood
	local carried = model:GetAttribute("State") == "Carried"
	if not carried or model:GetAttribute("Carrier") ~= entry.carrier then
		drop(model)
		return
	end
	entry.restless = mood == "Restless"
	local slot = Seats.slotOf(model)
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

-- Follows what the server shows of `model`, for as long as `entry` is drawn.
local function watch(model: Model, entry: Held)
	local function onChange()
		refresh(model, entry)
	end
	for _, name in { "State", "Carrier", "Mood", "CartSlot" } do
		entry.trove:Connect(model:GetAttributeChangedSignal(name), onChange)
	end
	entry.trove:Connect(model.AncestryChanged, function()
		if not model:IsDescendantOf(game) then
			drop(model)
		end
	end)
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
		whole = true,
	}))
	local lying = ctx.BeastView.boxOf(drawing)
	-- A creature turns about a part nobody sees; a drawing of blocks, about its body.
	local pivot = drawing.PrimaryPart
	local entry: Held = {
		model = model,
		drawing = drawing,
		id = textAttribute(model, "BeastId"),
		species = species,
		mood = nil,
		scale = drawing:GetScale(),
		largest = SizeRules.largest(species) / drawing:GetScale(),
		lying = lying,
		standing = ctx.BeastView.standingBox(drawing),
		carrier = carrier,
		root = root,
		slot = Seats.slotOf(model),
		seat = nil,
		hold = HoldRules.pose(lying.high - lying.low),
		rest = CFrame.identity,
		whole = drawing:GetScale(),
		place = nil,
		waited = 0,
		restless = false,
		awake = false,
		blocks = pivot ~= nil and pivot.Transparency < 1,
		phase = 0,
		trove = trove,
	}
	held[model] = entry
	watch(model, entry)
	settle(entry)
	Shrink.start(drawing, (ctx.BeastView.takeColossus(model) or 0) / entry.whole)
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
		elseif entry and entry.slot and Seats.bodyOf(entry.seat) == nil then
			settle(entry)
		end
	end
end

-- Where the pivot of the drawing of `entry` goes now, `seconds` after the last frame: on its seat, or
-- against the chest of the carrier, whose root is `root`.
local function placeOf(entry: Held, root: BasePart, seconds: number): CFrame
	local seat = entry.seat
	local body = Seats.bodyOf(seat)
	local unrest = ctx.BeastView.unrest(entry, seconds)
	if seat and body then
		return body.CFrame * seat.CFrame * unrest * entry.rest
	end
	local chest = root.CFrame * ctx.Poses.swayOf(entry.carrier) * entry.hold.beast
	if entry.restless and entry.blocks then
		entry.phase += seconds * BeastLook.WritheSpeed
		chest *= CFrame.Angles(0, 0, WRITHE * math.sin(entry.phase))
	end
	return chest * unrest * entry.rest
end

-- Whether `entry` moves in this frame for a player who looks from `camera`: a calm one that somebody else
-- carries far away, in one of every two, the same for all those of a cart.
local function isDue(entry: Held, camera: Vector3?): boolean
	local place = entry.place
	if place == nil or camera == nil or entry.carrier == ctx.deps.userId then
		return true
	end
	return entry.restless
		or entry.mood == "Awake"
		or (place.Position - camera).Magnitude <= BeastLook.CarryEveryFrameStuds
		or (entry.carrier % 2 == 1) == oddFrame
end

-- Moves every carried beast with its carrier or its cart, and drops it once its carrier has no
-- character.
function Follow.step(seconds: number)
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	oddFrame = not oddFrame
	for model, entry in held do
		local root = rootFor(entry)
		if root == nil then
			drop(model)
			continue
		end
		entry.waited += seconds
		if not isDue(entry, camera) then
			continue
		end
		local waited = entry.waited
		entry.waited = 0
		-- One whose carrier stands still stays: moving is what costs.
		local grown = Shrink.step(entry.drawing, entry.whole, waited) - 1
		local place = placeOf(entry, root, waited) * CFrame.new(entry.rest.Position * grown)
		if place ~= entry.place then
			entry.place = place
			table.insert(moved, entry.drawing)
			table.insert(places, place)
		end
	end
	for entry, left in leaving do
		local root = entry.root
		if left <= 0 or root == nil or root.Parent == nil then
			leaving[entry] = nil
			entry.trove:Destroy()
		else
			leaving[entry] = left - seconds
			table.insert(moved, entry.drawing)
			table.insert(places, placeOf(entry, root, seconds))
		end
	end
	if #moved > 0 then
		ctx.BeastView.placeDrawings(moved, places)
		table.clear(moved)
		table.clear(places)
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
