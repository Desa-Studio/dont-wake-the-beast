--!strict
-- Cases for the copy tools/clocked builds: the clock stands where the labels were, and what runs in a
-- step of the simulation finds it already there.
local ClockSites = require("../../lib/ClockSites")
local Harness = require("../Harness")

local expectContains = Harness.expectContains
local expectEqual = Harness.expectEqual
local test = Harness.test

local LABELLED = table.concat({
	"--!strict",
	"--!native",
	"-- Poses: writes in every step.",
	'local RunService = game:GetService("RunService")',
	"local function write()",
	'\tdebug.profilebegin("PosesWrite")',
	"\tdebug.profileend()",
	"end",
	"RunService:BindToSimulation(write)",
	"",
}, "\n")

local PATH = "src/client/Controllers/Poses.luau"

local function countOf(text: string, piece: string): number
	local count, from = 0, 1
	while true do
		local _, last = string.find(text, piece, from, true)
		if last == nil then
			return count
		end
		count, from = count + 1, last + 1
	end
end

test("the clock takes the place of every label", function()
	local stamped, count = ClockSites.stamp(LABELLED, PATH)
	expectEqual(count, 1, "labels")
	expectContains(stamped, 'CLOCKED_COPY.enter("PosesWrite")', "enter")
	expectContains(stamped, "CLOCKED_COPY.leave()", "leave")
	-- At the start of a line: not in the comment of the head.
	expectContains(stamped, "\nlocal CLOCKED_COPY = require(", "clock")
	expectEqual(countOf(stamped, "debug.profile"), 0, "labels left")
end)

test(
	"no function of a file with a clock asks for a service or a module that the game's did not",
	function()
		local stamped = ClockSites.stamp(LABELLED, PATH)
		local body =
			string.sub(stamped, string.find(stamped, "local function write", 1, true) :: any)
		-- The engine refuses GetService in a step of the simulation: the clock is there before any runs.
		expectEqual(countOf(body, "GetService"), 0, "GetService in functions")
		expectEqual(countOf(body, "require"), 0, "require in functions")
		expectEqual(countOf(stamped, "Shared.Clock"), 1, "requires of the clock")
	end
)

test("the directives of a file with a clock stay on top, each on its line", function()
	local stamped = ClockSites.stamp(LABELLED, PATH)
	expectEqual(string.sub(stamped, 1, 20), "--!strict\n--!native\n", "top")
	expectEqual(countOf(stamped, "\n"), countOf(LABELLED, "\n"), "lines")
end)

test("a block comment at the head of a file with labels is refused", function()
	local ok, message = pcall(ClockSites.stamp, "--[[\nPoses\n]]\n" .. LABELLED, PATH)
	expectEqual(ok, false, "stamped")
	expectContains(tostring(message), "block comment", "reason")
end)

test(
	"src/first stays as it is: it runs before the clock has come, and the client would not start",
	function()
		local stamped, count = ClockSites.stamp(LABELLED, "src/first/FirstCover.luau")
		expectEqual(stamped, LABELLED, "source")
		expectEqual(count, 0, "labels")
	end
)

test("a file without labels stays as it is", function()
	local plain = '--!strict\nlocal RunService = game:GetService("RunService")\nreturn RunService\n'
	local stamped, count = ClockSites.stamp(plain, PATH)
	expectEqual(stamped, plain, "source")
	expectEqual(count, 0, "labels")
end)

return {}
