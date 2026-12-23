--!strict
-- Tests for the places of a plot that do something to whoever stands on them: the delivery zone and
-- the collect plate are 6 studs deep, and a player may run across them without stopping.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER = 8000000001
-- The fastest anybody runs, in studs per second, and the time of a frame of the server.
local TOP_SPEED = MovementConfig.BaseWalkSpeed * MovementConfig.MaxFactor
local FRAME_SECONDS = 1 / 60
-- How far before and after the centre the run goes, and in how many places the checks may fall.
local RUN_UP = 12
local STARTS = 10

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- Runs the player of `session` across `center` at the top speed, from `late` studs further back.
local function runAcross(session: Context.Session, center: WorldLayout.Point, late: number)
	local from = center.z - RUN_UP - late
	CartSteps.teleport(h, session, Vector3.new(center.x, 3, from))
	for z = from, center.z + RUN_UP, TOP_SPEED * FRAME_SECONDS do
		ServerHarness.moveTo(h, session.player, Vector3.new(center.x, 3, z))
		ServerHarness.step(h, FRAME_SECONDS)
	end
end

describe("Running across a plot at full speed", function()
	it("delivers in the zone, whenever the checks of the server fall", function()
		local _, session = PenSteps.seeded(h, USER, {})
		local missed = {}
		for late = 1, STARTS do
			CartSteps.capture(h, session)
			runAcross(session, CartSteps.plotOf(h, session).delivery.center, late)
			if #h.ctx.Trip.cargoOf(session) > 0 then
				table.insert(missed, late)
				CartSteps.home(h, session)
			end
		end
		expect(missed).toEqual({})
	end)

	it("collects on the plate, whenever the checks of the server fall", function()
		local beasts = PenSteps.beasts(1, "meadow_epic")
		local _, session = PenSteps.seeded(h, USER, { beasts = beasts })
		local missed = {}
		for late = 1, STARTS do
			local before = h.ctx.Wallet.balanceOf(session)
			runAcross(session, CartSteps.plotOf(h, session).plate.center, late)
			if h.ctx.Wallet.balanceOf(session) == before then
				table.insert(missed, late)
			end
		end
		expect(missed).toEqual({})
	end)
end)
