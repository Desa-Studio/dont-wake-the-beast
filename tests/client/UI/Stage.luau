--!strict
-- Stage: where a spec of the interface builds its pieces. The tests run on the server, with no
-- PlayerGui and no input, so the pieces hang from a ScreenGui in ReplicatedStorage that the spec
-- destroys after each test.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- How long a tween may take to reach its goal before the test gives up waiting.
local SETTLE_TIMEOUT = 2
local SETTLE_TOLERANCE = 0.0004

local Stage = {}

-- A ScreenGui to build under. The spec destroys it in `afterEach`.
function Stage.mount(): ScreenGui
	local root = Instance.new("ScreenGui")
	root.Name = "Stage"
	root.Parent = ReplicatedStorage
	return root
end

-- Waits until `read` stays at `target`, which is when the tween that moves it has finished, and
-- returns the last value read. A tween that passes through the target on its way does not count.
function Stage.settle(read: () -> number, target: number): number
	local deadline = os.clock() + SETTLE_TIMEOUT
	local wasThere = false
	while os.clock() < deadline do
		local isThere = math.abs(read() - target) < SETTLE_TOLERANCE
		if isThere and wasThere then
			break
		end
		wasThere = isThere
		task.wait()
	end
	return read()
end

-- Waits until `isDone` returns true or the timeout passes, and returns what it last returned.
function Stage.waitFor(isDone: () -> boolean): boolean
	local deadline = os.clock() + SETTLE_TIMEOUT
	while not isDone() and os.clock() < deadline do
		task.wait()
	end
	return isDone()
end

-- Whether `one` and `other` share any part of the screen.
function Stage.covers(one: GuiObject, other: GuiObject): boolean
	local from, to = one.AbsolutePosition, one.AbsolutePosition + one.AbsoluteSize
	local start, stop = other.AbsolutePosition, other.AbsolutePosition + other.AbsoluteSize
	return from.X < stop.X and start.X < to.X and from.Y < stop.Y and start.Y < to.Y
end

return Stage
