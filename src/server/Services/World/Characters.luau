--!strict
-- Characters: puts the characters of World's players where they belong: each on the spawn of
-- its owner's plot, and every part of every character in a collision group that does not collide
-- with itself, so players walk through each other. Carts have their own group, which hits
-- neither characters nor other carts.
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CartsConfig = require(ReplicatedStorage.Shared.Config.Carts)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session
type MovementService = Context.MovementService

local GROUP = "Characters"
local CARTS = CartsConfig.CollisionGroup
-- How high above the ground a character is put, so it lands on its feet.
local SPAWN_HEIGHT = 4

local Characters = {}

local function join(item: Instance)
	if item:IsA("BasePart") then
		item.CollisionGroup = GROUP
	end
end

local function register(group: string)
	if not PhysicsService:IsCollisionGroupRegistered(group) then
		PhysicsService:RegisterCollisionGroup(group)
	end
end

-- Registers the collision group of the characters, which does not collide with itself, and the
-- one of the carts, which collides with neither itself nor the characters (decisions D31, D77).
function Characters.registerGroup()
	register(GROUP)
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
	register(CARTS)
	PhysicsService:CollisionGroupSetCollidable(CARTS, CARTS, false)
	PhysicsService:CollisionGroupSetCollidable(CARTS, GROUP, false)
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
-- that come later, goes into the group, and each new character goes on the plot `plotOf` gives,
-- if any. A new character goes there with PivotTo: Movement's watch has just forgotten where the
-- last one was and grants it RespawnGraceSeconds (D57), so there is nothing to skip.
function Characters.follow(session: Session, plotOf: () -> number?)
	-- What watches the current character; cleaned when the next one comes.
	local current = session.trove:Extend()
	local function adopt(character: Model)
		current:Clean()
		for _, item in character:GetDescendants() do
			join(item)
		end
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
