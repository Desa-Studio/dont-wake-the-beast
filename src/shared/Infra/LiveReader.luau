--!strict
-- LiveReader: keeps a service up to date with a source of the live config: reads it now, each time it changes
-- and again a while after a read that failed, one read at a time. What was read last stays until the next one.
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
	read retrySeconds: number,
	-- Takes what a read brought, which may be anything.
	read onRead: (raw: unknown) -> (),
}

local LiveReader = {}

-- Follows `props.source` until `trove` is cleaned. Must not yield: whoever calls goes on before the first answer.
function LiveReader.follow(trove: Packages.Trove, props: Props)
	local readAt: number? = props.clock()
	local isReading = false
	local function read()
		isReading = true
		local ok, raw = pcall(props.source.read)
		isReading = false
		if ok then
			props.onRead(raw)
		else
			Log.count(props.scope, "read_failed")
			readAt = props.clock() + props.retrySeconds
		end
	end
	local function tick()
		if readAt and not isReading and props.clock() >= readAt then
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
