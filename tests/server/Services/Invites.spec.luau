--!strict
-- Tests for Invites (spec 007, I1-T3): a friend who comes with an invitation and brings a beast home
-- counts for both, once, and nobody else does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Invites)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CollectionSteps = require(ReplicatedStorage.Tests.server.Services.CollectionSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local HOST = 8000000001
local GUEST = 8000000002

local h: ServerHarness.Harness

-- What an invitation leaves in the profile of `session`.
local function has(session: Session): { chances: number, referrals: number, wasReferred: boolean }
	local profile = assert(session.profile, "expected a profile")
	return {
		chances = profile.secondChances,
		referrals = profile.referrals,
		wasReferred = profile.wasReferred,
	}
end

-- The notices about friends that reached the client of `player`.
local function told(player: Player): { unknown }
	local found = {}
	for _, notice in h.notices[player] or {} do
		if (notice :: any).kind == "invite" then
			table.insert(found, notice)
		end
	end
	return found
end

-- A player who came with an invitation of the host enters and brings their first beast home.
local function guestPlays(userId: number, saved: PenSteps.Saved?): (Player, Session)
	h.referrers[userId] = HOST
	local player, session = PenSteps.seeded(h, userId, saved or {})
	CollectionSteps.deliver(h, session, "meadow_common")
	return player, session
end

local NOTHING = { chances = 0, referrals = 0, wasReferred = false }

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Invites", function()
	it("gives both a Second Chance with the first beast of the friend, and not before", function()
		local hostPlayer, host = PenSteps.seeded(h, HOST, {})
		h.referrers[GUEST] = HOST
		local guestPlayer, guest = PenSteps.seeded(h, GUEST, {})
		expect({ has(host), has(guest) }).toEqual({ NOTHING, NOTHING })

		CollectionSteps.deliver(h, guest, "meadow_common")

		expect(has(host)).toEqual({ chances = 1, referrals = 1, wasReferred = false })
		expect(has(guest)).toEqual({ chances = 1, referrals = 0, wasReferred = true })
		expect(told(hostPlayer)).toEqual({ { kind = "invite", role = "host", chances = 1 } })
		expect(told(guestPlayer)).toEqual({ { kind = "invite", role = "guest", chances = 1 } })
		expect(ServerHarness.lastState(h, hostPlayer, "friends")).toBe(1)
	end)

	it("pays who invited when they come back, if they were not playing", function()
		guestPlays(GUEST)
		expect(h.store:waitingMail(PenSteps.keyOf(HOST))).toBe(1)

		local _, host = PenSteps.seeded(h, HOST, {})

		expect(has(host)).toEqual({ chances = 1, referrals = 1, wasReferred = false })
		expect(h.store:waitingMail(PenSteps.keyOf(HOST))).toBe(0)
	end)
end)

describe("How many friends count", function()
	it("counts a friend once, whatever they bring and however often they come", function()
		local _, host = PenSteps.seeded(h, HOST, {})
		local player, guest = guestPlays(GUEST)
		CollectionSteps.deliver(h, guest, "meadow_rare")
		h.players:leave(player)
		local saved = PenSteps.saved(h, GUEST)
		-- Even with a collection that somebody emptied.
		saved.collection, saved.beasts = {}, {}
		guestPlays(GUEST, saved)
		expect(has(host).referrals).toBe(1)
	end)

	it("counts MaxFriends friends at most", function()
		local _, host = PenSteps.seeded(h, HOST, { referrals = Config.MaxFriends - 1 })
		for index = 1, 3 do
			local player, guest = guestPlays(GUEST + index)
			expect(has(guest).chances).toBe(1)
			h.players:leave(player)
		end
		expect(has(host)).toEqual({
			chances = 1,
			referrals = Config.MaxFriends,
			wasReferred = false,
		})
		expect(h.store:waitingMail(PenSteps.keyOf(HOST))).toBe(0)
	end)
end)

describe("Who does not count as a friend", function()
	it("is who played before, who counted already and who did a rebirth", function()
		local _, host = PenSteps.seeded(h, HOST, {})
		local veterans: { PenSteps.Saved } = {
			{ collection = { meadow_rare = { Normal = true } } },
			{ wasReferred = true },
			{ rebirths = 1 },
		}
		for index, saved in veterans do
			local player = guestPlays(GUEST + index, saved)
			expect(told(player)).toEqual({})
			h.players:leave(player)
		end
		expect(has(host)).toEqual(NOTHING)
	end)

	it("is who came alone, or says that they invited themselves", function()
		for index, referrer in { false, 0, GUEST + 2, "8000000001", -5 } :: { any } do
			local userId = if index == 3 then GUEST + 2 else GUEST + 10 + index
			h.referrers[userId] = referrer or nil
			local player, session = PenSteps.seeded(h, userId, {})
			CollectionSteps.deliver(h, session, "meadow_common")
			expect({ index, has(session) }).toEqual({ index, NOTHING })
			h.players:leave(player)
		end
	end)

	it("never leaves the UserId of anybody in a profile", function()
		PenSteps.seeded(h, HOST, {})
		guestPlays(GUEST)
		local function find(value: unknown): boolean
			if type(value) == "table" then
				for key, inner in value :: { [any]: any } do
					if find(key) or find(inner) then
						return true
					end
				end
				return false
			end
			return value == HOST or value == GUEST
		end
		for _, session in h.ctx.PlayerSession.all() do
			h.ctx.Persistence.saveNow(session)
		end
		expect(find(PenSteps.saved(h, HOST))).toBe(false)
		expect(find(PenSteps.saved(h, GUEST))).toBe(false)
	end)
end)
