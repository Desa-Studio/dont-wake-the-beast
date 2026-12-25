--!strict
-- Invites: gives a Second Chance to who comes with an invitation, when they bring their first beast home,
-- and to who invited them (spec 007, I1). Roblox says who invited whom (`deps.referrerOf`); a client says
-- nothing of it. Owns `profile.wasReferred` and `profile.referrals`, and no profile keeps the UserId of
-- anybody else: who invited gets a message on their own profile, wherever they are.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Invites)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local InviteRules = require(ReplicatedStorage.Shared.Rules.InviteRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Invite = require(ReplicatedStorage.Shared.Types.Invite)

type Session = Context.Session

local SCOPE = "Invites"
local KEY = "friends"
-- The kind of the message that a friend counted.
local MESSAGE = "friend"

local Invites = {}

Invites.name = "Invites"

local ctx: Context.ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- Who entered without ever having brought a beast home, until they do or leave.
local newcomers: { [Session]: boolean } = {}

-- Gives the player of `session` the Second Chances of a friend who counted, tells them and saves.
local function give(session: Session, role: Invite.Role)
	ctx.Shop.addSecondChances(session, Config.Chances)
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
	local notice: Invite.InviteNotice = { kind = "invite", role = role, chances = Config.Chances }
	ctx.deps.net.sendNotice(session.player, notice)
end

-- Notes who is new and tells the client how many friends counted.
local function open(session: Session)
	local profile = session.profile
	if session.state ~= "ready" or profile == nil then
		return
	end
	if InviteRules.isNewcomer(profile) then
		newcomers[session] = true
	end
	ctx.PlayerStateSync.set(session, KEY, profile.referrals)
end

-- The player of `session` has a species or a mutation they did not have. With the first one, whoever came
-- with an invitation counts, once in a lifetime.
local function onNoted(session: Session)
	local profile, referrerOf = session.profile, ctx.deps.referrerOf
	if not newcomers[session] or profile == nil then
		return
	end
	newcomers[session] = nil
	local host = if referrerOf
		then InviteRules.hostOf(referrerOf(session.player), session.userId)
		else nil
	if host == nil or profile.wasReferred then
		return
	end
	profile.wasReferred = true
	give(session, "guest")
	ctx.Persistence.sendMail(host, MESSAGE)
end

-- A friend of the player of `session` counted. Always takes the message: those over MaxFriends give
-- nothing.
local function onFriend(session: Session): boolean
	local profile = session.profile
	if profile == nil then
		return false
	elseif InviteRules.hasRoom(profile.referrals) then
		profile.referrals += 1
		ctx.PlayerStateSync.set(session, KEY, profile.referrals)
		give(session, "host")
	end
	return true
end

-- Stores dependencies. Must not yield.
function Invites.init(context: Context.ServerContext)
	ctx = context
end

-- Follows the first beast of each new player and reads the messages of friends who counted.
function Invites.start()
	ctx.Persistence.readMail(MESSAGE, onFriend)
	connections:Connect(ctx.PlayerSession.SessionReady, open)
	connections:Connect(ctx.Collection.Noted, onNoted)
	connections:Connect(ctx.PlayerSession.SessionClosing, function(session: Session)
		newcomers[session] = nil
	end)
	for _, session in ctx.PlayerSession.all() do
		open(session)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.InvitesService = Invites

return service
