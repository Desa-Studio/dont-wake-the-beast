--!strict
-- Mail: short messages that the store leaves on the profile of a player, wherever they are: in this
-- server, in another one or in none (spec 007, I1). Each kind has one reader; a message stays on the
-- profile until its reader takes it, and leaves with the save that keeps what the reader did.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Persistence)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

local SCOPE = "Persistence"

local Mail = {}

-- Who reads each kind. No other module writes it.
local readers: { [string]: (session: Session) -> boolean } = {}

-- Has `reader` read the messages of `kind`: it runs without yielding, in the session of the player who
-- got one, and returns whether it took it. One reader per kind.
function Mail.read(kind: string, reader: (session: Session) -> boolean)
	if readers[kind] then
		error(`Persistence: the messages "{kind}" already have a reader`, 3)
	end
	readers[kind] = reader
end

-- Leaves a message of `kind` for the player with `userId`, in a thread of its own: the store tries until
-- it gets through or the server closes. It says who it is for and nothing of who sends it.
function Mail.send(store: Context.ProfileStore, userId: number, kind: string)
	task.spawn(function()
		local key = string.format(Config.KeyFormat, userId)
		local ok, isSent = pcall(store.MessageAsync, store, key, { kind = kind })
		if not (ok and isSent) then
			Log.count(SCOPE, "message_lost")
		end
	end)
end

-- Reads the messages that `stored`, the profile of a ready `session`, has and those that come.
function Mail.follow(session: Session, stored: Context.StoredProfile)
	stored:MessageHandler(function(message: unknown, processed: () -> ())
		-- Reason: what some version of the game left there; its kind is checked here and it has no more.
		local kind = if type(message) == "table" then (message :: any).kind else nil
		local reader = if type(kind) == "string" then readers[kind] else nil
		if reader and session.state == "ready" and reader(session) then
			processed()
		end
	end)
end

return Mail
