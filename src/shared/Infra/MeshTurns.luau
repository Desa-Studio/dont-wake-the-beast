--!strict
-- MeshTurns: in which order the meshes of the game are made. Those of the map come first: the player
-- cannot start without them. The rest wait for them and then take turns, a few at a time: hundreds at
-- once stop a cheap phone while the player takes their first steps (spec 010, line T).

type MakePart = (meshId: string) -> BasePart
type Piece = { read MeshId: string, read GlowMeshId: string }
-- A drawing that waits for its next mesh. Each has its own thread, and its ticket says who came first.
type Waiting = { thread: thread, ticket: number }
type Turns = {
	waiting: { Waiting },
	tickets: { [thread]: number },
	lastTicket: number,
	-- The meshes of the map and the others that are being made now.
	mapLeft: number,
	busy: number,
	read most: number,
	-- Whether the others may go: once the meshes of the map were here, for good.
	isOpen: boolean,
}

local MeshTurns = {}

-- Takes out of `waiting` the one that asked for its first mesh before the others.
local function takeFirst(waiting: { Waiting }): Waiting
	local first = 1
	for index, one in waiting do
		if one.ticket < waiting[first].ticket then
			first = index
		end
	end
	return table.remove(waiting, first) :: Waiting
end

-- Lets go on those whose turn it is.
local function pump(turns: Turns)
	turns.isOpen = turns.isOpen or turns.mapLeft == 0
	while turns.isOpen and turns.busy < turns.most and #turns.waiting > 0 do
		turns.busy += 1
		task.spawn(takeFirst(turns.waiting).thread)
	end
end

-- Yields until the turn of this thread. The first look is a moment later: the map may ask in this same
-- moment.
local function takeTurn(turns: Turns)
	local thread = coroutine.running()
	if turns.tickets[thread] == nil then
		turns.lastTicket += 1
		turns.tickets[thread] = turns.lastTicket
	end
	table.insert(turns.waiting, { thread = thread, ticket = turns.tickets[thread] })
	task.defer(pump, turns)
	coroutine.yield()
end

-- Returns `make` with turns: the meshes of the pieces of `map` are made as they are asked for, and the
-- others once those are here, or after `patience` seconds, `most` at a time. It yields and throws as
-- `make` does.
function MeshTurns.new(
	make: MakePart,
	map: { read [string]: Piece },
	most: number,
	patience: number
): MakePart
	local ofMap: { [string]: boolean } = {}
	for _, piece in map do
		ofMap[piece.MeshId] = true
		ofMap[piece.GlowMeshId] = true
	end
	local turns: Turns = {
		waiting = {},
		-- Reason: a thread that ended takes its ticket with it, which the type cannot say.
		tickets = setmetatable({}, { __mode = "k" }) :: any,
		lastTicket = 0,
		mapLeft = 0,
		busy = 0,
		most = most,
		isOpen = false,
	}
	task.delay(patience, function()
		turns.isOpen = true
		pump(turns)
	end)

	return function(meshId: string): BasePart
		local isMap = ofMap[meshId] == true
		if isMap then
			turns.mapLeft += 1
		else
			takeTurn(turns)
		end
		local isOk, made: any = pcall(make, meshId)
		if isMap then
			turns.mapLeft -= 1
		else
			turns.busy -= 1
		end
		task.defer(pump, turns)
		if not isOk then
			error(made, 0)
		end
		return made
	end
end

return MeshTurns
