--!strict
-- Tests for InviteRules (spec 007, I1-T3 and T4).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Invites)
local InviteRules = require(ReplicatedStorage.Shared.Rules.InviteRules)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Invite = require(ReplicatedStorage.Shared.Types.Invite)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local ME = 8000000001
local FRIEND = 8000000002

describe("InviteRules.hostOf", function()
	it("takes a UserId that is not the player's own, and nothing else", function()
		expect(InviteRules.hostOf(FRIEND, ME)).toBe(FRIEND)
		for _, referrer in { ME, 0, -1, 1.5, 0 / 0, math.huge, "8000000002", false } :: { any } do
			expect({ referrer == referrer, InviteRules.hostOf(referrer, ME) }).toEqual({
				referrer == referrer,
				nil,
			})
		end
		expect(InviteRules.hostOf(nil, ME)).toBeNil()
	end)
end)

describe("InviteRules.isNewcomer", function()
	it("is who never brought a beast home nor counted before", function()
		expect(InviteRules.isNewcomer(ProfileRules.template())).toBe(true)
		local changes: { { [string]: any } } = {
			{ wasReferred = true },
			{ rebirths = 1 },
			{ collection = { meadow_common = { Normal = true } } },
		}
		for _, change in changes do
			-- Reason: the fields are changed by name.
			local profile: any = ProfileRules.template()
			for field, value in change do
				profile[field] = value
			end
			expect({ change, InviteRules.isNewcomer(profile) }).toEqual({ change, false })
		end
	end)
end)

describe("InviteRules.hasRoom", function()
	it("ends at MaxFriends", function()
		expect(InviteRules.hasRoom(0)).toBe(true)
		expect(InviteRules.hasRoom(Config.MaxFriends - 1)).toBe(true)
		expect(InviteRules.hasRoom(Config.MaxFriends)).toBe(false)
	end)
end)

describe("InviteRules.mayOffer", function()
	-- A moment good for the offer, with `changes`.
	local function moment(changes: { [string]: any }): Invite.Moment
		local all: { [string]: any } = {
			since = Config.WaitSeconds,
			isCarrying = false,
			isBusy = false,
			wasOffered = false,
			canInvite = true,
			friends = 0,
		}
		for field, value in changes do
			all[field] = value
		end
		-- Reason: the fields are filled by name.
		return all :: any
	end

	it("shows after something good, once its party is over", function()
		expect(InviteRules.mayOffer(moment({}))).toBe(true)
		expect(InviteRules.mayOffer(moment({ since = Config.GiveUpSeconds }))).toBe(true)
	end)

	it("never shows at any other time", function()
		local bad: { { [string]: any } } = {
			{ since = 0 },
			{ since = Config.WaitSeconds - 0.1 },
			{ since = Config.GiveUpSeconds + 0.1 },
			{ isCarrying = true },
			{ isBusy = true },
			{ wasOffered = true },
			{ canInvite = false },
			{ friends = Config.MaxFriends },
		}
		for _, change in bad do
			expect({ change, InviteRules.mayOffer(moment(change)) }).toEqual({ change, false })
		end
		local nothingGood: any = table.clone(moment({}) :: any)
		nothingGood.since = nil
		expect(InviteRules.mayOffer(nothingGood)).toBe(false)
	end)
end)
