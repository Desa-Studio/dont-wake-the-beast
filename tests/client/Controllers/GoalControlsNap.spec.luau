--!strict
-- Tests for the goal of a first nap when nobody takes it (spec 012, BH): it gives way, soon for who tried, and sends
-- them for another beast. Who did take it, or has no beast left for it, is sent for none.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local RARE = { species = "meadow_rare" }
-- The goal after the nap is not a beast: it is where who tried is sent for one. Up to the first rebirth it is always
-- a trip (spec 013).
local ASKED = {
	goals = ShopSteps.before("speed800"),
	rebirths = 1,
	pen = { RARE },
	penCapacity = 10,
}

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function push(values: { [string]: unknown }, cleared: { string }?)
	ShopSteps.pushRaw(harness, values, cleared)
end

-- The goal in course as "<Id> <met or not>".
local function shown(): string
	local view = assert(ctx.GoalControls.view(), "expected a goal")
	return `{view.goal.Id} {view.isMet}`
end

-- Lets `seconds` go by, a look at a time.
local function wait(seconds: number)
	for _ = 1, seconds do
		ClientHarness.advance(harness, 1)
	end
end

-- The player opens the pen from the goal and closes it with nobody in bed.
local function try()
	ctx.GoalControls.lead()
	wait(2)
	ctx.PanelControls.close()
end

describe("GoalControls and a first nap that nobody takes", function()
	it("gives way to the next goal after a while in sight, and stays away", function()
		push(ASKED)
		ctx.GoalControls.noteShown("nap")
		wait(Goals.NapSeconds - 5)
		expect(shown()).toBe("nap false")
		local changes = 0
		ctx.GoalControls.Changed:Connect(function()
			changes += 1
		end)
		wait(10)
		expect(shown()).toBe("speed800 false")
		expect(changes).toBe(1)
		expect(ctx.GoalControls.wantsAnother()).toBe(false)

		push({ pen = { RARE, { species = "meadow_epic" } } })
		expect(shown()).toBe("speed800 false")
	end)

	it("counts only while the line of goals says it whole", function()
		push(ASKED)
		ctx.GoalControls.noteShown(nil)
		wait(Goals.NapSeconds)
		ctx.GoalControls.noteShown("rebirth")
		wait(Goals.NapSeconds)
		expect(shown()).toBe("nap false")
	end)

	it("is still paid to who tucks one in later", function()
		push(ASKED)
		ctx.GoalControls.noteShown("nap")
		wait(Goals.NapSeconds + 5)
		push({ goalTally = { big = { tucked = true }, giant = false, errands = 0, count = 0 } })
		expect(shown()).toBe("nap true")
	end)
end)

describe("GoalControls and a first nap at the last moment", function()
	-- The line is in sight until the last second it has.
	local function untilLast()
		push(ASKED)
		ctx.GoalControls.noteShown("nap")
		-- The first look counts for two.
		wait(Goals.NapSeconds - 2)
		expect(shown()).toBe("nap false")
	end

	it("makes who pays no attention wait no longer than who tries", function()
		expect(Goals.NapSeconds).toBeLessThanOrEqual(Goals.NapTrySeconds)
		push(ASKED)
		ctx.GoalControls.noteShown("nap")
		wait(31)
		expect(shown()).toBe("speed800 false")
	end)

	it("is not taken from who is opening the pen then, nor while they look for a beast", function()
		untilLast()
		ctx.GoalControls.lead()
		expect(ctx.PanelControls.current()).toBe("Pen")
		wait(Goals.NapSeconds + Goals.NapTrySeconds)
		expect(shown()).toBe("nap false")
	end)

	it("leaves them their time once they close it", function()
		untilLast()
		try()
		wait(Goals.NapTrySeconds - 5)
		expect(shown()).toBe("nap false")
		wait(5)
		expect(shown()).toBe("speed800 false")
	end)

	it("is paid to who tucks one in at the last moment", function()
		untilLast()
		ctx.GoalControls.lead()
		wait(5)
		push({ goalTally = { big = { tucked = true }, giant = false, errands = 0, count = 0 } })
		expect(shown()).toBe("nap true")
	end)
end)

describe("GoalControls and a first nap that the player tried", function()
	it("gives way within 40 seconds, though the window covered the line all the time", function()
		push(ASKED)
		try()
		for _ = 1, 9 do
			try()
		end
		expect(shown()).toBe("nap false")
		wait(20)
		expect(Goals.NapTrySeconds).toBeLessThanOrEqual(40)
		expect(shown()).toBe("speed800 false")
	end)

	it(
		"sends for another beast also who read the line for long before and after they tried",
		function()
			push(ASKED)
			ctx.GoalControls.noteShown("nap")
			wait(Goals.NapSeconds - 20)
			try()
			wait(Goals.NapTrySeconds - 5)
			expect(shown()).toBe("nap false")
			wait(5)
			expect(shown()).toBe("speed800 false")
			expect(ctx.GoalControls.wantsAnother()).toBe(true)
		end
	)

	it("counts from the window of the pen, whoever opened it", function()
		push(ASKED)
		ctx.PanelControls.open("Pen")
		ctx.PanelControls.close()
		wait(Goals.NapTrySeconds + 1)
		expect(shown()).toBe("speed800 false")
	end)

	it("waits for the window to close: its button calls there", function()
		push(ASKED)
		ctx.GoalControls.lead()
		wait(Goals.NapTrySeconds + 10)
		expect(shown()).toBe("nap false")
		ctx.PanelControls.close()
		wait(1)
		expect(shown()).toBe("speed800 false")
	end)
end)

