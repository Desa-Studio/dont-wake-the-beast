--!strict
-- GiftControls: what the player asks for with a gift code and the friends they bring (spec 007, I1). A
-- code goes to the server (Infra/Requests): this client knows none. It also says when the
-- game may offer to invite a friend: once in a game, a while after something good, in a quiet moment.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Invites)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CodeRules = require(ReplicatedStorage.Shared.Rules.CodeRules)
local InviteRules = require(ReplicatedStorage.Shared.Rules.InviteRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Gift = require(ReplicatedStorage.Shared.Types.Gift)
local Invite = require(ReplicatedStorage.Shared.Types.Invite)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext

local SCOPE = "GiftControls"
local KEY = "friends"
-- The key of the request of a code: one waits at a time.
local CODE = "code"
-- The rarities whose arrival home is something good.
local GOOD: { [Beast.Rarity]: boolean } = { Rare = true, Epic = true, Legendary = true }
table.freeze(GOOD)

local changed: Packages.Signal<> = Signal.new()
local redeemed: Packages.Signal<Gift.Gift> = Signal.new()
local refused: Packages.Signal<string> = Signal.new()
local friendCounted: Packages.Signal<Invite.InviteNotice> = Signal.new()

local GiftControls = {}

GiftControls.name = "GiftControls"

-- Fires when what `isRedeeming`, `canInvite`, `friends` or `isOffering` answer may have changed.
GiftControls.Changed = changed
-- Fires with what a code gave.
GiftControls.Redeemed = redeemed
-- Fires with the code of the server's refusal of a gift code.
GiftControls.Refused = refused
-- Fires when a friend counted, for who invited them and for the friend.
GiftControls.FriendCounted = friendCounted

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local requests: Requests.Requests
local friends = 0
-- What Roblox said last of whether the player may invite, and when it is asked again after a failure.
local mayInvite = false
local askAt: number? = nil
-- When something good happened last, and until when the offer shows.
local goodAt: number? = nil
local offerEndsAt: number? = nil
local wasOffered = false
local lastLook = 0

local function now(): number
	local clock = ctx.deps.clock
	return if clock then clock() else 0
end

-- Asks Roblox whether the player may invite. A failure counts as no, until it is asked again. Yields.
local function ask()
	local prompt = ctx.deps.invitePrompt
	askAt = nil
	if prompt == nil then
		return
	end
	local ok, answer = pcall(prompt.canInvite)
	if not ok then
		Log.count(SCOPE, "ask_failed")
		askAt = now() + Config.RetrySeconds
	end
	local may = ok and answer == true
	if may ~= mayInvite then
		mayInvite = may
		changed:Fire()
	end
end

-- Whether something else asks for the player now: the tutorial, the treadmill, a panel, the offer of a
-- Second Chance or a giant, which speaks over this offer for longer than it shows.
local function isBusy(): boolean
	return ctx.ClientState.get("goals") == nil
		or ctx.ProgressControls.training() ~= nil
		or ctx.PanelControls.current() ~= nil
		or ctx.ShopControls.escape() ~= nil
		or ctx.GiantControls.view() ~= nil
end

-- Whether the player is asked to help somebody whose beast is about to wake up (Controllers/GoalControls).
local function isCalledToHelp(): boolean
	local view = ctx.GoalControls.view()
	return view ~= nil and view.goal.Kind == "help" and not view.isMet
end

local function setOffer(endsAt: number?)
	offerEndsAt = endsAt
	changed:Fire()
end

-- Shows the offer when its moment comes, and takes it away when it ends or the player starts something. Who calls for
-- help cannot wait and a friend can: the offer starts over once they do not.
local function look()
	local at, isCarrying = now(), #ctx.TripControls.cargo() > 0
	if isCalledToHelp() then
		goodAt = at
		if offerEndsAt then
			wasOffered = false
			setOffer(nil)
		end
		return
	elseif offerEndsAt then
		if at >= offerEndsAt or isCarrying or isBusy() then
			setOffer(nil)
		end
		return
	end
	local mayOffer = InviteRules.mayOffer({
		since = if goodAt then at - goodAt else nil,
		isCarrying = isCarrying,
		isBusy = isBusy(),
		wasOffered = wasOffered,
		canInvite = mayInvite,
		friends = friends,
	})
	if mayOffer then
		wasOffered = true
		setOffer(at + Config.ShowSeconds)
	end
end

local function tick()
	local at = now()
	if at - lastLook < Config.LookSeconds then
		return
	end
	lastLook = at
	debug.profilebegin(SCOPE)
	if askAt and at >= askAt then
		task.spawn(ask)
	end
	if offerEndsAt or goodAt then
		look()
	end
	debug.profileend()
end

local function onGood()
	goodAt = now()
end

local function onFriends(value: unknown)
	if type(value) == "number" and value >= 0 and value % 1 == 0 then
		friends = value
		changed:Fire()
	end
end

-- Reads what a code gave, as it crossed the wire; nil when it is not a gift.
local function giftOf(value: unknown): Gift.Gift?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local coins, chances = fields.coins, fields.chances
	if type(coins) ~= "number" or type(chances) ~= "number" then
		return nil
	end
	return { coins = coins, chances = chances }
end

-- What the server answered to a code. One that paid is told also when the answer comes late.
local function onAnswer(result: Context.ActionResult, isLate: boolean)
	if result.ok then
		local gift = giftOf(result.value)
		if gift then
			redeemed:Fire(gift)
			onGood()
		end
	elseif not isLate then
		refused:Fire(result.code)
	end
end

-- Stores dependencies. Must not yield.
function GiftControls.init(context: ClientContext)
	ctx = context
	requests = Requests.new(context, changed, refused)
end

-- Follows the friends who counted, the good things that happen and whether the player may invite.
function GiftControls.start()
	connections:Connect(ctx.ClientState.changed(KEY), onFriends)
	onFriends(ctx.ClientState.get(KEY))
	connections:Connect(ctx.Moments.Rebirthed, onGood)
	connections:Connect(ctx.CollectionControls.Claimed, onGood)
	connections:Connect(ctx.Moments.Delivered, function(species: string)
		if BeastRegistry.has(species) and GOOD[BeastRegistry.get(species).rarity] then
			onGood()
		end
	end)
	connections:Connect(ctx.NetClient.InviteNoticed, function(notice: Invite.InviteNotice)
		friendCounted:Fire(notice)
	end)
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, tick)
	end
	task.spawn(ask)
