--!strict
-- Tests for GuardPoseRules: how the mother wakes up while the camera looks back, how she comes out on one
-- side as she gets near, and how far her shadow goes ahead of her (spec 009, L).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Look = require(ReplicatedStorage.Shared.Config.GuardLook)
local Guards = require(ReplicatedStorage.Shared.Config.Guards)
local GuardPoseRules = require(ReplicatedStorage.Shared.Rules.GuardPoseRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("GuardPoseRules.waking", function()
	it("sleeps, opens an eye and stands up, before she may run", function()
		expect(GuardPoseRules.waking(0)).toBe("Asleep")
		expect(GuardPoseRules.waking(Look.Waking.PeekAt)).toBe("Peek")
		expect(GuardPoseRules.waking(Look.Waking.UpAt)).toBe("Up")
		expect(Look.Waking.UpAt < Guards.LeastRiseSeconds).toBe(true)
	end)
end)

describe("GuardPoseRules.glance", function()
	it("turns to her and back in less than a second, and before she may run", function()
		local glance = Look.Glance
		local ends = glance.From + glance.In + glance.Hold + glance.Out
		expect(ends < 1 and ends <= Guards.LeastRiseSeconds).toBe(true)
		expect(GuardPoseRules.glance(0)).toBe(0)
		expect(GuardPoseRules.glance(glance.From + glance.In / 2)).toBeCloseTo(0.5)
		expect(GuardPoseRules.glance(glance.From + glance.In + 0.01)).toBe(1)
		expect(GuardPoseRules.glance(ends)).toBe(0)
		expect(GuardPoseRules.glance(ends + 5)).toBe(0)
	end)

	it("sees her get up", function()
		expect(GuardPoseRules.glance(Look.Waking.UpAt)).toBe(1)
	end)
end)

describe("GuardPoseRules.aside", function()
	it("is right behind them while far, and all the way out once she may bite", function()
		expect(GuardPoseRules.aside(Look.Aside.From + 1)).toBe(0)
		expect(GuardPoseRules.aside(Guards.ReachStuds)).toBe(1)
		expect(GuardPoseRules.aside(0)).toBe(1)
		local half = GuardPoseRules.aside((Look.Aside.From + Look.Aside.Full) / 2)
		expect(half > 0.3 and half < 0.7).toBe(true)
	end)
end)

-- The mothers of the game, from the narrowest to the widest and the longest, as big as they are drawn.
local SIZES: { Vector3 } = {
	Vector3.new(2.6, 4.4, 6.4),
	Vector3.new(7.7, 8.6, 13.6),
	Vector3.new(9.1, 10.9, 11.7),
	Vector3.new(4.7, 10.3, 16.3),
	Vector3.new(2.9, 5.9, 12.9),
}

describe("GuardPoseRules.timesFor", function()
	it(
		"makes her big, but no bigger than fits beside the player, and always bigger than her beast",
		function()
			expect(GuardPoseRules.timesFor(SIZES[1])).toBe(Look.Times)
			for _, size in SIZES do
				local times = GuardPoseRules.timesFor(size)
				expect(times >= Look.LeastTimes and times <= Look.Times).toBe(true)
				local fits = size.X * times <= Look.MostWide + 0.01
					and size.Y * times <= Look.MostTall + 0.01
					and size.Z * times <= Look.MostLong + 0.01
				expect(fits or times == Look.LeastTimes).toBe(true)
			end
		end
	)
end)

describe("GuardPoseRules beside the player", function()
	-- Where Roblox has the camera of who does not touch the zoom: so far behind them.
	local CAMERA = 12
	it("leaves the camera clear, however wide she is", function()
		for _, size in SIZES do
			local big = size * GuardPoseRules.timesFor(size)
			-- What is left between the camera, right behind the player, and her side; and she still shows.
			expect(GuardPoseRules.sideFor(big.X) - big.X / 2 >= 4).toBe(true)
			expect(GuardPoseRules.sideFor(big.X) <= 11).toBe(true)
		end
	end)

	it("is all the way out before her head passes the camera", function()
		for _, size in SIZES do
			local long = size.Z * GuardPoseRules.timesFor(size)
			for gap = Look.Aside.From, Guards.ReachStuds, -0.5 do
				local head = GuardPoseRules.behind(gap, long) - long / 2
				if head < CAMERA - 1 then
					expect(GuardPoseRules.aside(gap) > 0.85).toBe(true)
				end
			end
		end
	end)

	it("shows her head ahead of the player at the end, and never her whole body", function()
		for _, size in SIZES do
			local long = size.Z * GuardPoseRules.timesFor(size)
			local middle = GuardPoseRules.behind(Guards.ReachStuds, long)
			expect(middle > 0 and middle < long / 2 + 1).toBe(true)
		end
	end)
end)

describe("GuardPoseRules.fit", function()
	local SIZE = Vector3.new(6, 8, 14)
	-- She runs to +Z behind a player at 0, 0 and goes out to +X.
	local function fit(solids: { WorldLayout.Zone }, behind: number): number
		return GuardPoseRules.fit({
			prey = Vector3.zero,
			along = Vector3.zAxis,
			out = Vector3.xAxis,
			behind = behind,
			size = SIZE,
		}, 8, solids)
	end

	it("goes all the way out where nothing stands", function()
		expect(fit({}, 7)).toBe(8)
		expect(GuardPoseRules.clearBehind(7, 8, SIZE)).toBe(7)
	end)

	it("comes in by what a rock takes, and falls back so as not to cover them", function()
		-- From x = 7 on there is rock beside her.
		local rock = { center = { x = 12, z = -7 }, size = { x = 10, z = 6 } }
		local aside = fit({ rock }, 3)
		expect(aside + SIZE.X / 2 <= 7).toBe(true)
		expect(aside > 2).toBe(true)
		expect(GuardPoseRules.clearBehind(3, aside, SIZE) >= SIZE.Z / 2 + 1).toBe(true)
	end)

	it("sees what comes ahead of her, and stays right behind them with nowhere to go", function()
		local ahead = { center = { x = 8, z = 8 }, size = { x = 4, z = 4 } }
		expect(fit({ ahead }, 7) < 8).toBe(true)
		local all = { center = { x = 0, z = 0 }, size = { x = 90, z = 90 } }
		expect(fit({ all }, 7)).toBe(0)
	end)
end)

describe("GuardPoseRules.glanceFrom", function()
	it("has her whole in the frame, from far enough for her size", function()
		for _, size in SIZES do
			local big = size * GuardPoseRules.timesFor(size)
			local far = GuardPoseRules.glanceFrom(big.Y, big.Z) - big.Z / 2
			-- The camera of Roblox sees 35 degrees up and down.
			local top = math.deg(math.atan2(big.Y - Look.Glance.Up, far))
			local tilt =
				math.deg(math.atan2(big.Y * Look.Glance.At - Look.Glance.Up, far + big.Z / 2))
			expect(top - tilt < 35).toBe(true)
		end
	end)
end)

describe("GuardPoseRules.behind", function()
	it("shows her nearer than she is at the end, and never ahead of them", function()
		expect(GuardPoseRules.behind(Look.Aside.From + 5, 10.8)).toBe(Look.Aside.From + 5)
		-- As near as that the camera, some 12 studs behind them, has her in front of it.
		expect(GuardPoseRules.behind(Guards.NearStuds, 10.8) < 11).toBe(true)
		local last = math.huge
		for gap = Look.Aside.From, 0, -1 do
			local behind = GuardPoseRules.behind(gap, 10.8)
			expect(behind >= 0 and behind <= last).toBe(true)
			last = behind
		end
	end)
end)

describe("GuardPoseRules.coverOf", function()
	local PREY, CAMERA = Vector3.zero, Vector3.new(0, 8, -14)

	-- How see-through one is at `at` who looks to +Z.
	local function cover(at: Vector3, size: Vector3): number
		return GuardPoseRules.coverOf(at, Vector3.zAxis, size, PREY, CAMERA)
	end

	it("lets them see through her while she is between them and their camera", function()
		expect(cover(Vector3.new(0, 0, -5), Vector3.new(6, 9, 12))).toBe(Look.Between)
		expect(cover(Vector3.new(5, 0, -5), Vector3.new(6, 9, 12))).toBe(0)
	end)

	it("nearly takes her away while their camera is inside her", function()
		local size = Vector3.new(8, 12, 16)
		expect(cover(Vector3.new(0, 0, -9), size)).toBe(Look.Inside)
		expect(cover(Vector3.new(3, 0, -14), size)).toBe(Look.Inside)
		-- Beside her, or over her, it sees her whole.
		expect(cover(Vector3.new(6, 0, -14), size)).toBe(0)
		expect(cover(Vector3.new(3, 0, -14), Vector3.new(8, 6, 16))).never.toBe(Look.Inside)
	end)
end)

describe("GuardPoseRules.shadowAhead", function()
	it("reaches past the player before she does", function()
		local long = 12
		expect(GuardPoseRules.shadowAhead(200, long)).toBe(Look.Shadow.Ahead)
		for _, gap in { Look.Shadow.Full, 14, 10 } do
			local front = long / 2 + GuardPoseRules.shadowAhead(gap, long)
			expect(front >= gap + Look.Shadow.Past - 0.01).toBe(true)
		end
		expect(Look.Shadow.Full > Guards.ReachStuds + 5).toBe(true)
	end)
end)
