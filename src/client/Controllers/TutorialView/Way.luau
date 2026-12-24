--!strict
-- Way: the way of the local player to the target of the tutorial, round what is solid, the beasts that
-- sleep in between included (Rules/PathRules). Looking for a way is the dear part: it keeps the one it
-- found while the player follows it, and looks again only for another target or for who strays.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local PathRules = require(ReplicatedStorage.Shared.Rules.PathRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type Point = WorldLayout.Point
type Zone = WorldLayout.Zone
type Block = PathRules.Block

local BIOME_TAG = "Biome"
local ROCK_NAME = "Rock"
-- How often it looks at what sleeps in between, and at whether the player still follows the way.
local LOOK_SECONDS = 1
local STEP_SECONDS = 0.1
-- How far from the camera a sleeping beast counts.
local BEAST_REACH = 200
-- How much longer than a look ago the way of who does not follow it is.
local ASTRAY = 2

export type Handle = {
	-- The way from `here` to `goal`, `seconds` after the last time.
	read to: (here: Point, goal: Point, seconds: number) -> { Point },
}

-- `still` is what does not move until the target does, the map and the rocks; `blocks`, that and the
-- beasts. `longest` is how long the way may be at the next look for who follows it. `isLost` is whether
-- there was no way and it is only the straight line: until the next look there is no use in trying again.
type State = {
	still: { Block },
	blocks: { Block },
	way: { Point },
	untilLook: number,
	untilStep: number,
	longest: number,
	isLost: boolean,
}

local Way = {}

local function zoneOf(part: BasePart): Zone
	return {
		center = { x = part.Position.X, z = part.Position.Z },
		size = { x = part.Size.X, z = part.Size.Z },
	}
end

-- The rocks of every biome, which the seed of the server lays.
local function rocks(): { Zone }
	local zones: { Zone } = {}
	for _, biome in CollectionService:GetTagged(BIOME_TAG) do
		for _, part in biome:GetChildren() do
			if part.Name == ROCK_NAME and part:IsA("BasePart") then
				table.insert(zones, zoneOf(part))
			end
		end
	end
	return zones
end

-- What `zones` block to the way of a character.
local function blocksOf(zones: { Zone }): { Block }
	return PathRules.blocks(zones, Config.WayRoom)
end

-- Sees again what sleeps near the camera, over the map and the rocks.
local function look(state: State, ctx: ClientContext.ClientContext)
	local zones: { Zone } = {}
	for _, beast in ctx.BeastView.sleepingNear(BEAST_REACH) do
		table.insert(zones, zoneOf(beast.body))
	end
	state.blocks = table.move(state.still, 1, #state.still, #zones + 1, blocksOf(zones))
	state.untilLook = LOOK_SECONDS
end

-- Whether what is seen now, a look later, asks for another way.
local function isStale(state: State): boolean
	local length = PathRules.lengthOf(state.way)
	local isAstray = length > state.longest
	state.longest = length + ASTRAY
	return isAstray or not PathRules.isOpen(state.way, state.blocks)
end

local function plan(state: State, here: Point, goal: Point)
	state.way = PathRules.around(here, goal, state.blocks)
	state.longest = PathRules.lengthOf(state.way) + ASTRAY
	state.isLost = not PathRules.isOpen(state.way, state.blocks)
end

-- Goes on along the way, or looks for another one if the player left it or it is not good any more.
local function step(state: State, here: Point, goal: Point, ctx: ClientContext.ClientContext)
	local left = PathRules.follow(state.way, here, state.blocks)
	state.way = left or state.way
	local isTime = state.untilLook <= 0
	if isTime then
		look(state, ctx)
	end
	if (left == nil and not state.isLost) or (isTime and isStale(state)) then
		plan(state, here, goal)
	end
end

-- Makes the way of the local player of `ctx`.
function Way.new(ctx: ClientContext.ClientContext): Handle
	local fixed = blocksOf(PathRules.fixed())
	local state: State = {
		still = fixed,
		blocks = fixed,
		way = {},
		untilLook = 0,
		untilStep = 0,
		longest = math.huge,
		isLost = false,
	}
	local target: Point? = nil
	return table.freeze({
		to = function(here: Point, goal: Point, seconds: number): { Point }
			state.untilLook -= seconds
			state.untilStep -= seconds
			if target == nil or target.x ~= goal.x or target.z ~= goal.z then
				target = goal
				local laid = blocksOf(rocks())
				state.still = table.move(fixed, 1, #fixed, #laid + 1, laid)
				look(state, ctx)
				plan(state, here, goal)
			elseif state.untilStep <= 0 then
				state.untilStep = STEP_SECONDS
				step(state, here, goal, ctx)
			end
			state.way[1] = here
			return state.way
		end,
	})
end

return Way
