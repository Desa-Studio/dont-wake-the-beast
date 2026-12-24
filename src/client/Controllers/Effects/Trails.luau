--!strict
-- Trails: the short trail of its color behind each mutated beast in somebody's arms or cart, so that all
-- who cross it see what goes home (spec 007, J4). None shows in `Low`.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Ribbons = require(script.Parent.Ribbons)

-- `model` is the beast it goes behind; nil in the reserve. `holder` is what carries it and `offset` where
-- it goes from there.
type Entry = {
	spot: Part,
	trail: Trail,
	mutation: string,
	model: Model?,
	holder: BasePart?,
	offset: CFrame,
}

local NAME, CART_TAG = "MutantTrail", "Cart"
local HELD = CFrame.new(EffectLooks.HeldOffset)

local Trails = {}

local ctx: ClientContext.ClientContext
local parent: Instance? = nil
local detail: Creature.Detail = "High"
local entries: { Entry } = {}
local sinceLook = 0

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
		mutation = mutation,
		model = nil,
		holder = nil,
		offset = HELD,
	}
	table.insert(entries, entry)
	return entry
end

local function take(mutation: string, folder: Instance): Entry?
	local busy = 0
	for _, entry in entries do
		if entry.model == nil and entry.mutation == mutation then
			return entry
		end
		busy += if entry.model then 1 else 0
	end
	return if busy < WonderLooks.MaxTrails then build(mutation, folder) else nil
end

local function leave(entry: Entry)
	entry.model, entry.holder = nil, nil
	entry.trail.Enabled = false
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

-- Gives a trail to each mutated beast somebody carries and takes it from the rest.
local function look(folder: Instance)
	local carried = if detail == "High" then ctx.BeastView.carried() else {}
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
		local entry = take(mutation, folder)
		local holder, offset = holderOf(model, carrier)
		if entry and holder then
			entry.model, entry.holder, entry.offset = model, holder, offset
			entry.spot.CFrame = holder.CFrame * offset
			-- What it left where it was last is not of this one.
			entry.trail:Clear()
			entry.trail.Enabled = true
		end
	end
end

-- Says where the trails go in the world and who knows of the beasts.
function Trails.mount(folder: Instance, context: ClientContext.ClientContext)
	parent, ctx = folder, context
end

-- Moves each trail with its beast, and looks a few times per second at who carries one.
function Trails.step(seconds: number)
	local folder = parent
	if folder == nil then
		return
	end
	sinceLook += seconds
	if sinceLook >= BeastLook.ViewCheckSeconds then
		sinceLook = 0
		look(folder)
	end
	for _, entry in entries do
		local holder = entry.holder
		if holder and holder.Parent then
			entry.spot.CFrame = holder.CFrame * entry.offset
		end
	end
end

-- How much shows from now on.
function Trails.setDetail(wanted: Creature.Detail)
	detail = wanted
	if wanted == "Low" then
		for _, entry in entries do
			leave(entry)
		end
	end
end

return Trails
