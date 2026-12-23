--!strict
-- Clock: what each `debug.profilebegin` of ours costs per frame, with `os.clock` around it. The game never
-- has it: `lune run tools/clocked` builds a copy of the place in which it stands where the labels are.
-- The MicroProfiler of Studio makes dearer what it captures, and each capture holds 20 frames; this times
-- every frame. A label inside another one counts in both.
--
-- In a playtest of that copy there is a BindableFunction in Workspace for each side, `ClientClock` and
-- `ServerClock`: `Invoke("reset")` starts again and `Invoke("read")` answers a line per label.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

type Frame = { read seconds: number, read labels: { [string]: number } }

-- A frame longer than this is told one by one, with its dearest labels.
local LONG_MS = 33

local Clock = {}

local open: { { label: string, at: number } } = {}
local labels: { [string]: number } = {}
local frames: { Frame } = {}

function Clock.enter(label: string)
	table.insert(open, { label = label, at = os.clock() })
end

function Clock.leave()
	local top = table.remove(open)
	if top then
		labels[top.label] = (labels[top.label] or 0) + (os.clock() - top.at) * 1000
	end
end

-- What `label` took in every frame, from the least to the most: 0 in those it did not run.
local function timesOf(label: string): { number }
	local times = {}
	for _, frame in frames do
		table.insert(times, frame.labels[label] or 0)
	end
	table.sort(times)
	return times
end

local function line(label: string, times: { number }): string
	local sum = 0
	for _, time in times do
		sum += time
	end
	local function at(share: number): number
		return times[math.max(1, math.ceil(#times * share))]
	end
	return string.format(
		"%s: mean %.3f p50 %.3f p95 %.3f p99 %.3f max %.2f",
		label,
		sum / #times,
		at(0.5),
		at(0.95),
		at(0.99),
		times[#times]
	)
end

-- The frame times, the labels by name and the long frames, in milliseconds.
local function read(): string
	if #frames == 0 then
		return "no frames"
	end
	local seen: { [string]: boolean }, names: { string } = {}, {}
	local whole, long = {}, {}
	for _, frame in frames do
		local took = frame.seconds * 1000
		table.insert(whole, took)
		local all = {}
		for label, time in frame.labels do
			if not seen[label] then
				seen[label] = true
				table.insert(names, label)
			end
			if took > LONG_MS and time > 0.5 then
				table.insert(all, string.format("%s %.1f", label, time))
			end
		end
		if took > LONG_MS then
			table.insert(long, string.format("long %.1f: %s", took, table.concat(all, ", ")))
		end
	end
	table.sort(whole)
	table.sort(names)
	local lines = { `{#frames} frames`, line("frame", whole) }
	for _, name in names do
		table.insert(lines, line(name, timesOf(name)))
	end
	return table.concat(table.move(long, 1, #long, #lines + 1, lines), "\n")
end

RunService.Heartbeat:Connect(function(seconds: number)
	table.insert(frames, { seconds = seconds, labels = labels })
	labels = {}
end)

local bind = Instance.new("BindableFunction")
bind.Name = if RunService:IsServer() then "ServerClock" else "ClientClock"
bind.OnInvoke = function(what: string): string?
	if what == "reset" then
		frames = {}
		return nil
	end
	return read()
end
bind.Parent = Workspace

return Clock
