--!strict
-- Characters: puts the characters of World's players where they belong: each on the spawn of
-- its owner's plot, and every part of every character in the collision group of the biomes its
-- player has open (decision D78). No two character groups collide, so players walk through each
-- other; the gate of a biome stops only the groups without that biome. Carts have their own
-- group, which hits no character, no gate, no sleeping beast, no treadmill and no other cart.
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CartsConfig = require(ReplicatedStorage.Shared.Config.Carts)
local Config = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session
type MovementService = Context.MovementService
type BiomeTable = WorldLayout.BiomeTable

-- A character group and the biomes after the first that it walks into.
type CharacterGroup = { read name: string, read open: { string } }

-- The group of a player with only the first biome open; each biome after it adds its name.
local GROUP = "Characters"
local GATE_PREFIX = "Gate"
local CARTS = CartsConfig.CollisionGroup
-- How high above the ground a character is put, so it lands on its feet.
local SPAWN_HEIGHT = 4

local Characters = {}

-- The group of each followed session, from `follow` until the session closes: GROUP until
-- setGroup gives it another. No other module writes it.
local groups: { [Session]: string } = {}

local function groupOf(session: Session): string
	return groups[session] or GROUP
end

-- Returns the collision group of `session`, or nil when World does not follow it (yet or any
-- more).
function Characters.groupOf(session: Session): string?
	return groups[session]
end

-- Puts every part of `character` in `group`.
local function paint(character: Model, group: string)
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") then
			item.CollisionGroup = group
		end
	end
end

local function register(group: string)
	if not PhysicsService:IsCollisionGroupRegistered(group) then
		PhysicsService:RegisterCollisionGroup(group)
	end
end

-- Returns the character group of a player who has open the biomes `open`: Characters plus, in
-- the order of WorldLayout.biomes(biomes), the name of each biome after the first while it is in
-- `open`, up to the first one that is not. The order of `open` does not matter.
function Characters.groupFor(open: { string }, biomes: BiomeTable?): string
	local group = GROUP
	local order = WorldLayout.biomes(biomes)
	for index = 2, #order do
		if not table.find(open, order[index]) then
			break
		end
		group ..= order[index]
	end
	return group
end

-- Returns the collision group of the gate of `biome`.
function Characters.gateGroup(biome: string): string
	return `{GATE_PREFIX}{biome}`
end

-- Every character group of the world `biomes`: one per count of biomes open in order.
local function characterGroups(biomes: BiomeTable?): { CharacterGroup }
	local order = WorldLayout.biomes(biomes)
	local list: { CharacterGroup } = {}
	for count = 1, #order do
		local open = table.move(order, 2, count, 1, {})
		table.insert(list, { name = Characters.groupFor(open, biomes), open = open })
	end
	return list
end

-- Registers the gate of `biome`: it stops every group of `list` that does not walk into `biome`,
-- and no cart.
local function registerGate(biome: string, list: { CharacterGroup })
	local gate = Characters.gateGroup(biome)
	register(gate)
	PhysicsService:CollisionGroupSetCollidable(CARTS, gate, false)
	for _, character in list do
		local passes = table.find(character.open, biome) ~= nil
		PhysicsService:CollisionGroupSetCollidable(gate, character.name, not passes)
	end
end

-- Registers the collision groups of the world `biomes` (Config/Biomes by default): one per
-- character group, none of which collides with another or with itself; the one of the carts,
-- which collides with no character, no gate and no other cart (decisions D31, D77); the one of
-- the sleeping beasts, which a cart caught on until it broke; and one per gate of a biome after
-- the first (decision D78). The one of what stands on a plot also lets the carts through: hitched
-- to a cart caught on their own treadmill, a player could not move until they parked it
-- (R001-T084). Every other pair collides, as by default.
function Characters.registerGroup(biomes: BiomeTable?)
	local list = characterGroups(biomes)
	register(CARTS)
	PhysicsService:CollisionGroupSetCollidable(CARTS, CARTS, false)
	register(Config.BeastGroup)
	PhysicsService:CollisionGroupSetCollidable(CARTS, Config.BeastGroup, false)
	register(Config.FurnitureGroup)
	PhysicsService:CollisionGroupSetCollidable(CARTS, Config.FurnitureGroup, false)
	for _, character in list do
		register(character.name)
		PhysicsService:CollisionGroupSetCollidable(CARTS, character.name, false)
	end
	for _, a in list do
		for _, b in list do
			PhysicsService:CollisionGroupSetCollidable(a.name, b.name, false)
		end
	end
	local order = WorldLayout.biomes(biomes)
	for index = 2, #order do
		registerGate(order[index], list)
	end
end

-- Keeps `group` as the collision group of `session` and puts every part of its current character
-- in it at once; the parts and the characters that come later get it too (follow). A session that
-- is not followed, such as one that closed, is left alone, so nothing keeps it.
function Characters.setGroup(session: Session, group: string)
	if groups[session] == nil then
		return
	end
	groups[session] = group
	local character = session.player.Character
	if character then
		paint(character, group)
	end
end

-- Puts `character` on the spawn of plot `index`: through `movement`, so its watch takes the spawn as
-- the last valid place (decision D57), when it is the current character of `session`; with PivotTo
-- otherwise, such as in a test that boots World without Movement.
function Characters.place(
	index: number,
	character: Model,
	session: Session,
	movement: MovementService?
)
	local spawn = WorldLayout.plot(index).spawn
	local to = CFrame.new(spawn.x, SPAWN_HEIGHT, spawn.z)
	if movement and session.player.Character == character then
		movement.teleport(session, to)
	else
		character:PivotTo(to)
	end
end

-- Follows the characters of `session` until it closes: every part of each one, also the parts
-- that come later, goes into the group of the session, and each new character goes on the plot
-- `plotOf` gives, if any. A new character goes there with PivotTo: Movement's watch has just
-- forgotten where the last one was and grants it RespawnGraceSeconds (D57), so there is nothing
-- to skip.
function Characters.follow(session: Session, plotOf: () -> number?)
	groups[session] = groups[session] or GROUP
	session.trove:Add(function()
		groups[session] = nil
	end)
	-- What watches the current character; cleaned when the next one comes.
	local current = session.trove:Extend()
	local function join(item: Instance)
		if item:IsA("BasePart") then
			item.CollisionGroup = groupOf(session)
		end
	end
	local function adopt(character: Model)
		current:Clean()
		paint(character, groupOf(session))
		current:Connect(character.DescendantAdded, join)
	end
	session.trove:Connect(session.player.CharacterAdded, function(character: Model)
		adopt(character)
		local index = plotOf()
		if index then
			Characters.place(index, character, session, nil)
		end
	end)
	local character = session.player.Character
	if character then
		adopt(character)
	end
end

return Characters
