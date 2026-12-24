--!strict
-- Trails: the short trail of its color behind each mutated beast in somebody's arms or cart, so that all
-- who cross it see what goes home, and the shape of its mutation (Crowns) at the feet of who has it in
-- their arms (spec 007, J4). In `Low` the shape alone is left.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local CrownLooks = require(ReplicatedStorage.Shared.Config.CrownLooks)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Crowns = require(script.Parent.Crowns)
local Ribbons = require(script.Parent.Ribbons)

-- `model` is the beast it goes behind; nil in the reserve. `holder` is what carries it and `offset` where
-- it goes from there. `drop` is how far under `holder` its feet are; nil while its shape does not show.
type Entry = {
	spot: Part,
	trail: Trail,
	crown: Crowns.Crown,
	mutation: string,
	model: Model?,
	holder: BasePart?,
	offset: CFrame,
	drop: number?,
}

local NAME, CART_TAG = "MutantTrail", "Cart"
-- How long the legs of an R6 avatar are: its HipHeight leaves them out.
local R6_LEGS = 2
local HELD = CFrame.new(EffectLooks.HeldOffset)

local Trails = {}

local ctx: ClientContext.ClientContext
local parent: Instance? = nil
local detail: Creature.Detail = "High"
local entries: { Entry } = {}
local sinceLook = 0
local elapsed = 0

-- Whether `model` goes in a cart, and not in the arms of who carries it.
local function inCart(model: Model): boolean
	return model:GetAttribute("CartSlot") ~= nil
end

local function build(mutation: string, folder: Instance): Entry
	local look = WonderLooks.Trails[mutation]
	local spot = Ribbons.spot(NAME)
	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position = Vector3.yAxis * look.Width / 2
	bottom.Position = -top.Position
	top.Parent, bottom.Parent = spot, spot
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = top, bottom
	trail.Color = look.Color
	trail.Lifetime = look.Seconds
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.LightEmission = 0.6
	trail.LightInfluence = 0
	trail.FaceCamera = true
	trail.Enabled = false
	trail.Parent = spot
	spot.Parent = folder
	local entry: Entry = {
		spot = spot,
		trail = trail,
		crown = Crowns.build(mutation, folder),
		mutation = mutation,
		model = nil,
		holder = nil,
		offset = HELD,
		drop = nil,
	}
	table.insert(entries, entry)
	return entry
end

-- One for a beast of `mutation`, in a cart or in somebody's arms: each has its own reserve, so that those in
-- carts leave nobody without the shape at their feet. Nil when there are too many.
local function take(mutation: string, isInCart: boolean, folder: Instance): Entry?
	local busy = 0
	for _, entry in entries do
		if entry.model == nil and entry.mutation == mutation then
			return entry
		end
		local model = entry.model
		busy += if model and inCart(model) == isInCart then 1 else 0
	end
	return if busy < WonderLooks.MaxTrails then build(mutation, folder) else nil
end

local function leave(entry: Entry)
	entry.model, entry.holder, entry.drop = nil, nil, nil
	entry.trail.Enabled = false
	Crowns.hide(entry.crown)
end

-- What holds `model`, which `carrier` carries: the body of their cart with the place of its slot, or their
-- own root.
local function holderOf(model: Model, carrier: number): (BasePart?, CFrame)
	local slot = model:GetAttribute("CartSlot")
	for _, cart in if slot then CollectionService:GetTagged(CART_TAG) else {} do
		local body = cart:FindFirstChild("Body")
		if cart:GetAttribute("OwnerUserId") == carrier and body and body:IsA("BasePart") then
			local seat = body:FindFirstChild(`Slot{slot}`)
			return body, if seat and seat:IsA("Attachment") then seat.CFrame else CFrame.identity
		end
	end
	local rootOf = ctx.deps.rootOf
	return if rootOf then rootOf(carrier) else nil, HELD
end

-- How far under `root` the feet of its avatar are.
local function dropOf(root: BasePart): number
	local character = root.Parent
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid == nil then
		return root.Size.Y / 2
	end
	local legs = if humanoid.RigType == Enum.HumanoidRigType.R6 then R6_LEGS else 0
	return root.Size.Y / 2 + humanoid.HipHeight + legs
end

-- Shows the shape of `entry` under who has its beast in their arms, if they are near `camera`: a cart takes
-- several, and theirs would be one over the other.
local function shoe(entry: Entry, camera: Vector3?)
	local model, holder = entry.model, entry.holder
	local wasShown = entry.drop ~= nil
	entry.drop = nil
	if model and holder and not inCart(model) then
		local far = if camera then (holder.Position - camera).Magnitude else 0
		-- Measured each time: they may come back as another avatar.
		entry.drop = if far < CrownLooks.CarriedStuds then dropOf(holder) else nil
	end
	if entry.drop and not wasShown then
		Crowns.show(entry.crown, CrownLooks.CarriedReach, 0)
	elseif wasShown and not entry.drop then
		Crowns.hide(entry.crown)
	end
end

-- Follows each mutated beast somebody carries and leaves the rest.
local function look(folder: Instance, camera: Vector3?)
	local carried = ctx.BeastView.carried()
	local has: { [Model]: boolean } = {}
	for _, entry in entries do
		local model = entry.model
		if model and carried[model] then
			has[model] = true
			entry.holder, entry.offset = holderOf(model, carried[model])
		elseif model then
			leave(entry)
		end
	end
	for model, carrier in carried do
		local mutation = model:GetAttribute("Mutation")
		if has[model] or type(mutation) ~= "string" or not WonderLooks.Trails[mutation] then
			continue
		end
		local entry = take(mutation, inCart(model), folder)
		local holder, offset = holderOf(model, carrier)
		if entry and holder then
			entry.model, entry.holder, entry.offset = model, holder, offset
			entry.spot.CFrame = holder.CFrame * offset
			-- What it left where it was last is not of this one.
			entry.trail:Clear()
			entry.trail.Enabled = detail == "High"
		end
	end
	for _, entry in entries do
		shoe(entry, camera)
	end
end

-- Says where the trails go in the world and who knows of the beasts.
function Trails.mount(folder: Instance, context: ClientContext.ClientContext)
	parent, ctx = folder, context
end

-- Moves each trail and each shape with its beast, and looks a few times per second at who carries one.
function Trails.step(seconds: number, camera: Vector3?)
	local folder = parent
	if folder == nil then
		return
	end
	sinceLook += seconds
	-- For who wants less motion the shapes neither turn nor float.
	elapsed += if detail == "High" then seconds else 0
	if sinceLook >= BeastLook.ViewCheckSeconds then
		sinceLook = 0
		look(folder, camera)
	end
	for _, entry in entries do
		local holder = entry.holder
		if holder and holder.Parent then
			entry.spot.CFrame = holder.CFrame * entry.offset
			local drop = entry.drop
			if drop then
				entry.crown.ground = holder.Position.Y - drop
				Crowns.place(entry.crown, holder.Position, elapsed)
			end
		end
	end
end

-- How much shows from now on.
function Trails.setDetail(wanted: Creature.Detail)
	detail = wanted
	for _, entry in entries do
		entry.trail.Enabled = wanted == "High" and entry.model ~= nil
	end
end

return Trails
