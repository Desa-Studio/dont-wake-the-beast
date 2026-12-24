--!strict
-- Pillars: the light over each rare beast that sleeps somewhere, seen from the plaza and from any biome
-- until somebody gets it, and the thread that marks where a star is about to fall (spec 007, J4). The
-- server says where, so it stands also over a beast whose model never came to this client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Wonder = require(ReplicatedStorage.Shared.Types.Wonder)
local Ribbons = require(script.Parent.Ribbons)

type Kind = Wonder.Kind | "Star"
-- What a pillar stands for.
type Place = { read kind: Kind, read x: number, read z: number }

type Pillar = {
	read kind: Kind,
	read stack: Ribbons.Stack,
	-- Whom it stands for; nil while it closes and in the reserve.
	id: string?,
	at: Vector3,
	-- How long it has been open, or below 0 until it opens; how much it has left to close, or 0.
	open: number,
	closing: number,
}

local NAME = "Pillar"
local MARK = "star"
-- How long the light takes to come, before it settles.
local RISE_SECONDS = 0.08
-- Who gets one when there are too many, and more studs than any two beasts are apart.
local RANK: { [Wonder.Kind]: number } = { Shadow = 1, Legendary = 2, Crystal = 3, Golden = 4 }
table.freeze(RANK)
local RANK_STUDS = 1e5

local Pillars = {}

local ctx: ClientContext.ClientContext
local parent: Instance? = nil
local detail: Creature.Detail = "High"
local pillars: { Pillar } = {}
-- When the pillar of each beast that a bolt brings may open, on the clock of `elapsed`.
local held: { [string]: number } = {}
local elapsed = 0
local sinceLook = math.huge

-- The pillar of `id`, or nil.
local function find(id: string): Pillar?
	for _, pillar in pillars do
		if pillar.id == id then
			return pillar
		end
	end
	return nil
end

-- A pillar of `kind` from the reserve, or a new one.
local function take(kind: Kind, folder: Instance): Pillar
	for _, pillar in pillars do
		if pillar.kind == kind and pillar.id == nil and pillar.closing <= 0 then
			return pillar
		end
	end
	local stack = Ribbons.build(NAME, WonderLooks.Pillars[kind].Ribbons, "pillar")
	stack.spot.Parent = folder
	local pillar: Pillar = {
		kind = kind,
		stack = stack,
		id = nil,
		at = Vector3.zero,
		open = 0,
		closing = 0,
	}
	table.insert(pillars, pillar)
	return pillar
end

-- What wants a pillar now, by id: the new ones, the rarest and the nearest ones to `camera`, in that order,
-- and the star on its way.
local function wanted(camera: Vector3?): { [string]: Place }
	local all = table.clone(ctx.WonderControls.all())
	if #all > WonderLooks.MaxPillars and camera then
		local serverTime = ctx.deps.serverTime
		local newSince = if serverTime then serverTime() - WonderLooks.NewSeconds else math.huge
		local order: { [Wonder.WonderView]: number } = {}
		for _, view in all do
			local rank = if view.at > newSince then 0 else RANK[view.kind]
			order[view] = rank * RANK_STUDS + (Vector3.new(view.x, 0, view.z) - camera).Magnitude
		end
		table.sort(all, function(a: Wonder.WonderView, b: Wonder.WonderView): boolean
			return order[a] < order[b]
		end)
	end
	local places: { [string]: Place } = {}
	for index = 1, math.min(#all, WonderLooks.MaxPillars) do
		places[all[index].id] = all[index]
	end
	local star = ctx.WonderControls.star()
	if star and star.kind == nil then
		places[MARK] = { kind = "Star", x = star.x, z = star.z }
	end
	return places
end

-- Opens a pillar for each new place and closes those whose place is gone.
local function look(folder: Instance, camera: Vector3?)
	local places = wanted(camera)
	for id, opensAt in held do
		held[id] = if elapsed < opensAt then opensAt else nil
	end
	for _, pillar in pillars do
		local place = if pillar.id then places[pillar.id] else nil
		if place then
			pillar.at = Vector3.new(place.x, 0, place.z)
		elseif pillar.id then
			pillar.id, pillar.closing = nil, WonderLooks.CloseSeconds
		end
	end
	for id, place in places do
		if find(id) == nil and held[id] == nil then
			local pillar = take(place.kind, folder)
			pillar.id, pillar.open, pillar.closing = id, 0, 0
			pillar.at = Vector3.new(place.x, 0, place.z)
		end
	end
end

-- How many times its width `pillar` is now: it comes at once and wide, settles and breathes, and closes
-- into a thread.
local function widthOf(pillar: Pillar): number
	if pillar.id == nil then
		local left = pillar.closing / WonderLooks.CloseSeconds
		return left * left
	end
	local open = pillar.open
	local settle = 1 - math.min(open / WonderLooks.OpenSeconds, 1)
	local wide = 1 + (WonderLooks.Overshoot - 1) * settle * settle
	local breath = 1 + WonderLooks.Breath * math.sin(open * WonderLooks.BreathSpeed)
	return math.min(open / RISE_SECONDS, 1) * wide * breath
end

local function draw(pillar: Pillar, camera: Vector3?)
	local distance = if camera then (pillar.at - camera).Magnitude else 0
	local lift = WonderLooks.ClearLift * math.max(1 - distance / WonderLooks.ClearStuds, 0)
	local at, scale = Ribbons.seen(pillar.at, camera)
	local up = Vector3.yAxis * scale
	Ribbons.draw(
		pillar.stack,
		at + up * lift,
		at + up * WonderLooks.Pillars[pillar.kind].Height,
		widthOf(pillar) * Ribbons.growth(distance) * scale,
		detail
	)
end

-- Says where the pillars go in the world and who knows where the beasts are.
function Pillars.mount(folder: Instance, context: ClientContext.ClientContext)
	parent, ctx = folder, context
end

-- Has the pillar of the beast `id` wait `seconds` before it opens: a bolt brings it.
function Pillars.hold(id: string, seconds: number)
	held[id] = elapsed + seconds
	local pillar = find(id)
	if pillar then
		pillar.id, pillar.closing = nil, 0
		Ribbons.hide(pillar.stack)
	end
end

-- Moves the pillars on by `seconds`, as `camera` sees them.
function Pillars.step(seconds: number, camera: Vector3?)
	local folder = parent
	if folder == nil then
		return
	end
	elapsed += seconds
	sinceLook += seconds
	if sinceLook >= BeastLook.ViewCheckSeconds or next(held) ~= nil then
		sinceLook = 0
		look(folder, camera)
	end
	for _, pillar in pillars do
		if pillar.id then
			pillar.open += seconds
			draw(pillar, camera)
		elseif pillar.closing > 0 then
			pillar.closing -= seconds
			if pillar.closing > 0 then
				draw(pillar, camera)
			else
				Ribbons.hide(pillar.stack)
			end
		end
	end
end

-- How much shows from now on: `Low` keeps the brightest bands.
function Pillars.setDetail(level: Creature.Detail)
	detail = level
end

return Pillars
