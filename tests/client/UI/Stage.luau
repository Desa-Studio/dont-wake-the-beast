--!strict
-- Stage: where a spec of the interface builds its pieces. The tests run on the server, with no
-- PlayerGui and no input, so the pieces hang from a ScreenGui in ReplicatedStorage that the spec
-- destroys after each test.
--
-- A spec does not wait by the clock, but to see that what the game itself times by it does not happen. A
-- machine that is busy with something else gives few frames, each of them long: then the tweens fall behind the
-- clock, and what goes on frame by frame has had one where it needed five. A spec waits for what it is about
-- (`waitFor`, `settle`), for the tweens in their own time (`playOut`, `startsToMove`) or, to see that nothing
-- happens, for some frames (`pass`).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

-- How long to wait for something before the test gives up: far more than anything takes, on a machine that is
-- busy with something else. Only a test that fails waits all of it.
local SETTLE_TIMEOUT = 10
local SETTLE_TOLERANCE = 0.0004
-- The name of the scale of what pops in.
local POP = "Pop"
-- The name of the frame of a window.
local WINDOW = "Window"
-- How many frames in a row without a change say that nothing moves: a spring stands still for one as it turns back.
local STILL_FRAMES = 3

local Stage = {}

-- A ScreenGui to build under. The spec destroys it in `afterEach`.
function Stage.mount(): ScreenGui
	local root = Instance.new("ScreenGui")
	root.Name = "Stage"
	root.Parent = ReplicatedStorage
	return root
end

-- Waits until `isDone` returns true or `seconds` pass, those of the timeout when absent, and returns what it last
-- returned. It counts the frames and not the clock, which a spec may have stopped.
function Stage.waitFor(isDone: () -> boolean, seconds: number?): boolean
	local left = seconds or SETTLE_TIMEOUT
	while not isDone() and left > 0 do
		left -= RunService.Heartbeat:Wait()
	end
	return isDone()
end

-- Waits until `read` stays at `target`, which is when the tween that moves it has finished, and
-- returns the last value read. A tween that passes through the target on its way does not count.
function Stage.settle(read: () -> number, target: number): number
	local wasThere = false
	Stage.waitFor(function(): boolean
		local isThere = math.abs(read() - target) < SETTLE_TOLERANCE
		local isStill = isThere and wasThere
		wasThere = isThere
		return isStill
	end)
	return read()
end

-- Waits `count` frames, for a spec that sees that something does not happen in them.
function Stage.pass(count: number)
	for _ = 1, count do
		RunService.Heartbeat:Wait()
	end
end

-- Starts to count `seconds` in the time of the tweens, and returns what says whether they passed. A tween that
-- was already playing and takes less is over by then, whatever the machine.
local function tweenClock(seconds: number): () -> boolean
	local hand = Instance.new("NumberValue")
	local tween = TweenService:Create(hand, TweenInfo.new(seconds), { Value = 1 })
	tween:Play()
	return function(): boolean
		-- It asks both: what nobody keeps is collected, and a tween whose instance is gone never ends.
		return tween.PlaybackState == Enum.PlaybackState.Completed and hand.Value == 1
	end
end

-- Waits until every tween that plays now, and takes less than `seconds`, is over, and what follows it is done.
-- For a spec that looks at how a motion ends, whichever way: to wait for the right end would hide the wrong one.
function Stage.playOut(seconds: number)
	assert(Stage.waitFor(tweenClock(seconds)), "expected the tweens to run")
	-- What hears the end of a tween does so after it.
	Stage.pass(1)
end

-- Waits until `isDone` returns true or `seconds` pass in the time of the tweens, and returns what it last
-- returned: for what has to come within them.
function Stage.comesWithin(isDone: () -> boolean, seconds: number): boolean
	local isLate = tweenClock(seconds)
	Stage.waitFor(function(): boolean
		return isDone() or isLate()
	end)
	Stage.pass(1)
	return isDone()
end

-- Waits until `read` is no longer what it is now: the motion that just began is on its way. It is over already
-- only on a machine whose frame lasts as long as the motion, where nobody could stop halfway.
function Stage.startsToMove(read: () -> number)
	local from = read()
	assert(
		Stage.waitFor(function(): boolean
			return read() ~= from
		end),
		"expected something that moves"
	)
end

-- Waits until the window `frame` has finished opening or closing. Its bounce lasts longer than what pops
-- in inside it, and while it moves a piece that ends right at an edge falls a hair to either side of it.
local function restWindow(frame: Frame)
	local content = frame:FindFirstChild("Content")
	local scale = content and content:FindFirstChildOfClass("UIScale")
	if scale then
		local isStill = Stage.waitFor(function()
			-- Only the end of the tween writes the very 1.
			return not frame.Visible or scale.Scale == 1
		end)
		-- To measure one that never gets there says nothing of what a player sees.
		assert(isStill, `expected a window at its own size, and it stays at {scale.Scale}`)
	end
end

-- Waits until every window of `root` is still and every piece that pops in is at its own size: one
-- measured on its way there is smaller, and hides what it will cover, or a little larger.
function Stage.rest(root: Instance)
	for _, frame in root:GetDescendants() do
		if frame:IsA("Frame") and frame.Name == WINDOW then
			restWindow(frame)
		end
	end
	for _, scale in root:GetDescendants() do
		if scale:IsA("UIScale") and scale.Name == POP then
			Stage.settle(function()
				return scale.Scale
			end, 1)
		end
	end
end

-- Where each piece of `root` is and how big, as text: what a spec measures.
local function poseOf(root: Instance): { [Instance]: string }
	local pose: { [Instance]: string } = {}
	for _, piece in root:GetDescendants() do
		if piece:IsA("GuiObject") then
			pose[piece] = `{piece.Visible} {piece.AbsolutePosition} {piece.AbsoluteSize}`
		elseif piece:IsA("UIScale") then
			pose[piece] = tostring(piece.Scale)
		end
	end
	return pose
end

-- The first piece that is not the same in both, or nil.
local function movedOf(one: { [Instance]: string }, other: { [Instance]: string }): Instance?
	for piece, at in other do
		if one[piece] ~= at then
			return piece
		end
	end
	for piece in one do
		if other[piece] == nil then
			return piece
		end
	end
	return nil
end

-- Waits until no piece of `root` moves, grows, comes or goes: to measure one on its way in is to measure a smaller
-- one, which covers nothing. Call it before every measure of a place or a size.
function Stage.still(root: Instance)
	local last, equal = poseOf(root), 0
	local moved: Instance? = nil
	local isStill = Stage.waitFor(function(): boolean
		if equal < STILL_FRAMES then
			local now = poseOf(root)
			local mover = movedOf(last, now)
			moved = mover or moved
			equal = if mover then 0 else equal + 1
			last = now
		end
		return equal >= STILL_FRAMES
	end)
	assert(isStill, `expected all of it still, and {moved and moved:GetFullName()} goes on moving`)
end

-- Whether `one` and `other` share any part of the screen.
function Stage.covers(one: GuiObject, other: GuiObject): boolean
	local from, to = one.AbsolutePosition, one.AbsolutePosition + one.AbsoluteSize
	local start, stop = other.AbsolutePosition, other.AbsolutePosition + other.AbsoluteSize
	return from.X < stop.X and start.X < to.X and from.Y < stop.Y and start.Y < to.Y
end

return Stage
