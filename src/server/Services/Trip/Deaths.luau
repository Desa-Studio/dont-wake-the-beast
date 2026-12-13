--!strict
-- Deaths: tells Trip when the character of a player dies, for each character the player has.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type Session = Context.Session

-- How long a new character may take to get its Humanoid before its death is left unwatched.
local HUMANOID_WAIT_SECONDS = 5

local Deaths = {}

-- Calls `died` when the Humanoid of `character` dies.
local function watchHumanoid(
	session: Session,
	character: Model,
	trove: Packages.Trove,
	died: (session: Session) -> ()
)
	local humanoid = character:WaitForChild("Humanoid", HUMANOID_WAIT_SECONDS)
	if humanoid and humanoid:IsA("Humanoid") then
		trove:Connect(humanoid.Died, function()
			died(session)
		end)
	end
end

-- Calls `died` each time a character of `session` dies, until the session closes.
function Deaths.watch(session: Session, died: (session: Session) -> ())
	-- What watches the current character; cleaned when the next one comes.
	local current = session.trove:Extend()
	local function adopt(character: Model)
		current:Clean()
		-- A character can arrive before its Humanoid does: the wait gets its own thread.
		current:Add(task.spawn(watchHumanoid, session, character, current, died))
	end
	session.trove:Connect(session.player.CharacterAdded, adopt)
	local character = session.player.Character
	if character then
		adopt(character)
	end
end

return Deaths