describe("GoalControls once a nap gave way to who tried it", function()
	local leadTo: any

	beforeEach(function()
		push(ASKED)
		leadTo = jest.spyOn(ctx.TutorialView, "leadTo")
		try()
		wait(Goals.NapTrySeconds)
	end)

	it("sends them for another beast at once, and says so until they bring it", function()
		expect(ctx.GoalControls.wantsAnother()).toBe(true)
		expect(leadTo).toHaveBeenCalledTimes(1)
		expect(leadTo).toHaveBeenLastCalledWith("Beast", {}, expect.any("function"))
		local isDone = leadTo.mock.calls[1][3]
		expect(isDone()).toBe(false)

		push({ pen = { RARE, RARE } })
		expect(ctx.GoalControls.wantsAnother()).toBe(false)
		expect(isDone()).toBe(true)
	end)

	it("counts from what they have left after a sale", function()
		push({ pen = {} })
		expect(ctx.GoalControls.wantsAnother()).toBe(true)
		push({ pen = { RARE } })
		expect(ctx.GoalControls.wantsAnother()).toBe(false)
	end)

	it("does not insist for ever, nor with a full pen", function()
		push({ penCapacity = 1 })
		expect(ctx.GoalControls.wantsAnother()).toBe(false)
		push({ penCapacity = 10 })
		expect(ctx.GoalControls.wantsAnother()).toBe(true)
		wait(Goals.AnotherSeconds)
		expect(ctx.GoalControls.wantsAnother()).toBe(false)
	end)
end)

describe("GoalControls once a nap gave way to a goal that is a beast", function()
	it("leaves the way to that goal: two trips in a row would be one too many", function()
		push({ goals = ShopSteps.before("speed300"), pen = { RARE }, penCapacity = 10 })
		try()
		wait(Goals.NapTrySeconds)
		expect(shown()).toBe("rare1 false")
		expect(ctx.GoalControls.wantsAnother()).toBe(false)
	end)
end)

describe("GoalControls and who tucked one in after looking for the bed", function()
	local ASLEEP = { species = "meadow_rare", wakesAt = 600 }
	local GROWN = { species = "meadow_rare", size = "Large" }
	local DONE = { big = { tucked = true, nap = true }, giant = false, errands = 0, count = 0 }

	-- The pen that is left once the beast is out of the bed, some of it can still grow.
	local function expectNoErrand(pen: { any })
		push({ pen = pen })
		wait(Goals.NapTrySeconds + 5)
		expect(shown()).toBe("speed800 false")
		expect(ctx.GoalControls.wantsAnother()).toBe(false)
	end

	it("sends them for no other when it wakes up, long after", function()
		push(ASKED)
		try()
		push({ pen = { ASLEEP, RARE }, goalTally = DONE })
		wait(Goals.NapTrySeconds + 5)
		expectNoErrand({ GROWN, RARE })
	end)

	it("nor when it is sold while it sleeps", function()
		push(ASKED)
		try()
		push({ pen = { ASLEEP, RARE }, goalTally = DONE })
		wait(5)
		expectNoErrand({ RARE })
	end)

	it("nor when it is taken out of the bed at once", function()
		push(ASKED)
		try()
		push({ pen = { ASLEEP }, goalTally = DONE })
		expectNoErrand({ RARE })
	end)

	it("ends the errand of who tucks one in after they were sent", function()
		push(ASKED)
		try()
		wait(Goals.NapTrySeconds)
		expect(ctx.GoalControls.wantsAnother()).toBe(true)
		push({ pen = { ASLEEP }, goalTally = DONE })
		expect(shown()).toBe("speed800 false")
		expect(ctx.GoalControls.wantsAnother()).toBe(false)
		expectNoErrand({ GROWN })
	end)
end)

describe("GoalControls and who sold the beast they looked for the bed with", function()
	it("gives them their time again with the next one they bring", function()
		push(ASKED)
		try()
		push({ pen = {} })
		wait(Goals.NapTrySeconds + 5)
		push({ pen = { RARE } })
		wait(5)
		expect(shown()).toBe("nap false")
		expect(ctx.GoalControls.wantsAnother()).toBe(false)
	end)

	it("gives it whole, however long they read the line before", function()
		push(ASKED)
		ctx.GoalControls.noteShown("nap")
		wait(Goals.NapSeconds - 5)
		try()
		wait(10)
		push({ pen = {} })
		wait(5)
		push({ pen = { RARE } })
		wait(Goals.NapSeconds - 5)
		expect(shown()).toBe("nap false")
		wait(10)
		expect(shown()).toBe("speed800 false")
		expect(ctx.GoalControls.wantsAnother()).toBe(false)
	end)
end)
