--!strict
-- Tests for Persistence with every service booted: the profile version 2 kept across sessions and
-- server closes, a profile that ends without being asked to, a profile that does not pass
-- ProfileRules.validate, and what the store reports (decisions D64 and D68).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Persistence)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local profileV2 = require(ReplicatedStorage.Tests.fixtures.ProfileV2)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session
type Harness = ServerHarness.Harness

local START = Vector3.new(0, 3, 0)

local h: Harness
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))

-- The profile a ready session plays with.
local function profileOf(session: Session): Profile.Profile
	return (assert(session.profile, "expected the session to have its profile"))
end

-- What the store holds for `userId`.
local function savedOf(userId: number): { [string]: any }
	return (assert(h.store:saved(`Player_{userId}`), "expected saved data for the player"))
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The two tests of this block guard what R001-T035 and R001-T102 already do: they passed the first
-- time they ran, and fail if a later change stops a field of version 2 from being saved.
describe("Persistence keeps the profile version 2", function()
	it("a player who leaves and joins again keeps coins, upgrades and pen", function()
		local player, session = ServerHarness.enter(h, 901, START)
		-- Written straight into the profile, the table the services change while the player plays.
		local profile = profileOf(session)
		profile.coins = 120
		profile.upgrades.Feeder = 1
		table.insert(profile.beasts, { species = "meadow_rare", mutation = "Crystal" })

		h.players:leave(player)
		local _, back = ServerHarness.enter(h, 901, START)

		local loaded = profileOf(back)
		expect(loaded).never.toBe(profile)
		expect(loaded.coins).toBe(120)
		expect(loaded.upgrades).toEqual({
			Pen = 0,
			Feeder = 1,
			CalmKit = 0,
			SoftGrip = 0,
			Cage = 0,
			Suspension = 0,
		})
		expect(loaded.beasts).toEqual({ { species = "meadow_rare", mutation = "Crystal" } })
	end)

	it("ends every session on close and saves each one's coins", function()
		for index, userId in { 911, 912, 913 } do
			local _, session = ServerHarness.enter(h, userId, START)
			profileOf(session).coins = index * 100
		end

		h.store:close()

		for index, userId in { 911, 912, 913 } do
			expect(savedOf(userId).coins).toBe(index * 100)
			expect(h.store:active(`Player_{userId}`)).toBeNil()
		end
	end)
end)

describe("Persistence when the store ends a profile session it was not asked to end", function()
	it(
		"a session whose profile session ended is kicked and then refuses coin changes with not_ready",
		function()
			local player, session = ServerHarness.enter(h, 921, START)
			-- The engine takes the kicked player out a moment later, not inside Kick as the fake does:
			-- the session lives on meanwhile, and that is the gap this closes.
			local kicked: string? = nil
			-- Reason: the fake player is a table; Kick is the field FakePlayers gave it.
			(player :: any).Kick = function(_: unknown, message: string)
				kicked = message
			end

			h.store:stealSession("Player_921")

			expect(kicked).toBe(Config.SessionMovedMessage)
			expect(session.state).toBe("closing")
			expect(h.ctx.PlayerSession.get(player)).toBe(session)
			local change = h.ctx.Wallet.change(session, 5, "dev")
			expect(if change.ok then nil else change.code).toBe("not_ready")
		end
	)
end)

describe("Persistence with a profile that does not pass validation", function()
	it("does not load it, kicks the player and leaves it as it was saved", function()
		local broken = profileV2()
		broken.beasts[1] = { species = "meadow_dragon" }
		h.store:seed("Player_931", broken)

		local player = h.players:join(931)
		h.store:answer()

		expect(h.players:kickMessage(player)).toBe(Config.LoadFailedMessage)
		expect(savedOf(931)).toEqual(broken)
		expect(Log.counter("Persistence", "profile_unreadable")).toBe(1)
	end)
end)

describe("Persistence and what ProfileStore reports", function()
	it("counts and warns what ProfileStore reports", function()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)

		h.storeEvents.OnError:Fire("throttled", "PlayerProfiles", "Player_941")
		h.storeEvents.OnOverwrite:Fire("PlayerProfiles", "Player_942")
		h.storeEvents.OnCriticalToggle:Fire(true)
		h.storeEvents.OnCriticalToggle:Fire(false)

		expect(Log.counter("Persistence", "store_error")).toBe(1)
		expect(Log.counter("Persistence", "store_overwrite")).toBe(1)
		expect(warn).toHaveBeenCalledWith("Persistence", expect.stringContaining("throttled"))
		expect(warn).toHaveBeenCalledWith("Persistence", expect.stringContaining("Player_941"))
		expect(warn).toHaveBeenCalledWith("Persistence", expect.stringContaining("Player_942"))
		expect(warn).toHaveBeenCalledWith("Persistence", "store is in critical state")
		expect(warn).toHaveBeenCalledTimes(3)
	end)
end)
