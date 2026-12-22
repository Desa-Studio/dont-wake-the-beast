--!strict
-- Tests for RefusalCodes: the one list of what the server can answer to each action.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local RefusalCodes = require(ReplicatedStorage.Shared.Infra.Net.RefusalCodes)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Expects `codes` to be codes, each one once.
local function expectCodes(codes: { string })
	local seen: { [string]: boolean } = {}
	for _, code in codes do
		expect(string.match(code, "^[a-z_]+$")).toBe(code)
		expect(seen[code]).toBeNil()
		seen[code] = true
	end
end

describe("RefusalCodes", function()
	it("has a row for each action and for nothing else", function()
		for name in Actions do
			expect({ name, RefusalCodes.byAction[name] ~= nil }).toEqual({ name, true })
		end
		for name in RefusalCodes.byAction do
			expect({ name, Actions[name] ~= nil }).toEqual({ name, true })
		end
	end)

	it("repeats no code within a row", function()
		expectCodes(RefusalCodes.common)
		for _, codes in RefusalCodes.byAction do
			expectCodes(codes)
		end
	end)

	it("knows the codes of the reward of a biome, in the order they are checked", function()
		expect(RefusalCodes.byAction.ClaimCollectionReward).toEqual({
			"not_ready",
			"incomplete",
			"already_claimed",
		})
		expect(RefusalCodes.byAction.SetSettings).toEqual({ "not_ready" })
	end)
end)
