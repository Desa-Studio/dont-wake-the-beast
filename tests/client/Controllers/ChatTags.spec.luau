--!strict
-- Tests for ChatTags: the tag the server gave a player goes before their name in the chat.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ShopConfig = require(ReplicatedStorage.Shared.Config.Shop)
local ChatPrefix = require(ReplicatedStorage.Shared.Infra.ChatPrefix)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local TAGGED = 7
local UNTAGGED = 8

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.chatTags[TAGGED] = "VIP"
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- What the chat shows before a message of the player `userId`, or of the system without one;
-- nil when it stays as it is.
local function prefixOf(userId: number?): string?
	local source = if userId then { UserId = userId } else nil
	-- Reason: a test cannot create a real TextChatMessage; only these fields are read.
	local message = ({ PrefixText = "Ann:", TextSource = source } :: any) :: TextChatMessage
	local set = assert(harness.chatPrefix, "ChatTags did not set the prefix of the chat")
	local properties = ChatPrefix.propertiesOf(message, set)
	return if properties then properties.PrefixText else nil
end

describe("ChatTags", function()
	it("puts VIP before the name", function()
		local expected = `<font color="{ShopConfig.VipTagColor}">[VIP]</font> Ann:`
		expect(prefixOf(TAGGED)).toBe(expected)
	end)

	it("leaves other messages alone", function()
		expect(prefixOf(UNTAGGED)).toBeNil()
	end)

	it("leaves a system message alone", function()
		expect(prefixOf(nil)).toBeNil()
	end)

	it("drops the tag once the player loses it", function()
		harness.chatTags[TAGGED] = nil
		expect(prefixOf(TAGGED)).toBeNil()
	end)
end)
