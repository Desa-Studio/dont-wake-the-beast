--!strict
-- Tests for Companions: the server says on each Player which beast of their pen follows them, when it goes
-- away and when it sleeps, and lets them choose another one of theirs (spec 007, M1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Companions)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local A = 8000000001
local NAMES = Config.Attributes
local PEN = {
	{ species = "meadow_common", mutation = "Shadow" },
	{ species = "meadow_epic" },
	{ species = "meadow_common" },
}

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function keyOf(player: Player): unknown
	return player:GetAttribute(NAMES.Key)
end

local function moodOf(player: Player): unknown
	return player:GetAttribute(NAMES.Mood)
end

describe("Who follows a player", function()
	it("is the best beast of their pen, for every client", function()
		local player = PenSteps.seeded(h, A, { beasts = PEN })

		expect(keyOf(player)).toBe("meadow_epic")
		expect(moodOf(player)).toBeNil()
	end)

	it("is nobody while the pen is empty, and the first beast from then on", function()
		local player, session = PenSteps.seeded(h, A, {})
		expect(keyOf(player)).toBeNil()

		h.ctx.Pen.admit(session, { species = "meadow_common", mutation = "Golden" })

		expect(keyOf(player)).toBe("meadow_common:Golden")
	end)

	it("changes for a better one that arrives", function()
		local player, session = PenSteps.seeded(h, A, { beasts = PEN })

		h.ctx.Pen.admit(session, { species = "meadow_epic", mutation = "Crystal" })

		expect(keyOf(player)).toBe("meadow_epic:Crystal")
	end)

	it("is another one once it is sold", function()
		local player, session = PenSteps.seeded(h, A, { beasts = PEN })

		h.ctx.Pen.sell(session, 2, { species = "meadow_epic" })

		expect(keyOf(player)).toBe("meadow_common:Shadow")
	end)
end)

describe("The one a player chooses", function()
	it("follows them, and goes on when a better one arrives", function()
		local player, session = PenSteps.seeded(h, A, { beasts = PEN })
		local wanted = { species = "meadow_common", mutation = "Shadow" }

		expect(ServerHarness.act(h, session, "SetCompanion", wanted).ok).toBe(true)
		expect(keyOf(player)).toBe("meadow_common:Shadow")
		h.ctx.Pen.admit(session, { species = "meadow_epic", mutation = "Crystal" })

		expect(keyOf(player)).toBe("meadow_common:Shadow")
	end)

	it("is the best again once it is sold, also after one like it comes", function()
		local player, session = PenSteps.seeded(h, A, { beasts = PEN })
		local wanted = { species = "meadow_common", mutation = "Shadow" } :: any
		ServerHarness.act(h, session, "SetCompanion", wanted)

		h.ctx.Pen.sell(session, 1, wanted)
		expect(keyOf(player)).toBe("meadow_epic")
		h.ctx.Pen.admit(session, wanted)

		expect(keyOf(player)).toBe("meadow_epic")
	end)

	it("lets a better one take over when it was the best", function()
		local player, session = PenSteps.seeded(h, A, { beasts = PEN })
		ServerHarness.act(h, session, "SetCompanion", { species = "meadow_epic" })

		h.ctx.Pen.admit(session, { species = "meadow_epic", mutation = "Crystal" })

		expect(keyOf(player)).toBe("meadow_epic:Crystal")
	end)

	it("is never one they do not have, and nothing changes", function()
		local player, session = PenSteps.seeded(h, A, { beasts = PEN })
		PenSteps.seeded(h, A + 1, { beasts = PenSteps.beasts(1, "meadow_rare") })

		local answer = ServerHarness.act(h, session, "SetCompanion", { species = "meadow_rare" })

		expect(answer).toEqual({ ok = false, code = "no_such_beast" })
		expect(keyOf(player)).toBe("meadow_epic")
	end)
end)

describe("The choice of a player", function()
	it("is there the next time they enter", function()
		local player = PenSteps.seeded(h, A, { beasts = PEN, companion = "meadow_common:Shadow" })

		expect(keyOf(player)).toBe("meadow_common:Shadow")
	end)

	it("is saved, and so is going back to the best", function()
		local player, session = PenSteps.seeded(h, A, { beasts = PEN })
		ServerHarness.act(h, session, "SetCompanion", { species = "meadow_common" })
		h.players:leave(player)
		expect(PenSteps.saved(h, A).companion).toBe("meadow_common")

		local other, theirs =
			PenSteps.seeded(h, A + 1, { beasts = PEN, companion = "meadow_common" })
		ServerHarness.act(h, theirs, "SetCompanion", { species = "meadow_epic" })
		h.players:leave(other)
		expect(PenSteps.saved(h, A + 1).companion).toBe("")
	end)

	it("is forgotten when the saved one is not in the pen any more", function()
		local player = PenSteps.seeded(h, A, { beasts = PEN, companion = "swamp_epic" })

		expect(keyOf(player)).toBe("meadow_epic")
		h.players:leave(player)
		expect(PenSteps.saved(h, A).companion).toBe("")
	end)
end)

describe("The mood of a companion", function()
	it("is away from the capture to the pen, which it cheers", function()
		local player, session = PenSteps.seeded(h, A, { beasts = PEN })
		expect(player:GetAttribute(NAMES.Cheers)).toBe(0)

		PenSteps.carry(h, player, session)
		expect(moodOf(player)).toBe("Away")
		PenSteps.home(h, player, session)

		expect(moodOf(player)).toBeNil()
		expect(player:GetAttribute(NAMES.Cheers)).toBe(1)
	end)

	it("is away while the cart is out", function()
		local player, session = CartSteps.enter(h, A, { beasts = PEN })
		expect(moodOf(player)).toBe("Away")

		CartSteps.toPlot(h, session)
		expect(ServerHarness.act(h, session, "CartPark", {}).ok).toBe(true)

		expect(moodOf(player)).toBeNil()
	end)

	it("is asleep while the player trains", function()
		local player, session = PenSteps.seeded(h, A, { beasts = PEN })
		local spot = CartSteps.plotOf(h, session).treadmill
		CartSteps.teleport(h, session, Vector3.new(spot.x, 3, spot.z))

		expect(ServerHarness.act(h, session, "TreadmillMount", {}).ok).toBe(true)
		expect(moodOf(player)).toBe("Asleep")
		ServerHarness.act(h, session, "TreadmillDismount", {})

		expect(moodOf(player)).toBeNil()
	end)
end)