end

-- Asks for what the code the player typed gives, unless it is empty or another one waits. What cannot
-- be a code is refused here, in the words of the server.
function GiftControls.redeem(typed: string)
	if string.match(typed, "%S") == nil or GiftControls.isRedeeming() then
		return
	end
	local code = CodeRules.normalize(typed)
	if code == nil then
		refused:Fire("unknown_code")
		return
	end
	requests:ask(CODE, {
		action = "RedeemCode",
		args = { code = code },
		about = code,
		onAnswer = onAnswer,
	})
end

function GiftControls.isRedeeming(): boolean
	return requests:isWaiting(CODE)
end

function GiftControls.canInvite(): boolean
	return mayInvite
end

function GiftControls.friends(): number
	return friends
end

-- Opens the window of Roblox to invite a friend. The offer goes away: it did what it was for.
function GiftControls.invite()
	local prompt = ctx.deps.invitePrompt
	if prompt == nil or not mayInvite then
		return
	end
	GiftControls.dismiss()
	local ok = pcall(prompt.open)
	if not ok then
		Log.count(SCOPE, "open_failed")
	end
end

function GiftControls.isOffering(): boolean
	return offerEndsAt ~= nil
end

function GiftControls.dismiss()
	if offerEndsAt then
		setOffer(nil)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.ClientModule & Invite.GiftControlsApi = GiftControls

return controller
