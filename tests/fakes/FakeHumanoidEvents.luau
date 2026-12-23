--!strict
-- Hand-made Humanoid events for tests: a Humanoid jumps, dies or walks only when a test says so.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type Listeners = { [Humanoid]: { () -> () } }

local FakeHumanoidEvents = {}
FakeHumanoidEvents.__index = FakeHumanoidEvents

type Fields = {
	_jumped: Listeners,
	_died: Listeners,
	_pushed: { [Humanoid]: number },
}

export type FakeHumanoidEvents = typeof(setmetatable({} :: Fields, FakeHumanoidEvents))

-- Creates the events with nobody listening yet.
function FakeHumanoidEvents.new(): FakeHumanoidEvents
	return setmetatable({ _jumped = {}, _died = {}, _pushed = {} }, FakeHumanoidEvents)
end

-- Adds `fn` to the listeners of `humanoid` in `into` and returns what takes it out again.
local function listen(into: Listeners, humanoid: Humanoid, fn: () -> ()): () -> ()
	local list = into[humanoid] or {}
	into[humanoid] = list
	table.insert(list, fn)
	return function()
		local index = table.find(list, fn)
		if index then
			table.remove(list, index)
		end
	end
end

-- Calls, at once, every listener of `humanoid` in `from`.
local function fire(from: Listeners, humanoid: Humanoid)
	for _, fn in table.clone(from[humanoid] or {}) do
		fn()
	end
end

-- `humanoid` jumps: everyone listening to its jumps is called.
function FakeHumanoidEvents.jump(self: FakeHumanoidEvents, humanoid: Humanoid)
	fire(self._jumped, humanoid)
end

-- `humanoid` dies: everyone listening to its death is called.
function FakeHumanoidEvents.die(self: FakeHumanoidEvents, humanoid: Humanoid)
	fire(self._died, humanoid)
end

-- The player of `humanoid` pushes to walk (1) or does not (0), as the engine says it, until the next
-- call.
function FakeHumanoidEvents.push(self: FakeHumanoidEvents, humanoid: Humanoid, strength: number)
	self._pushed[humanoid] = strength
end

-- Returns this fake as the services see it, to hand it over as `ctx.deps.humanoidEvents`.
function FakeHumanoidEvents.asEvents(self: FakeHumanoidEvents): Context.HumanoidEvents
	return {
		onJumped = function(humanoid: Humanoid, fn: () -> ()): () -> ()
			return listen(self._jumped, humanoid, fn)
		end,
		onDied = function(humanoid: Humanoid, fn: () -> ()): () -> ()
			return listen(self._died, humanoid, fn)
		end,
		pushOf = function(humanoid: Humanoid): number
			return self._pushed[humanoid] or 0
		end,
	}
end

return FakeHumanoidEvents
