--!strict
-- Tests for the authority of the server (E09): whatever a modified client asks for, it gets a refusal
-- with a name, and nothing changes for them nor for their neighbour.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local RefusalCodes = require(ReplicatedStorage.Shared.Infra.Net.RefusalCodes)
local Attacks = require(ReplicatedStorage.Tests.security.Attacks)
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

-- What a session that is not ready gets, from any action: it needs no attack of the list, but for the
-- actions whose handler gives it to a ready player too.
local NOT_READY = "not_ready"
local OWN_NOT_READY: { [string]: true } = { BuyPass = true, TreadmillMount = true }

local h: ServerHarness.Harness

beforeEach(function()
	-- As in Mayhem.spec: a long run without yielding is stopped.
	task.wait()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("A modified client", function()
	for _, attack in Attacks.all do
		it(`refuses {attack.name} and changes nothing`, function()
			local scene = Scene.enter(h, attack)
			local args = attack.arrange(scene)
			local before, writes = Snapshot.of(h), Snapshot.listen(h)

			local answer = ServerHarness.act(h, scene.session, attack.action, args)

			expect(answer).toEqual({ ok = false, code = attack.code })
			expect(Snapshot.of(h)).toEqual(before)
			expect(writes).toEqual({})
		end)
	end

	it("refuses every action of a player whose profile is not loaded", function()
		local player = h.players:join(Scene.ATTACKER)
		local session = assert(h.ctx.PlayerSession.get(player), "expected a session")
		local before, writes = Snapshot.of(h), Snapshot.listen(h)

		for name in Actions do
			local answer = ServerHarness.act(h, session, name, Samples.args[name])
			expect({ name, answer }).toEqual({ name, { ok = false, code = NOT_READY } })
		end

		expect(Snapshot.of(h)).toEqual(before)
		expect(writes).toEqual({})
	end)
end)

describe("A hold in progress", function()
	it("goes on through the captures that are refused", function()
		local scene = Scene.enter(h, { arrange = Scene.none })
		local beast = { beastId = Scene.sleeper(scene) }
		local half = TripConfig.CaptureHoldSeconds / 2
		Scene.must(scene, "CaptureStart", beast)
		h.clock:advance(half)

		local other = ServerHarness.act(h, scene.session, "CaptureStart", { beastId = "nobody" })
		local early = ServerHarness.act(h, scene.session, "CaptureFinish", beast)
		h.clock:advance(half)

		expect({ other, early }).toEqual({
			{ ok = false, code = "not_available" },
			{ ok = false, code = "too_soon" },
		})
		expect(ServerHarness.act(h, scene.session, "CaptureFinish", beast).ok).toBe(true)
	end)
end)

describe("The list of attacks", function()
	it("has an attack for every action", function()
		local attacked: { [string]: true } = {}
		for _, attack in Attacks.all do
			attacked[attack.action] = true
		end
		for name in Actions do
			expect({ name, attacked[name] == true }).toEqual({ name, true })
		end
	end)

	it("has an attack for every code of RefusalCodes", function()
		local seen: { [string]: true } = {}
		for _, attack in Attacks.all do
			seen[`{attack.action} {attack.code}`] = true
		end
		for name, codes in RefusalCodes.byAction do
			for _, code in codes do
				local pair = `{name} {code}`
				-- Without a loaded profile every action gets this one: the test above.
				local isCommon = code == NOT_READY and not OWN_NOT_READY[name]
				local isCovered = seen[pair] or isCommon
				local isExcused = Attacks.unreachable[pair] ~= nil
				expect({ pair, isCovered ~= isExcused }).toEqual({ pair, true })
			end
		end
	end)

	it("answers only codes of RefusalCodes", function()
		for _, attack in Attacks.all do
			-- What the router refuses before the handler is common to every action.
			local codes = if attack.code == "bad_request"
				then RefusalCodes.common
				else RefusalCodes.byAction[attack.action]
			local isListed = table.find(codes, attack.code) ~= nil
			expect({ attack.action, attack.code, isListed }).toEqual({
				attack.action,
				attack.code,
				true,
			})
		end
	end)
end)
