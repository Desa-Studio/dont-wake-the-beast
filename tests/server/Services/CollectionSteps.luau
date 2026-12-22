--!strict
-- CollectionSteps: the steps the specs of the collection share: a beast of any species captured and
-- taken home, a claim, the four of Meadow and what the profile and the client hold.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CaptureConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Collection = require(ReplicatedStorage.Shared.Types.Collection)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

type Harness = ServerHarness.Harness
type Session = Context.Session

-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1

local CollectionSteps = {}

-- The four species of Meadow that are not Legendary.
CollectionSteps.MEADOW =
	table.freeze({ "meadow_common", "meadow_uncommon", "meadow_rare", "meadow_epic" })

-- The four of Meadow noted in their normal form, in a new table on every call.
function CollectionSteps.meadow(): Collection.Obtained
	local obtained: Collection.Obtained = {}
	for _, species in CollectionSteps.MEADOW do
		obtained[species] = { Normal = true }
	end
	return obtained
end

-- The collection the profile of `session` holds.
function CollectionSteps.collectionOf(session: Session): Collection.Obtained
	return assert(session.profile, "expected a loaded profile").collection
end

-- The last collection that reached the client of `player`.
function CollectionSteps.viewOf(h: Harness, player: Player): Collection.CollectionView
	-- Reason: Collection publishes a CollectionView under this key.
	local view = ServerHarness.lastState(h, player, "collection") :: Collection.CollectionView?
	-- One value: `assert` returns its message too, and `expect` takes one argument.
	local reached = assert(view, "expected the collection to reach the client")
	return reached
end

-- A new beast sleeps next to the player of `session`, who captures it. Returns its id.
function CollectionSteps.capture(
	h: Harness,
	session: Session,
	species: string,
	mutation: Beast.Mutation?
): string
	local at = assert(h.ctx.Movement.positionOf(session), "expected a character")
	local beastId = h.ctx.Beasts.spawn(species, at + Vector3.new(0, 0, 2), mutation)
	assert(ServerHarness.act(h, session, "CaptureStart", { beastId = beastId }).ok, "capture")
	h.clock:advance(CaptureConfig.CaptureHoldSeconds)
	assert(ServerHarness.act(h, session, "CaptureFinish", { beastId = beastId }).ok, "capture")
	return beastId
end

-- The player of `session` captures a new beast in Meadow and takes it home; what that published
-- reaches the client.
function CollectionSteps.deliver(
	h: Harness,
	session: Session,
	species: string,
	mutation: Beast.Mutation?
)
	PenSteps.away(h, session)
	CollectionSteps.capture(h, session, species, mutation)
	PenSteps.home(h, session.player, session)
	ServerHarness.step(h, SEND_SECONDS)
end

-- Asks for the reward of `biome`, without letting any time pass.
function CollectionSteps.claim(h: Harness, session: Session, biome: string): Context.ActionResult
	return ServerHarness.act(h, session, "ClaimCollectionReward", { biome = biome })
end

return CollectionSteps
