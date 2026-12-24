--!strict
-- Auras: a low pillar and some specks over the mutated beasts of the pens, so that whoever goes by the
-- plaza sees who has one (spec 007, J4): the rarest ones of each pen, a few in all. None shows in `Low`,
-- where the paint of the beast tells its mutation.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local WorldViews = require(ReplicatedStorage.Shared.Types.WorldViews)
local Ribbons = require(script.Parent.Ribbons)
local Specks = require(script.Parent.Specks)

type PenMutant = WorldViews.PenMutant
-- `drawing` is the beast it is over; nil in the reserve.
type Aura = {
	read stack: Ribbons.Stack,
	read emitters: { ParticleEmitter },
	read mutation: string,
	drawing: Model?,
}

local NAME = "MutantAura"
-- The rarest first.
local RANK: { [string]: number } = { Shadow = 1, Crystal = 2, Golden = 3 }
table.freeze(RANK)
-- The specks come out of a box this big, times the scale of the beast.
local ROOM = Vector3.new(4, 3, 4)

local Auras = {}

local ctx: ClientContext.ClientContext
local parent: Instance? = nil
local detail: Creature.Detail = "High"
local auras: { Aura } = {}
local sinceLook = 0

local function take(mutation: string, folder: Instance): Aura
	for _, aura in auras do
		if aura.drawing == nil and aura.mutation == mutation then
			return aura
		end
	end
	local look = WonderLooks.Auras[mutation]
	local stack = Ribbons.build(NAME, look.Pillar.Ribbons, "pillar")
	stack.spot:SetAttribute("Mutation", mutation)
	local aura: Aura = {
		stack = stack,
		emitters = Specks.fill(stack.spot, look.Specks),
		mutation = mutation,
		drawing = nil,
	}
	stack.spot.Parent = folder
	table.insert(auras, aura)
	return aura
end

local function leave(aura: Aura)
	aura.drawing = nil
	Ribbons.hide(aura.stack)
	Specks.set(aura.emitters, false)
end

-- Those of `mutants` that get an aura, the rarest first and, of these, the nearest to `camera`.
local function chosen(mutants: { PenMutant }, camera: Vector3?): { [Model]: string }
	local far: { [PenMutant]: number } = {}
	for _, mutant in mutants do
		local at = mutant.drawing:GetPivot().Position
		far[mutant] = if camera then (at - camera).Magnitude else 0
	end
	table.sort(mutants, function(a: PenMutant, b: PenMutant): boolean
		local rankA, rankB = RANK[a.mutation] or math.huge, RANK[b.mutation] or math.huge
		return if rankA == rankB then far[a] < far[b] else rankA < rankB
	end)
	local found: { [Model]: string } = {}
	local ofPen: { [number]: number } = {}
	local count = 0
	for _, mutant in mutants do
		local mine = ofPen[mutant.plot] or 0
		local fits = count < WonderLooks.MaxAuras and mine < WonderLooks.MaxPenAuras
		if fits and WonderLooks.Auras[mutant.mutation] then
			found[mutant.drawing] = mutant.mutation
			ofPen[mutant.plot] = mine + 1
			count += 1
		end
	end
	return found
end

-- Gives an aura to each beast that gets one and takes it from the rest.
local function look(folder: Instance, camera: Vector3?)
	local wanted = if detail == "High" then chosen(ctx.PenView.mutants(), camera) else {}
	for _, aura in auras do
		local drawing = aura.drawing
		if drawing and wanted[drawing] == aura.mutation then
			wanted[drawing] = nil
		elseif drawing then
			leave(aura)
		end
	end
	for drawing, mutation in wanted do
		local aura = take(mutation, folder)
		aura.drawing = drawing
		aura.stack.spot.Size = ROOM * drawing:GetScale()
		Specks.set(aura.emitters, true)
	end
end

-- Says where the auras go in the world and who knows of the pens.
function Auras.mount(folder: Instance, context: ClientContext.ClientContext)
	parent, ctx = folder, context
end

-- Moves each aura with its beast, and looks a few times per second at which ones have one.
function Auras.step(seconds: number, camera: Vector3?)
	local folder = parent
	if folder == nil then
		return
	end
	sinceLook += seconds
	if sinceLook >= BeastLook.ViewCheckSeconds then
		sinceLook = 0
		look(folder, camera)
	end
	for _, aura in auras do
		local drawing = aura.drawing
		if drawing then
			local at = drawing:GetPivot().Position
			local up = Vector3.yAxis * WonderLooks.Auras[aura.mutation].Pillar.Height
			Ribbons.draw(aura.stack, at, at + up, 1, detail)
		end
	end
end

-- How much shows from now on.
function Auras.setDetail(wanted: Creature.Detail)
	detail = wanted
	if wanted == "Low" then
		for _, aura in auras do
			leave(aura)
		end
	end
end

return Auras
