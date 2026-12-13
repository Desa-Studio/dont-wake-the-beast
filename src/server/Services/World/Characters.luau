--!strict
-- Characters: puts the characters of World's players where they belong: each on the spawn of
-- its owner's plot, and every part of every character in a collision group that does not collide
-- with itself, so players walk through each other.
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

local GROUP = "Characters"
-- How high above the ground a character is put, so it lands on its feet.
local SPAWN_HEIGHT = 4

local Characters = {}

local function join(item: Instance)
	if item:IsA("BasePart") then
		item.CollisionGroup = GROUP
	end
end

-- Registers the collision group of the characters, which does not collide with itself.
function Characters.registerGroup()
	if not PhysicsService:IsCollisionGroupRegistered(GROUP) then
		PhysicsService:RegisterCollisionGroup(GROUP)
	end
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
end

-- Puts `character` on the spawn of plot `index`.
function Characters.place(index: number, character: Model)
	local spawn = WorldLayout.plot(index).spawn
	character:PivotTo(CFrame.new(spawn.x, SPAWN_HEIGHT, spawn.z))
end

-- Follows the characters of `session` until it closes: every part of each one, also the parts
-- that come later, goes into the group, and each new character goes on the plot `plotOf` gives,
-- if any.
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
			Characters.place(index, character)
		end
	end)
	local character = session.player.Character
	if character then
		adopt(character)
	end
end

return Characters
