--!strict
-- Codes: gives what a gift code gives, once per player (spec 007, I1). The codes come from the live
-- config through `deps.giftCodes` and stay in this server: no client, no log and no file of this
-- repository ever has one. Owns `profile.codes`. Whoever types wrong ones waits, by UserId, so that
-- leaving and coming back to the same server does not help; a profile is open in one server at a time, so two servers
-- never pay the same code.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Codes)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local CodeRules = require(ReplicatedStorage.Shared.Rules.CodeRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Gift = require(ReplicatedStorage.Shared.Types.Gift)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type Session = Context.Session

-- The wrong codes of one player since the first of them, and when they are forgotten.
type Guesses = { count: number, endsAt: number }

local SCOPE = "Codes"

local Codes = {}

Codes.name = "Codes"

local ctx: Context.ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- The codes there are, or nil until the live config was read.
local book: Gift.Book? = nil
-- By UserId, and not by session. No longer than who guessed in the last GuessSeconds.
local guesses: { [number]: Guesses } = {}
-- When the live config is read again, after a read that failed or news of it; nil while there is no need.
local readAt: number? = nil
local isReading = false

-- Seconds since the Unix epoch, on which a code starts and ends.
local function wallNow(): number
	local wallTime = ctx.deps.wallTime
	return if wallTime then wallTime() else 0
end

-- Reads the codes of the live config. A read that fails leaves those there were, and comes again. Yields.
local function read(source: Gift.CodeSource)
	isReading = true
	local ok, raw = pcall(source.read)
	isReading = false
	if not ok then
		Log.count(SCOPE, "read_failed")
		readAt = ctx.deps.clock() + Config.RetrySeconds
		return
	end
	local problems: { string }
	book, problems = CodeRules.read(raw, wallNow())
	for _, problem in problems do
		Log.count(SCOPE, "bad_code")
		Log.warn(SCOPE, problem)
	end
end

-- The one loop of the module: reads the live config when it is time.
local function tick()
	local source = ctx.deps.giftCodes
	if source and readAt and not isReading and ctx.deps.clock() >= readAt then
		readAt = nil
		task.spawn(read, source)
	end
end

-- Whether the player of `session` typed too many wrong codes to try another one now.
local function isWaiting(session: Session): boolean
	local mine = guesses[session.userId]
	return mine ~= nil and mine.count >= Config.Guesses and ctx.deps.clock() < mine.endsAt
end

-- Counts a wrong code of the player of `session`, and forgets those of a while ago, of anybody.
local function noteWrong(session: Session)
	local now = ctx.deps.clock()
	for userId, other in guesses do
		if now >= other.endsAt then
			guesses[userId] = nil
		end
	end
	local mine = guesses[session.userId] or { count = 0, endsAt = now + Config.GuessSeconds }
	mine.count += 1
	guesses[session.userId] = mine
end

-- Gives the player of `session` what the code they typed gives. Refuses, and changes nothing, when it is
-- wrong, over or theirs already.
local function redeem(session: Session, typed: string): Result.Result<Gift.Gift>
	local profile, codes = session.profile, book
	if session.state ~= "ready" or profile == nil or codes == nil then
		return Result.fail("not_ready")
	elseif isWaiting(session) then
		return Result.fail("too_many")
	end
	local code = CodeRules.normalize(typed)
	local entry = if code then codes[code] else nil
	local refusal = if code
		then CodeRules.refusalOf(codes, code, profile.codes, wallNow())
		else "unknown_code"
	if refusal == "unknown_code" then
		noteWrong(session)
	end
	if refusal or code == nil or entry == nil then
		return Result.fail(refusal or "unknown_code")
	end
	-- From the check to the note nothing yields: no second request finds the code paid and not noted, and
	-- no save takes one without the other.
	local gift = CodeRules.giftOf(entry, profile.rebirths)
	if gift.coins > 0 then
		ctx.Wallet.change(session, gift.coins, "gift")
	end
	profile.codes = CodeRules.remember(profile.codes, code, codes)
	ctx.Shop.addSecondChances(session, gift.chances)
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
	return Result.ok(gift)
end

-- Stores dependencies. Must not yield.
function Codes.init(context: Context.ServerContext)
	ctx = context
end

-- Reads the live config, now and each time it changes, and answers RedeemCode. A server without one has
-- no codes: every one is unknown.
function Codes.start()
	local source = ctx.deps.giftCodes
	if source == nil then
		book = {}
	else
		readAt = ctx.deps.clock()
		connections:Connect(source.Changed, function()
			readAt = ctx.deps.clock()
		end)
		connections:Connect(ctx.deps.frame, tick)
		tick()
	end
	ctx.NetRouter.handle("RedeemCode", function(session: Session, args: Context.ActionArgs)
		return redeem(session, args.code)
	end)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.CodesService = Codes

return service
