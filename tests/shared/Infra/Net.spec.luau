--!strict
-- Tests for Net: the remotes it creates and where each side finds them. What travels through
-- them between a real client and the server is checked by playing, not here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Net = require(ReplicatedStorage.Shared.Infra.Net)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local Schema = require(ReplicatedStorage.Shared.Infra.Net.Schema)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The remotes live under the module itself, next to Actions and Schema.
local HOME: Instance = ReplicatedStorage.Shared.Infra.Net

-- What was under the module before the test: the place under test may have booted its own Main.
local before: { Instance }

-- Returns what the test added under the module.
local function created(): { Instance }
	local added = {}
	for _, child in HOME:GetChildren() do
		if not table.find(before, child) then
			table.insert(added, child)
		end
	end
	return added
end

beforeEach(function()
	before = HOME:GetChildren()
end)

afterEach(function()
	for _, child in created() do
		child:Destroy()
	end
end)

describe("Net", function()
	it("creates the Action function and the State and Notice events for the server", function()
		Net.server()

		local classes: { [string]: string } = {}
		for _, child in created() do
			classes[child.Name] = child.ClassName
		end
		expect(classes).toEqual({
			Action = "RemoteFunction",
			State = "RemoteEvent",
			Notice = "RemoteEvent",
		})
	end)

	it("hands the client the remotes the server created", function()
		Net.server()

		local transport = Net.client()

		expect(type(transport.invokeAction)).toBe("function")
		expect(type(transport.onState)).toBe("function")
		expect(type(transport.onNotice)).toBe("function")
	end)
end)

describe("Net actions of the trip", function()
	it("declares CalmStart, CalmCancel and SprintSet with their schema and rate", function()
		local calmStart = Actions.CalmStart
		expect((Schema.check(calmStart.args, {}))).toBe(true)
		expect((Schema.check(calmStart.args, { targetUserId = 148009906 }))).toBe(true)
		expect((Schema.check(calmStart.args, { targetUserId = 0 }))).toBe(false)
		expect((Schema.check(calmStart.args, { targetUserId = 1.5 }))).toBe(false)
		expect((Schema.check(Actions.CalmCancel.args, {}))).toBe(true)
		expect((Schema.check(Actions.SprintSet.args, { on = true }))).toBe(true)
		expect((Schema.check(Actions.SprintSet.args, {}))).toBe(false)
		expect(calmStart.mutating).toBe(true)
		expect(Actions.SprintSet.mutating).toBe(false)
		expect(calmStart.rate).toEqual({ 2, 2 })
	end)
end)
