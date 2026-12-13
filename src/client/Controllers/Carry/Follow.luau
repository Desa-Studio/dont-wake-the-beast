--!strict
-- Follow: draws every carried beast in its carrier's arms, on every client, and makes a restless
-- one writhe there. Carry owns it and calls `check` a few times per second and `step` every
-- frame. What a frame needs is kept on the beast's entry: the carrier's root, found again only
-- when it goes, and the attributes, refreshed when the server changes them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext

-- A carried beast this client draws, whose arms it is in and how it moves there.
type Held = {
	drawing: Model,
	carrier: number,
	root: BasePart?,
	restless: boolean,
	-- How far its writhe has gone, in radians of the wobble.
	phase: number,
	trove: Packages.Trove,
}

local CARRY_OFFSET = CFrame.new(BeastLook.CarryOffset)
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

-- Reads again what the server shows of `model`, and drops it once it is not in those arms.
local function refresh(model: Model, entry: Held)
	local carried = model:GetAttribute("State") == "Carried"
	if not carried or model:GetAttribute("Carrier") ~= entry.carrier then
		drop(model)
		return
	end
	entry.restless = model:GetAttribute("Mood") == "Restless"
	if not entry.restless then
		entry.phase = 0
	end
end

-- The text attribute `name` of `model`, or nil when it has none.
local function textAttribute(model: Model, name: string): string?
	local value = model:GetAttribute(name)
	return if type(value) == "string" then value else nil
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
		restless = false,
		phase = 0,
		trove = trove,
	}
	held[model] = entry
	local function onChange()
		refresh(model, entry)
	end
	for _, name in { "State", "Carrier", "Mood" } do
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
		local root = if held[model] == nil then rootOf(carrier) else nil
		if root then
			pickUp(model, carrier, root, worldRoot)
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
		local chest = root.CFrame * CARRY_OFFSET
		if entry.restless then
			entry.phase += seconds * BeastLook.WritheSpeed
			chest *= CFrame.Angles(0, 0, WRITHE * math.sin(entry.phase))
		end
		entry.drawing:PivotTo(chest)
	end
end

return Follow
