--!strict
-- Gleams: the specks of its color over each mutated beast that sleeps near the camera, and the burst when
-- somebody gets one, whoever it is (spec 007, J4). It is how a Golden is found, which the server tells
-- nobody of. None shows in `Low`, where the paint of the beast tells its mutation.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Ribbons = require(script.Parent.Ribbons)
local Specks = require(script.Parent.Specks)

type NearBeast = ClientContext.NearBeast
-- `id` is the beast it is over; nil in the reserve.
type Gleam = { spot: Part, emitters: { ParticleEmitter }, mutation: string, id: string? }
-- A mutated beast that slept near at the last look.
type Seen = { mutation: string, at: Vector3 }

local NAME = "Gleam"
-- How much wider than its body the box the specks come out of is.
local ROOM = Vector3.new(1.6, 1.3, 1.4)

local Gleams = {}

local ctx: ClientContext.ClientContext
local parent: Instance? = nil
local detail: Creature.Detail = "High"
local gleams: { Gleam } = {}
local seen: { [string]: Seen } = {}
local sinceLook = 0

local function take(mutation: string, folder: Instance): Gleam
	for _, gleam in gleams do
		if gleam.id == nil and gleam.mutation == mutation then
			return gleam
		end
	end
	local spot = Ribbons.spot(NAME)
	local gleam: Gleam = {
		spot = spot,
		emitters = Specks.fill(spot, WonderLooks.Gleams[mutation]),
		mutation = mutation,
		id = nil,
	}
	spot.Parent = folder
	table.insert(gleams, gleam)
	return gleam
end

local function leave(gleam: Gleam)
	gleam.id = nil
	Specks.set(gleam.emitters, false)
end

-- The mutated beasts that sleep near `camera`, the nearest first and MaxGleams at most.
local function nearest(camera: Vector3?): { NearBeast }
	local found: { NearBeast } = {}
	for _, beast in ctx.BeastView.sleepingNear(WonderLooks.GleamStuds) do
		if beast.mutation and WonderLooks.Gleams[beast.mutation] then
			table.insert(found, beast)
		end
	end
	if #found > WonderLooks.MaxGleams and camera then
		table.sort(found, function(a: NearBeast, b: NearBeast): boolean
			return (a.position - camera).Magnitude < (b.position - camera).Magnitude
		end)
		for index = #found, WonderLooks.MaxGleams + 1, -1 do
			found[index] = nil
		end
	end
	return found
end

-- Gives a gleam to each of `beasts` that has none and takes it from the rest.
local function match(beasts: { NearBeast }, folder: Instance)
	local wanted: { [string]: NearBeast } = {}
	for _, beast in beasts do
		wanted[beast.id] = beast
	end
	for _, gleam in gleams do
		local beast = if gleam.id then wanted[gleam.id] else nil
		if beast and beast.mutation == gleam.mutation then
			wanted[beast.id] = nil
		elseif gleam.id then
			leave(gleam)
		end
	end
	for id, beast in wanted do
		local gleam = take(beast.mutation :: string, folder)
		gleam.id = id
		gleam.spot.Size = beast.body.Size * ROOM
		gleam.spot.CFrame = beast.body.CFrame
		Specks.set(gleam.emitters, true)
	end
end

-- Says where the gleams go in the world and who knows of the beasts.
function Gleams.mount(folder: Instance, context: ClientContext.ClientContext)
	parent, ctx = folder, context
end

-- Looks a few times per second at which beasts gleam. `caught` is told of each one that somebody got since
-- the last look: its mutation and where it slept.
function Gleams.step(
	seconds: number,
	camera: Vector3?,
	caught: (mutation: string, at: CFrame) -> ()
)
	sinceLook += seconds
	local folder = parent
	if folder == nil or sinceLook < BeastLook.ViewCheckSeconds then
		return
	end
	sinceLook = 0
	local beasts = nearest(camera)
	local before = seen
	seen = {}
	for _, beast in beasts do
		seen[beast.id] = { mutation = beast.mutation :: string, at = beast.position }
		before[beast.id] = nil
	end
	for id, beast in before do
		if ctx.BeastView.stateOf(id) == "Carried" then
			caught(beast.mutation, CFrame.new(beast.at))
		end
	end
	match(if detail == "High" then beasts else {}, folder)
end

-- How much shows from now on.
function Gleams.setDetail(wanted: Creature.Detail)
	detail = wanted
	if wanted == "Low" then
		for _, gleam in gleams do
			leave(gleam)
		end
	end
end

return Gleams
