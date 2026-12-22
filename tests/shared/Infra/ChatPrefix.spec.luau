--!strict
-- Tests for ChatPrefix: what a chat message shows before the name of who wrote it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ChatPrefix = require(ReplicatedStorage.Shared.Infra.ChatPrefix)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- A message of the player `userId`, or of the system without one.
local function message(userId: number?): TextChatMessage
	local source = if userId then { UserId = userId } else nil
	-- Reason: a test cannot create a real TextChatMessage; only these fields are read.
	return ({ PrefixText = "Ann:", TextSource = source } :: any) :: TextChatMessage
end

local function star(userId: number, prefix: string): string?
	return if userId == 7 then `* {prefix}` else nil
end

describe("ChatPrefix.propertiesOf", function()
	it("puts what it is given before the name", function()
		local properties = assert(ChatPrefix.propertiesOf(message(7), star), "expected a prefix")
		expect(properties.PrefixText).toBe("* Ann:")
	end)

	it("leaves the messages of the others and of the system alone", function()
		expect(ChatPrefix.propertiesOf(message(8), star)).toBeNil()
		expect(ChatPrefix.propertiesOf(message(nil), star)).toBeNil()
	end)
end)
