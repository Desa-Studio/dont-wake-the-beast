--!strict
-- RebirthSteps: the steps the specs of Rebirth share: the profile of the E14 test, a player who
-- enters with it on their own treadmill, an action whose state reaches the client, and a copy of a
-- profile to compare it whole.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

type Harness = ServerHarness.Harness
type Session = Context.Session

-- On the own treadmill of plot 1, the plot of the first player to enter.
local ON_TREADMILL = Vector3.new(-161, 3, 12)
-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1
-- What is left of the Energy Drink of the E14 profile when its player enters.
local DRINK_LEFT = 300

local RebirthSteps = {}

-- The profile of the E14 test of RebirthRules, with `fields` over it: ready for the first rebirth,
-- 12 Commons (the 5th Golden), upgrades, coins on the pen and an Energy Drink still running.
function RebirthSteps.e14(h: Harness, fields: PenSteps.Saved?): PenSteps.Saved
	local beasts = PenSteps.beasts(12, "meadow_common")
	beasts[5].mutation = "Golden"
	local saved: PenSteps.Saved = {
		speed = 2500,
		coins = 20500,
		uncollected = 300,
		settledAt = ServerHarness.WALL_START,
		drinkUntil = h.wallNow() + DRINK_LEFT,
		upgrades = { Pen = 2, Feeder = 3, CalmKit = 1, SoftGrip = 2, Cage = 0, Suspension = 0 },
		beasts = beasts,
	}
	for field, value in fields or {} do
		saved[field] = value
	end
	return saved
end

-- A player whose saved profile is `fields` over the template enters on their own treadmill; what
-- loading published reaches the client.
function RebirthSteps.enter(h: Harness, userId: number, fields: PenSteps.Saved): (Player, Session)
	h.store:seed(PenSteps.keyOf(userId), PenSteps.profile(fields))
	local player, session = ServerHarness.enter(h, userId, ON_TREADMILL)
	ServerHarness.step(h, SEND_SECONDS)
	return player, session
end

-- Sends `name` and lets what it published reach the client.
function RebirthSteps.act(
	h: Harness,
	session: Session,
	name: string,
	args: Context.ActionArgs?
): Context.ActionResult
	local result = ServerHarness.act(h, session, name, args or {})
	ServerHarness.step(h, SEND_SECONDS)
	return result
end

-- The loaded profile of `session`.
function RebirthSteps.profileOf(session: Session): Profile.Profile
	-- One value: `assert` returns its message too, and `expect` takes one argument.
	local profile = assert(session.profile, "expected a loaded profile")
	return profile
end

-- A copy of `value` that shares no table with it.
-- Reason: copies a profile as a plain tree of tables.
function RebirthSteps.copy(value: any): any
	local copy = {}
	for key, inner in value do
		copy[key] = if type(inner) == "table" then RebirthSteps.copy(inner) else inner
	end
	return copy
end

-- How many times the store saved the open profile of `userId`.
function RebirthSteps.saves(h: Harness, userId: number): number
	return assert(h.store:active(PenSteps.keyOf(userId)), "expected an open profile").saves
end

return RebirthSteps
