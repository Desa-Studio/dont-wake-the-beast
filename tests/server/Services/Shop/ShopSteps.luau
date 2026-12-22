--!strict
-- ShopSteps: the steps the specs of the shop share: a purchase asked for, a receipt that arrives,
-- time that passes for whoever waits for a save, and what the player was told and holds.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)
local FakeMarketplace = require(ReplicatedStorage.Tests.fakes.FakeMarketplace)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

type Harness = ServerHarness.Harness
type Session = Context.Session

-- What a purchase can change in a profile.
export type Holdings = {
	coins: number,
	speedStep: number,
	secondChances: number,
	cartBroken: boolean,
	calm: number,
	ids: { string },
}

local ShopSteps = {}

-- The profile of `session`, which has to be loaded.
function ShopSteps.profileOf(session: Session): Profile.Profile
	return assert(session.profile, "expected the profile")
end

-- Delivers a receipt of `key` for the player of `session`.
function ShopSteps.receipt(
	h: Harness,
	session: Session,
	key: ShopTypes.ProductKey,
	purchaseId: string
): FakeMarketplace.Decision
	return h.marketplace:receipt(session.userId, key, purchaseId)
end

-- Lets `seconds` pass on the server clock and gives whoever waits a frame to see it.
function ShopSteps.pass(h: Harness, seconds: number)
	h.clock:advance(seconds)
	task.wait()
end

-- Lets pass, in three slices, the time after which a save that never lands is given up.
function ShopSteps.giveUpSaving(h: Harness)
	for _ = 1, 3 do
		ShopSteps.pass(h, 15)
	end
end

-- The player of `session` asks for `key`, a second after whatever they asked for before.
function ShopSteps.buy(h: Harness, session: Session, key: string): Context.ActionResult
	h.clock:advance(1)
	return ServerHarness.act(h, session, "BuyProduct", { key = key })
end

-- The same for a pass.
function ShopSteps.buyPass(h: Harness, session: Session, key: string): Context.ActionResult
	h.clock:advance(1)
	return ServerHarness.act(h, session, "BuyPass", { key = key })
end

-- The player of `session` opens the prompt of the pass `key` and it closes saying it was bought. It
-- is a word of their client: whether they own it is up to `h.marketplace:own`.
function ShopSteps.purchasePass(h: Harness, session: Session, key: ShopTypes.PassKey)
	assert(ShopSteps.buyPass(h, session, key).ok, "expected a prompt")
	h.marketplace:closePrompt(session.player, key, true)
end

-- Every purchase notice the player got, in order.
function ShopSteps.notices(h: Harness, player: Player): { ShopTypes.PurchaseNotice }
	local found: { ShopTypes.PurchaseNotice } = {}
	for _, payload in h.notices[player] or {} do
		-- Reason: the transport of the harness takes the notices of every service.
		local notice = payload :: ShopTypes.PurchaseNotice
		if notice.kind == "purchase" then
			table.insert(found, notice)
		end
	end
	return found
end

-- The same as `key outcome` texts.
function ShopSteps.outcomes(h: Harness, player: Player): { string }
	local texts = {}
	for _, notice in ShopSteps.notices(h, player) do
		table.insert(texts, `{notice.key} {notice.outcome}`)
	end
	return texts
end

-- What the player of `session` holds now of what a purchase can change.
function ShopSteps.holdings(h: Harness, session: Session): Holdings
	local profile = ShopSteps.profileOf(session)
	return {
		coins = profile.coins,
		speedStep = profile.speedStep,
		secondChances = profile.secondChances,
		cartBroken = profile.cartBroken,
		calm = h.ctx.Trip.calmChargesOf(session),
		ids = table.clone(profile.purchaseIds),
	}
end

return ShopSteps
