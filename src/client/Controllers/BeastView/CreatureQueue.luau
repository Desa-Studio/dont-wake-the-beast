--!strict
-- CreatureQueue: the way the creatures share to ask for their meshes, a few at a time: the pieces of the map, which
-- the player waits for, go the same way. One that never ends gives its place to the next after a while, and goes on
-- by itself.

-- What to do in a place. It is given back when the job ends, or before with `release`.
export type Job = (release: () -> ()) -> ()
export type Queue = {
	-- Adds a job, after the others or, if `isFirst`, after those that were too. It may start at once. `onLate` hears
	-- when its place is taken from it.
	read add: (job: Job, isFirst: boolean, onLate: (() -> ())?) -> (),
}

type Turn = { job: Job, onLate: (() -> ())? }

local CreatureQueue = {}

-- Runs the job of `turn` in a thread of its own, and calls `giveBack` once: when it ends, when it says so, or after
-- `heldSeconds`.
local function run(turn: Turn, heldSeconds: number, giveBack: () -> ())
	local isHeld = true
	local function release()
		if isHeld then
			isHeld = false
			giveBack()
		end
	end
	local held = task.delay(heldSeconds, function()
		if isHeld then
			release()
			if turn.onLate then
				turn.onLate()
			end
		end
	end)
	task.spawn(function()
		local ok, problem = pcall(turn.job, release)
		-- Nobody waits for its time to be over any more.
		if isHeld then
			task.cancel(held)
		end
		release()
		if not ok then
			error(problem, 0)
		end
	end)
end

-- A queue with `places` places, where none is held for longer than `heldSeconds`.
function CreatureQueue.new(places: number, heldSeconds: number): Queue
	local first: { Turn }, rest: { Turn } = {}, {}
	local free = places

	local function start()
		while free > 0 do
			local turn = table.remove(first, 1) or table.remove(rest, 1)
			if turn == nil then
				return
			end
			free -= 1
			run(turn, heldSeconds, function()
				free += 1
				start()
			end)
		end
	end

	return table.freeze({
		add = function(job: Job, isFirst: boolean, onLate: (() -> ())?)
			table.insert(if isFirst then first else rest, { job = job, onLate = onLate })
			start()
		end,
	})
end

return CreatureQueue
