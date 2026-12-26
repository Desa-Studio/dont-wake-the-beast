--!strict
-- Tests for NetClient: an intent goes out with a fresh opId and comes back as a result.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Schema = require(ReplicatedStorage.Shared.Infra.Net.Schema)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Sent = { name: string, args: Context.ActionArgs, opId: string }

local SERVER_ERROR = { ok = false, code = "server_error" }

local NetClient: ClientContext.NetClientController
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
local sent: { Sent }
-- What the fake server does with a call: its return travels back, and it may throw.
local respond: () -> unknown
-- What NetClient listens to the notices of the server with.
local noticeListener: ((payload: unknown) -> ())?

local function respondWith(answer: unknown)
	respond = function()
		return answer
	end
end

local function boot()
	local deps: ClientContext.ClientDeps = {
		net = {
			invokeAction = function(name: string, args: Context.ActionArgs, opId: string): unknown
				table.insert(sent, { name = name, args = args, opId = opId })
				return respond()
			end,
			onState = function()
				return function() end
			end,
			onNotice = function(listener: (payload: unknown) -> ())
				noticeListener = listener
				return function() end
			end,
		},
	}
	Lifecycle.run({ NetClient }, deps)
end

beforeEach(function()
	-- The controller keeps its state in the module, so every test loads a fresh copy.
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	NetClient = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.NetClient)
	sent = {}
	noticeListener = nil
	respondWith({ ok = true, value = 3 })
	boot()
end)

describe("NetClient.request on the way out", function()
	it("sends the action with its arguments and a well-formed opId", function()
		NetClient.request("Feed", { amount = 2 })

		expect(#sent).toBe(1)
		expect(sent[1].name).toBe("Feed")
		expect(sent[1].args).toEqual({ amount = 2 })
		expect(Schema.opId(sent[1].opId)).toBe(true)
	end)

	it("sends an empty table when the action takes no arguments", function()
		NetClient.request("Ping")

		expect(sent[1].args).toEqual({})
	end)

	it("gives every request its own opId", function()
		NetClient.request("Ping")
		NetClient.request("Ping")

		expect(sent[1].opId).never.toBe(sent[2].opId)
	end)
end)

describe("NetClient.request on the way back", function()
	it("returns what the server answered", function()
		expect(NetClient.request("Ping")).toEqual({ ok = true, value = 3 })

		respondWith({ ok = false, code = "rate_limited" })
		expect(NetClient.request("Ping")).toEqual({ ok = false, code = "rate_limited" })
	end)

	it("returns server_error and logs when the call fails", function()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		respond = function(): unknown
			error("the server went away")
		end

		expect(NetClient.request("Ping")).toEqual(SERVER_ERROR)
		expect(warn).toHaveBeenCalledTimes(1)
	end)

	it("returns server_error when the answer is not a result", function()
		jest.spyOn(Log, "warn").mockImplementation(function() end)

		respondWith(nil)
		expect(NetClient.request("Ping")).toEqual(SERVER_ERROR)
		respondWith("ok")
		expect(NetClient.request("Ping")).toEqual(SERVER_ERROR)
		respondWith({ ok = false })
		expect(NetClient.request("Ping")).toEqual(SERVER_ERROR)
	end)
end)

-- Delivers `payload` the way the server's Notice event would.
local function notify(payload: unknown)
	local listener = noticeListener
	assert(listener, "expected NetClient to listen to the notices")
	listener(payload)
end

describe("NetClient.Noticed", function()
	it("fires Noticed with a bump notice the server sent", function()
		local heard: { unknown } = {}
		NetClient.Noticed:Connect(function(notice)
			table.insert(heard, notice)
		end)

		notify({ kind = "bump", hazard = "pothole" })

		expect(heard).toEqual({ { kind = "bump", hazard = "pothole" } })
	end)

	it("hands on how a trip ended, and nothing of one that is not whole", function()
		local heard: { unknown } = {}
		NetClient.Noticed:Connect(function(notice)
			table.insert(heard, notice)
		end)
		local whole = {
			{ kind = "lost", cause = "rams", count = 1, speed = 50 },
			{ kind = "lost", cause = "holes", count = 3, speed = 0 },
			{ kind = "lost", cause = "rocks", count = 1, speed = 0 },
			{ kind = "close", seconds = 2, coins = 30 },
			{ kind = "saved" },
			{ kind = "watch", obstacle = "mud" },
			{ kind = "watch", obstacle = "noise" },
		}
		for _, notice in whole do
			notify(notice)
		end
		notify({ kind = "lost", cause = "ghosts", count = 1, speed = 50 })
		notify({ kind = "lost", cause = "rams", count = 1, speed = 0 / 0 })
		notify({ kind = "close", seconds = 2.5, coins = 30 })

		expect(heard).toEqual(whole)
	end)
end)

describe("NetClient.Noticed of two players", function()
	it("hands on who helped whom, and nothing of one that is not whole", function()
		local heard: { unknown } = {}
		NetClient.Noticed:Connect(function(notice)
			table.insert(heard, notice)
		end)
		local whole = {
			{ kind = "helped", name = "Kid2", isLast = true },
			{ kind = "thanked", name = "Kid1", coins = 0 },
			{ kind = "rescue", helper = "Kid2", carrier = "Kid1", species = "meadow_rare" },
		}
		for _, notice in whole do
			notify(notice)
		end
		notify({ kind = "helped", name = 7, isLast = true })
		notify({ kind = "helped", name = "Kid2" })
		notify({ kind = "thanked", name = "Kid1", coins = -1 })
		notify({ kind = "rescue", helper = "Kid2", carrier = 1, species = "meadow_rare" })

		expect(heard).toEqual(whole)
	end)
end)

describe("NetClient.Noticed and what it does not know", function()
	it("ignores a notice that is not a known kind or hazard", function()
		local heard = 0
		NetClient.Noticed:Connect(function()
			heard += 1
		end)

		notify({ kind = "bump", hazard = "lava" })
		notify("bump")
		notify({ kind = "shout", hazard = "rock" })
		notify({ kind = "watch", obstacle = "lava" })

		expect(heard).toBe(0)
	end)
end)
