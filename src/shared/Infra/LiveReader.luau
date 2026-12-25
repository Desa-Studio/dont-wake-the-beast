--!strict
-- LiveReader: keeps a service up to date with a source of the live config: reads it now, each time it changes
-- and again a while after a read that failed. One that takes that long is given up for lost and asked again: a server
-- whose first question nobody answers would never hear of a switch. What was read last stays until the next one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Live = require(ReplicatedStorage.Shared.Types.Live)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Wire = require(ReplicatedStorage.Shared.Types.Wire)

export type Props = {
	-- Who reads, for the log.
	read scope: string,
	read source: Live.Source,
	read clock: () -> number,
	read frame: Wire.FrameSignal,
	-- How soon it is read again after a failure, and how long a read may take.
	read retrySeconds: number,
	-- Takes what a read brought, which may be anything.
	read onRead: (raw: unknown) -> (),
}

local LiveReader = {}

-- Follows `props.source` until `trove` is cleaned. Must not yield: whoever calls goes on before the first answer.
function LiveReader.follow(trove: Packages.Trove, props: Props)
	local readAt: number? = props.clock()
	-- The reads that began, the one waited for and since when, and the newest that brought something.
	local began, waited, since, taken = 0, nil :: number?, 0, 0
	local function read()
		began += 1
		local number = began
		waited, since = number, props.clock()
		local ok, raw = pcall(props.source.read)
		local isWaited = waited == number
		if isWaited then
			waited = nil
		end
		-- One given up for lost may still answer: that is news unless a newer one did before.
		if ok and number > taken then
			taken = number
			props.onRead(raw)
		elseif not ok and isWaited then
			Log.count(props.scope, "read_failed")
			readAt = props.clock() + props.retrySeconds
		end
	end
	local function tick()
		local now = props.clock()
		if waited and now - since >= props.retrySeconds then
			Log.count(props.scope, "read_lost")
			waited, readAt = nil, now
		end
		if readAt and waited == nil and now >= readAt then
			readAt = nil
			task.spawn(read)
		end
	end
	trove:Connect(props.source.Changed, function()
		readAt = props.clock()
	end)
	trove:Connect(props.frame, tick)
	tick()
end

return LiveReader
