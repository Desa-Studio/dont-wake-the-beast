--!strict
-- Tests for the shape of what a client sends (E09): every argument of every action spoiled one at a
-- time. All of it is a bad_request that changes nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local Samples = require(ReplicatedStorage.Tests.security.Samples)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local Snapshot = require(ReplicatedStorage.Tests.security.Snapshot)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Args = Samples.Args

local BAD_REQUEST = { ok = false, code = "bad_request" }
-- What no argument of any action takes, by name so that a failure says which.
local WRONG: { [string]: unknown } = {
	text = "not an id!",
	["empty text"] = "",
	["long text"] = string.rep("a", 65),
	["a fraction"] = 1.5,
	NaN = 0 / 0,
	infinity = math.huge,
	["less than any number"] = -math.huge,
	["an empty table"] = {},
	["a table"] = { 1, 2, 3 },
}
-- Every numeric argument with what lies just outside its range.
local OUT_OF_RANGE: { [string]: { [string]: { number } } } = {
	SellBeast = { index = { 0, -1, 31, 2 ^ 31 } },
	ResolveFullPen = { index = { -1, 31, 2 ^ 31 } },
	DreamBed = { index = { 0, -1, 31, 2 ^ 31 } },
	CalmStart = { targetUserId = { 0, -1, 2 ^ 53 + 2 } },
	BuyFromPeddler = { visit = { 0, -1, 2 ^ 53 + 2 }, shelf = { 0, -1, 4, 2 ^ 31 } },
	ClaimGoal = { goal = { 0, -1, #Goals.List + #Goals.Big + #Goals.Errands + 1, 2 ^ 31 } },
	PopBubble = { bubble = { 0, -1, 2 ^ 53 + 2 } },
}

local h: ServerHarness.Harness
local scene: Scene.Scene
local sent: number

-- Sends `args` to `name` as a client would and expects a bad_request; `what` says what was wrong.
local function expectBad(name: string, args: unknown, what: string)
	sent += 1
	local answer = h.ctx.NetRouter.dispatch(scene.session, name, args, `bad-{sent}`)
	expect({ name, what, answer }).toEqual({ name, what, BAD_REQUEST })
end

-- The sample of `name` with `value` in the argument `field`.
local function spoiled(name: string, field: unknown, value: unknown): Args
	-- Reason: a client may send any key, also one that is not text.
	local args = table.clone(Samples.args[name]) :: { [any]: unknown }
	args[field] = value
	return args :: any
end

beforeEach(function()
	-- As in Mayhem.spec: a long run without yielding is stopped.
	task.wait()
	jest.resetModules()
	h = ServerHarness.boot()
	sent = 0
	scene = Scene.enter(h, {
		saved = { coins = 1e9, speed = 1e6, beasts = { { species = "meadow_common" } } },
		arrange = function(): Scene.Args
			return {}
		end,
	})
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("The samples", function()
	it("have every argument of every action, and the server takes them", function()
		for name, action in Actions do
			local args = assert(Samples.args[name], `expected a sample of {name}`)
			for field in action.args do
				expect({ name, field, args[field] ~= nil }).toEqual({ name, field, true })
			end
			local answer = ServerHarness.act(h, scene.session, name, args)
			expect({ name, answer }).never.toEqual({ name, BAD_REQUEST })
		end
	end)
end)

describe("Arguments that make no sense", function()
	it("refuses a wrong type in every argument of every action", function()
		local before = Snapshot.of(h)
		for name, args in Samples.args do
			for field, value in args do
				for what, wrong in WRONG do
					expectBad(name, spoiled(name, field, wrong), `{field}: {what}`)
				end
				local other: unknown = if type(value) == "boolean" then 1 else true
				expectBad(name, spoiled(name, field, other), `{field}: {tostring(other)}`)
				if not table.find(Samples.optional[name] or {}, field) then
					expectBad(name, spoiled(name, field, nil), `{field}: nil`)
				end
			end
		end
		expect(Snapshot.of(h)).toEqual(before)
	end)

	it("refuses an argument nobody declared", function()
		local before = Snapshot.of(h)
		for name in Actions do
			for _, extra in { "coins", "userId", "", 1, true } :: { unknown } do
				expectBad(name, spoiled(name, extra, 1), `extra {tostring(extra)}`)
			end
		end
		expect(Snapshot.of(h)).toEqual(before)
	end)

	it("refuses a number out of range", function()
		local before = Snapshot.of(h)
		for name, args in Samples.args do
			for field, value in args do
				if type(value) == "number" then
					for _, wrong in OUT_OF_RANGE[name][field] do
						expectBad(name, spoiled(name, field, wrong), `{field}: {wrong}`)
					end
				end
			end
		end
		expect(Snapshot.of(h)).toEqual(before)
	end)
end)

describe("Requests that are not well formed", function()
	it("refuses a mutating action without an opId", function()
		local before = Snapshot.of(h)
		local wrong: { [string]: unknown } = {
			text = "not an id!",
			empty = "",
			long = string.rep("a", 65),
			number = 7,
			table = {},
			-- `none` stands for nil, which a table does not hold.
			none = false,
		}
		for name, action in Actions do
			for what, value in if action.mutating then wrong else {} do
				local opId = if what == "none" then nil else value
				local answer =
					h.ctx.NetRouter.dispatch(scene.session, name, Samples.args[name], opId)
				expect({ name, what, answer }).toEqual({ name, what, BAD_REQUEST })
			end
		end
		expect(Snapshot.of(h)).toEqual(before)
	end)

	it("refuses arguments that are not a table and actions that do not exist", function()
		local before = Snapshot.of(h)
		for name in Actions do
			for _, args in { "", 1, true } :: { unknown } do
				expectBad(name, args, `args: {tostring(args)}`)
			end
			expectBad(name, nil, "args: nil")
		end
		for _, name in { "CollectCoins", "GiveCoins", "ping", "", "__index" } do
			expectBad(name, {}, "no such action")
		end
		expect(Snapshot.of(h)).toEqual(before)
	end)
end)
