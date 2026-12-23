--!strict
-- Snapshot: a copy of everything a request could change, of every player in the server and of the
-- beasts nobody holds. Two of them, before and after an attack, are equal when nothing happened.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local RebirthSteps = require(ReplicatedStorage.Tests.server.Services.RebirthSteps)

type Harness = ServerHarness.Harness
type Session = Context.Session

-- Reason: plain trees of what each service answers; a test only compares them whole.
type Tree = { [string]: any }

export type State = { players: { [number]: Tree }, beasts: Tree, prompts: number }

local Snapshot = {}

-- What the player of `session` has: the profile whole and what is not saved with it.
local function playerOf(h: Harness, session: Session): Tree
	local ctx = h.ctx
	return {
		state = session.state,
		profile = session.profile,
		balance = ctx.Wallet.balanceOf(session),
		pen = ctx.Pen.entriesOf(session),
		uncollected = ctx.Pen.uncollectedOf(session),
		cargo = ctx.Trip.cargoOf(session),
		meters = ctx.Trip.metersOf(session),
		calm = ctx.Trip.calmChargesOf(session),
		cart = ctx.Carts.viewOf(session),
		biomes = ctx.Biomes.ownedOf(session),
		training = ctx.Treadmill.isTraining(session),
		sprinting = ctx.Movement.isSprinting(session),
		position = ctx.Movement.positionOf(session),
		escape = ServerHarness.lastState(h, session.player, "escape"),
	}
end

-- A copy of what `h` holds now that shares no table with it.
function Snapshot.of(h: Harness): State
	local players: { [number]: Tree } = {}
	for _, session in h.ctx.PlayerSession.all() do
		players[session.userId] = RebirthSteps.copy(playerOf(h, session))
	end
	return {
		players = players,
		beasts = RebirthSteps.copy(h.ctx.Beasts.all()),
		-- A prompt of Roblox on a screen is an effect too.
		prompts = #h.marketplace.prompts,
	}
end

return Snapshot
