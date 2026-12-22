--!strict
-- Receipts: turns each receipt of Roblox into one grant (decision D86). What was paid is granted
-- exactly once, or the receipt stays unconfirmed and Roblox sends it again: with the player's next
-- purchase or the next time they join, never by time alone. The grant and its purchase id go into
-- the profile in one block without yields, and the receipt is confirmed only when the store says it
-- kept that id. The only module that writes `profile.purchaseIds`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Shop)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)
local Grants = require(script.Parent.Grants)

type Session = Context.Session
type ProductKey = ShopTypes.ProductKey
type Receipt = ShopTypes.Receipt

-- What the shop does when a product was granted, and when a receipt that was new to this server
-- was processed, granted or not.
export type Hooks = {
	read granted: (session: Session, key: ProductKey) -> (),
	read processed: (session: Session, key: ProductKey) -> (),
}

-- A paid step of the Speed ladder whose previous one is missing.
type Waiting = { read id: string, read key: ProductKey, read step: number }

-- The receipts of one session: the ids that came to this server, and the steps that wait.
type Tray = { seen: { [string]: true }, waiting: { [string]: Waiting } }

-- A receipt being processed; `answer` is nil until it is done.
type Job = { answer: boolean? }

local SCOPE = "Shop"

local Receipts = {}

local ctx: Context.ServerContext
local hooks: Hooks
-- By session. No other module writes it.
local trays: { [Session]: Tray } = {}
-- By purchase id: what this server is processing now.
local jobs: { [string]: Job } = {}

-- Stores the context and what the shop does with a receipt. Must not yield.
function Receipts.init(context: Context.ServerContext, shopHooks: Hooks)
	ctx = context
	hooks = shopHooks
end

-- Starts an empty tray for a session that opened.
function Receipts.track(session: Session)
	trays[session] = { seen = {}, waiting = {} }
end

-- Forgets the tray of a session that is closing: what waits comes again when the player joins.
function Receipts.forget(session: Session)
	trays[session] = nil
end

local function sessionOf(userId: number): Session?
	for _, session in ctx.PlayerSession.all() do
		if session.userId == userId then
			return session
		end
	end
	return nil
end

local function isHere(userId: number): boolean
	for _, player in ctx.deps.players:GetPlayers() do
		if player.UserId == userId then
			return true
		end
	end
	return false
end

-- The session of `userId` once it is ready; nil when the player is not here, leaves or cannot load
-- their profile. Yields: Roblox does not send a receipt again by time, so an early no would leave
-- the player without what they paid for.
local function readySession(userId: number): Session?
	local deadline = ctx.deps.clock() + Config.JoinWaitSeconds
	local session = sessionOf(userId)
	while session == nil and isHere(userId) and ctx.deps.clock() < deadline do
		task.wait()
		session = sessionOf(userId)
	end
	while session and session.state == "loading" do
		task.wait()
	end
	return if session and session.state == "ready" then session else nil
end

local function isNoted(session: Session, id: string): boolean
	local profile = session.profile
	return profile ~= nil and table.find(profile.purchaseIds, id) ~= nil
end

local function notify(session: Session, key: ProductKey, outcome: ShopTypes.Outcome, coins: number?)
	local notice: ShopTypes.PurchaseNotice =
		{ kind = "purchase", key = key, outcome = outcome, coins = coins }
	ctx.deps.net.sendNotice(session.player, notice)
end

-- Keeps a paid step until the one before it is granted, and tells the player once.
local function hold(session: Session, tray: Tray, id: string, key: ProductKey, step: number)
	if tray.waiting[id] == nil then
		tray.waiting[id] = { id = id, key = key, step = step }
		notify(session, key, "waiting")
	end
end

-- Grants `key` for the receipt `id`, which the profile does not have. Nothing here yields. The id
-- goes in first and comes out if the grant changed nothing, so that whatever saves the profile in
-- between, such as a listener of the coins, never saves one without the other.
local function grant(session: Session, tray: Tray, id: string, key: ProductKey): boolean
	local profile = session.profile
	if profile == nil then
		return false
	end
	local before = profile.purchaseIds
	profile.purchaseIds = ShopRules.remember(before, id)
	local ok, outcome, coins = pcall(Grants.give, session, key)
	if not ok or outcome == nil then
		profile.purchaseIds = before
		local step = ShopRules.stepOf(key)
		if not ok then
			Log.count(SCOPE, "grant_failed")
			Log.warn(SCOPE, `the grant of {key} to {session.userId} failed: {tostring(outcome)}`)
		elseif step and step > profile.speedStep + 1 then
			hold(session, tray, id, key, step)
		end
		return false
	end
	tray.waiting[id] = nil
	hooks.granted(session, key)
	notify(session, key, outcome, coins)
	return true
end

-- Tries again the steps that wait, from the lowest: one was just granted.
local function grantWaiting(session: Session, tray: Tray)
	local steps: { Waiting } = {}
	for _, waiting in tray.waiting do
		table.insert(steps, waiting)
	end
	table.sort(steps, function(a: Waiting, b: Waiting): boolean
		return a.step < b.step
	end)
	for _, waiting in steps do
		grant(session, tray, waiting.id, waiting.key)
	end
end

-- Whether the store kept the receipt `id` in the profile of `session`. Yields.
local function confirm(session: Session, id: string): boolean
	-- Reason: `saved` is whatever the store holds; before version 5 it had no purchaseIds.
	return ctx.Persistence.saveConfirmed(session, function(saved: any): boolean
		return type(saved.purchaseIds) == "table" and table.find(saved.purchaseIds, id) ~= nil
	end)
end

-- Processes the receipt `id` of `key`, paid by `userId`. Yields.
local function handle(id: string, userId: number, key: ProductKey): boolean
	local session = readySession(userId)
	local tray = if session then trays[session] else nil
	if session == nil or tray == nil then
		return false
	end
	local wasNoted = isNoted(session, id)
	local isNew = not wasNoted and not tray.seen[id]
	tray.seen[id] = true
	local isGranted = wasNoted or grant(session, tray, id, key)
	if isGranted and not wasNoted and ShopRules.stepOf(key) then
		grantWaiting(session, tray)
	end
	local isConfirmed = isGranted and confirm(session, id)
	-- Only a new one frees the product: an older receipt that comes again while another prompt of
	-- the same product is open says nothing about the new purchase.
	if isNew then
		hooks.processed(session, key)
	end
	return isConfirmed
end

-- Processes `receipt` and answers whether Roblox may close it. Yields. A second copy of a receipt
-- that is being processed waits for the first and gets the same answer.
function Receipts.process(receipt: Receipt): boolean
	local id, key = receipt.purchaseId, receipt.key
	if key == nil then
		-- It waits for a server that knows it: a row of Config/Shop stays while its product exists.
		Log.count(SCOPE, "unknown_product")
		Log.warn(SCOPE, `the receipt {id} of {receipt.userId} is of a product nobody knows`)
		return false
	end
	local running = jobs[id]
	if running then
		while running.answer == nil do
			task.wait()
		end
		return running.answer == true
	end
	local job: Job = { answer = nil }
	jobs[id] = job
	local ok, answer = pcall(handle, id, receipt.userId, key)
	if not ok then
		Log.count(SCOPE, "receipt_failed")
		Log.warn(SCOPE, `the receipt {id} of {key} failed: {tostring(answer)}`)
	end
	jobs[id] = nil
	job.answer = ok and answer == true
	return job.answer == true
end

return Receipts
