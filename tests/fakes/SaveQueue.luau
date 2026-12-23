--!strict
-- SaveQueue: the saves of FakeProfileStore on their way. By default each one lands at once; a test
-- can hold them, land them one by one or make them fail. The saves of a key land in order, as in
-- vendor/ProfileStore.luau, each with its own copy of the data. Where the real store differs:
--   * It copies the data when the DataStore takes the save, which may be after Save returned; a
--     held save here carries the data of when it was asked, the oldest it could carry.
--   * A session that starts waits for the saves of its key on their way; here it does not, so a
--     test lands them before the player comes back.
local StoreData = require(script.Parent.StoreData)

type Data = StoreData.Data

-- A save on its way: `land` writes `data` under `key` and tells the profile; `fail`, which the last one
-- of a session has not, reports that the store could not write it.
export type Save = { key: string, data: Data, land: (data: Data) -> (), fail: (() -> ())? }

local SaveQueue = {}
SaveQueue.__index = SaveQueue

type Fields = {
	-- The saves held, the oldest first.
	_held: { Save },
	_holding: boolean,
	_failures: number,
}

export type SaveQueue = typeof(setmetatable({} :: Fields, SaveQueue))

-- Creates a queue that lands every save at once.
function SaveQueue.new(): SaveQueue
	return setmetatable({ _held = {}, _holding = false, _failures = 0 }, SaveQueue)
end

-- Takes a save that never fails, as the last one of a session, which the store repeats until it
-- gets through: it waits or lands at once, as the test asked.
function SaveQueue.takeLast(self: SaveQueue, save: Save)
	if self._holding then
		table.insert(self._held, save)
	else
		save.land(save.data)
	end
end

-- Takes `save`: it fails, waits or lands at once, as the test asked.
function SaveQueue.take(self: SaveQueue, save: Save)
	if self._failures > 0 then
		self._failures -= 1
		if save.fail then
			save.fail()
		end
	else
		self:takeLast(save)
	end
end

-- Makes every save from here on wait until `finish`.
function SaveQueue.hold(self: SaveQueue)
	self._holding = true
end

-- Lands the `count` oldest saves held; without `count`, all of them, and holds no more.
function SaveQueue.finish(self: SaveQueue, count: number?)
	if not count then
		self._holding = false
	end
	for _ = 1, count or #self._held do
		local save = table.remove(self._held, 1)
		if save then
			save.land(save.data)
		end
	end
end

-- Has the oldest save held fail instead: the store took a while to say so.
function SaveQueue.failHeld(self: SaveQueue)
	local save = table.remove(self._held, 1)
	if save and save.fail then
		save.fail()
	end
end

-- How many saves are held.
function SaveQueue.count(self: SaveQueue): number
	return #self._held
end

-- Makes the next `count` saves fail: they never land.
function SaveQueue.fail(self: SaveQueue, count: number)
	self._failures = count
end

-- Drops the saves of `key` on their way: another server took its session.
function SaveQueue.drop(self: SaveQueue, key: string)
	for index = #self._held, 1, -1 do
		if self._held[index].key == key then
			table.remove(self._held, index)
		end
	end
end

return SaveQueue
