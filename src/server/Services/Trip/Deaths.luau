--!strict
-- Deaths: tells Trip when the character of a player dies, for each character the player has, and
-- knows who is dead until their next character arrives.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type Session = Context.Session

-- How long a new character may take to get its Humanoid before its death is left unwatched.
local HUMANOID_WAIT_SECONDS = 5

local Deaths = {}

-- The sessions whose character died and has not been replaced yet. No other module writes it.
local dead: { [Session]: true } = {}

-- Calls `died` when the Humanoid of `character` dies, as `events` reports it.
local function watchHumanoid(
	session: Session,
	character: Model,
	trove: Packages.Trove,
	events: Context.HumanoidEvents,
	died: (session: Session) -> ()
)
	local humanoid = character:WaitForChild("Humanoid", HUMANOID_WAIT_SECONDS)
	if humanoid and humanoid:IsA("Humanoid") then
		local stop = events.onDied(humanoid, function()
			dead[session] = true
			died(session)
		end)
		trove:Add(function()
			stop()
		end)
	end
end

-- Calls `died` each time a character of `session` dies, as `events` reports it, until the session
-- closes.
function Deaths.watch(
	session: Session,
	events: Context.HumanoidEvents,
	died: (session: Session) -> ()
)
	-- What watches the current character; cleaned when the next one comes.
	local current = session.trove:Extend()
	local function adopt(character: Model)
		current:Clean()
		dead[session] = nil
		-- A character can arrive before its Humanoid does: the wait gets its own thread.
		current:Add(task.spawn(watchHumanoid, session, character, current, events, died))
	end
	session.trove:Add(function()
		dead[session] = nil
	end)
	session.trove:Connect(session.player.CharacterAdded, adopt)
	local character = session.player.Character
	if character then
		adopt(character)
	end
end

-- Whether the character of `session` died and no new one has arrived yet: a dead body may not
-- capture anything.
function Deaths.isDead(session: Session): boolean
	return dead[session] == true
end

return Deaths
