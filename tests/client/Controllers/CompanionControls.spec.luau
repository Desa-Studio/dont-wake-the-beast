--!strict
-- Tests for CompanionControls: which beast of the own pen follows the player, as the server says on their
-- Player, and the request for another one (spec 007, M1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Companions)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local KEY = Config.Attributes.Key
local GOLDEN = { species = "meadow_common", mutation = "Golden" } :: any

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local me: Instance

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	me = Instance.new("Folder")
	me.Parent = harness.serverRoot
	me:SetAttribute(KEY, "meadow_epic")
	harness.players[harness.userId] = me
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

describe("CompanionControls", function()
	it("says who follows, and tells when it is another one", function()
		local told = 0
		ctx.CompanionControls.Changed:Connect(function()
			told += 1
		end)
		expect(ctx.CompanionControls.current()).toBe("meadow_epic")

		me:SetAttribute(KEY, "meadow_common:Golden")
		task.wait()

		expect(ctx.CompanionControls.current()).toBe("meadow_common:Golden")
		expect(told).toBe(1)
	end)

	it("asks once for the one the player presses, whatever its size", function()
		harness.answers.SetCompanion = function(): unknown
			task.wait()
			return { ok = true, value = true }
		end
		local large = table.clone(GOLDEN)
		large.size = "Large"

		ctx.CompanionControls.choose(large)
		ctx.CompanionControls.choose(large)

		expect(ctx.CompanionControls.waiting()).toBe("meadow_common:Golden")
		expect(#harness.sent).toBe(1)
		expect(harness.sent[1].name).toBe("SetCompanion")
		expect(harness.sent[1].args).toEqual({ species = "meadow_common", mutation = "Golden" })
		task.wait()
		task.wait()
		expect(ctx.CompanionControls.waiting()).toBeNil()
	end)
end)

describe("A choice that changes nothing", function()
	it("does not ask for the one that follows already", function()
		ctx.CompanionControls.choose({ species = "meadow_epic" })

		expect(#harness.sent).toBe(0)
	end)

	it("tells the code of a refusal", function()
		local codes = {}
		ctx.CompanionControls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)
		harness.answers.SetCompanion = function(): unknown
			return { ok = false, code = "no_such_beast" }
		end

		ctx.CompanionControls.choose(GOLDEN)
		task.wait()

		expect(codes).toEqual({ "no_such_beast" })
	end)

	it("waits no more after a refusal", function()
		harness.answers.SetCompanion = function(): unknown
			return { ok = false, code = "no_such_beast" }
		end

		ctx.CompanionControls.choose(GOLDEN)
		task.wait()

		expect(ctx.CompanionControls.waiting()).toBeNil()
	end)
end)
