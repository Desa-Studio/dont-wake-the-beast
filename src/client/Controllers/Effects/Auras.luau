--!strict
-- Auras: a low pillar and some specks over the mutated beasts of the pens, so that whoever goes by the
-- plaza sees who has one, and a shape of its own at its feet (Crowns), which tells the mutation without its
-- color (spec 007, J4): the rarest ones of each pen, a few in all. In `Low` the shape alone is left.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local CrownLooks = require(ReplicatedStorage.Shared.Config.CrownLooks)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local WorldViews = require(ReplicatedStorage.Shared.Types.WorldViews)
local Crowns = require(script.Parent.Crowns)
local Ribbons = require(script.Parent.Ribbons)
local Specks = require(script.Parent.Specks)

type PenMutant = WorldViews.PenMutant
-- `drawing` is the beast it is over; nil in the reserve.
type Aura = {
	read stack: Ribbons.Stack,
	read emitters: { ParticleEmitter },
	read crown: Crowns.Crown,
	read mutation: string,
	drawing: Model?,
	-- The scale of the drawing it was fitted to, and where it was drawn last; nil when it has to be drawn.
	scale: number,
	drawn: Vector3?,
}

local NAME = "MutantAura"
-- The rarest first.
local RANK: { [string]: number } = { Shadow = 1, Crystal = 2, Golden = 3 }
table.freeze(RANK)
-- The specks come out of a box this big, times the scale of the beast.
local ROOM = Vector3.new(4, 3, 4)
-- The ground of the pens: the feet of some drawings go a little under it.
local GROUND = 0
-- One of every so many shapes turns in each frame: they turn slowly, and it takes a write each.
local TURNS = 3

local Auras = {}

local ctx: ClientContext.ClientContext
local parent: Instance? = nil
local detail: Creature.Detail = "High"
local auras: { Aura } = {}
local sinceLook = 0
local elapsed = 0
local turn = 0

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
		crown = Crowns.build(mutation, folder),
		mutation = mutation,
		drawing = nil,
		scale = 0,
		drawn = nil,
	}
	stack.spot.Parent = folder
	table.insert(auras, aura)
	return aura
end

-- Leaves the shape of `aura` alone.
local function dim(aura: Aura)
	aura.drawn = nil
	Ribbons.hide(aura.stack)
	Specks.set(aura.emitters, false)
end

local function leave(aura: Aura)
	aura.drawing = nil
	dim(aura)
	Crowns.hide(aura.crown)
end

-- Makes `aura` as big as its `drawing`, which is smaller in a full pen.
local function fit(aura: Aura, drawing: Model)
	local scale = drawing:GetScale()
	if aura.scale == scale then
		return
	end
	aura.scale, aura.drawn = scale, nil
	aura.stack.spot.Size = ROOM * scale
	local box = ctx.BeastView.boxOf(drawing)
	local size = box.high - box.low
	Crowns.show(aura.crown, math.max(size.X, size.Z) / 2, GROUND)
end

-- One that may get an aura: the lower its `worth`, the sooner it does.
type Runner = { read mutant: PenMutant, read worth: number }

local function isBefore(a: Runner, b: Runner): boolean
	return a.worth < b.worth
end

-- Puts `runner` in `best`, the first ones of its pen, if it is one of them.
local function compete(best: { Runner }, runner: Runner)
	local at = #best + 1
	while at > 1 and runner.worth < best[at - 1].worth do
		at -= 1
	end
	if at <= WonderLooks.MaxPenAuras then
		table.insert(best, at, runner)
		best[WonderLooks.MaxPenAuras + 1] = nil
	end
end

-- Those of `mutants` near enough that get an aura: the rarest of each pen and, of these, the rarest and the
-- nearest to `camera`. Only the few of each pen are put in order: a full server has 240 beasts.
local function chosen(mutants: { PenMutant }, camera: Vector3?): { [Model]: string }
	local pens: { [number]: { Runner } } = {}
	for _, mutant in mutants do
		local rank = RANK[mutant.mutation]
		local far = if camera then (mutant.drawing:GetPivot().Position - camera).Magnitude else 0
		if rank and WonderLooks.Auras[mutant.mutation] and far < CrownLooks.PenStuds then
			local best = pens[mutant.plot] or {}
			pens[mutant.plot] = best
			-- No distance is worth more than being rarer.
			compete(best, { mutant = mutant, worth = rank * CrownLooks.PenStuds + far })
		end
	end
	local all: { Runner } = {}
	for _, best in pens do
		table.move(best, 1, #best, #all + 1, all)
	end
	table.sort(all, isBefore)
	local found: { [Model]: string } = {}
	for index = 1, math.min(#all, WonderLooks.MaxAuras) do
		found[all[index].mutant.drawing] = all[index].mutant.mutation
	end
	return found
end

-- Gives an aura to each beast that gets one and takes it from the rest.
local function look(folder: Instance, camera: Vector3?)
	local wanted = chosen(ctx.PenView.mutants(), camera)
	for _, aura in auras do
		local drawing = aura.drawing
		if drawing and wanted[drawing] == aura.mutation then
			wanted[drawing] = nil
			fit(aura, drawing)
		elseif drawing then
			leave(aura)
		end
	end
	for drawing, mutation in wanted do
		local aura = take(mutation, folder)
		aura.drawing, aura.scale = drawing, 0
		fit(aura, drawing)
		Specks.set(aura.emitters, detail == "High")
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
	-- For who wants less motion they neither turn nor float.
	elapsed += if detail == "High" then seconds else 0
	if sinceLook >= BeastLook.ViewCheckSeconds then
		sinceLook = 0
		look(folder, camera)
	end
	turn = (turn + 1) % TURNS
	for index, aura in auras do
		local drawing = aura.drawing
		if drawing then
			local at = drawing:GetPivot().Position
			local hasMoved = aura.drawn ~= at
			-- The beasts of a pen stand still most of the time: then a shape turns when it is its turn.
			if hasMoved or detail == "High" and index % TURNS == turn then
				Crowns.place(aura.crown, at, elapsed)
			end
			if hasMoved and detail == "High" then
				local up = Vector3.yAxis * WonderLooks.Auras[aura.mutation].Pillar.Height
				Ribbons.draw(aura.stack, at, at + up, 1, detail)
			end
			aura.drawn = at
		end
	end
end

-- How much shows from now on.
function Auras.setDetail(wanted: Creature.Detail)
	detail = wanted
	for _, aura in auras do
		if wanted == "Low" then
			dim(aura)
		elseif aura.drawing then
			aura.drawn = nil
			Specks.set(aura.emitters, true)
		end
	end
end

return Auras
