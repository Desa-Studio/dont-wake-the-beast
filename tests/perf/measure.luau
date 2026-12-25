--!strict
-- measure: the numbers of docs/rendimiento.md, taken from a running playtest. Like full-server it is a
-- script: paste it whole in `execute_luau`, on the Client, with the scene already on for a minute and
-- nothing else using the machine. It answers a JSON text with the frame times, what each label of ours
-- costs in the MicroProfiler per frame, the draw calls without shadows and the memory of the scripts.
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local SceneAnalysisService = game:GetService("SceneAnalysisService" :: any) :: any
local Workspace = game:GetService("Workspace")

-- How long the frames are timed, and how many captures of the MicroProfiler. Each one holds the last
-- 20 frames or so in Studio, whatever its limit says.
local SECONDS, CAPTURES = 30, 6
-- Where the camera stands and looks for scenes 2 and 4: the pens 4 and 5 whole, as a player who zoomed
-- out. `execute_luau` gives the camera back when it ends, so it is set here. nil leaves it as it is.
local VIEW: CFrame? = CFrame.lookAt(Vector3.new(0, 30, -5), Vector3.new(0, 0, 40))
local FRAMES = 256
-- Every `debug.profilebegin` of src/client, and those of the server, which shares the process in Studio.
local LABELS = {
	"AmbienceView",
	"LandmarkView",
	"MapReach",
	"SceneryView",
	"Audio",
	"BeastView",
	"BiomeView",
	"Carry",
	"Poses",
	"PosesWrite",
	"CartView",
	"Effects",
	"GateView",
	"UIMotion",
	"PenView",
	"SettingsControls",
	"TreadmillView",
	"TripControls",
	"TutorialView",
	"WildBeastView",
	"Announcement",
	"BarrierHint",
	"BeastArrow",
	"CalmButton",
	"CartHud",
	"ChatRoom",
	"CoinsCounter",
	"CollectionPanel",
	"EnergyDrinkButton",
	"Focus",
	"FullPenPrompt",
	"Input",
	"PenPanel",
	"PlotLabels",
	"RebirthPanel",
	"Requests",
	"SecondChanceButton",
	"SleepBar",
	"SpeedCounter",
	"TreadmillPrompt",
	"TutorialHint",
	"WeightIndicator",
	"Analytics",
	"Beasts",
	"Carts",
	"Hazards",
	"Legendary",
	"Map",
	"Movement",
	"Passes",
	"Pen",
	"PlayerStateSync",
	"Persistence",
	"Treadmill",
	"Trip",
	"Tutorial",
	"WildBeasts",
}

-- The mean, the 95th and 99th percentiles and the most of `values`, in the unit they come in.
local function digest(values: { number }): { [string]: number }
	if #values == 0 then
		return { count = 0 }
	end
	table.sort(values)
	local sum = 0
	for _, value in values do
		sum += value
	end
	local function at(share: number): number
		return values[math.max(1, math.ceil(#values * share))]
	end
	local function short(value: number): number
		return math.round(value * 1000) / 1000
	end
	return {
		count = #values,
		mean = short(sum / #values),
		p50 = short(at(0.5)),
		p95 = short(at(0.95)),
		p99 = short(at(0.99)),
		max = short(values[#values]),
	}
end

local function frameTimes(): { [string]: number }
	local times: { number } = {}
	local connection = RunService.PreRender:Connect(function(seconds: number)
		table.insert(times, seconds * 1000)
	end)
	task.wait(SECONDS)
	connection:Disconnect()
	return digest(times)
end

-- Reason: LibMP comes with Studio and has no types here.
local LibMP = (require :: any)("@rbx/LibMP")

-- Adds the milliseconds each label took in each frame of one capture to `found`.
local function capture(found: { [string]: { number } })
	LibMP.Control:EnableProfiler(true)
	LibMP.Control:EnableCapture(true)
	LibMP.Control:SetFrameLimit(FRAMES)
	task.wait(FRAMES / 50)
	local session = LibMP.Session.OpenFromBuffer(LibMP.Control:CaptureToBufferSync())
	local names: { [number]: string }, ids: { number } = {}, {}
	for _, label in LABELS do
		for _, id in session:FindTimerIds(label, true) do
			names[id] = label
			table.insert(ids, id)
		end
	end
	local toMs = session:FetchGlobalDesc().TickToMsCpu
	local iter = session:CreateLogIterator()
	iter:Configure({ SkipGpuThreads = true, SkipEvents = true, TimerIds = ids })
	local state, frames = iter:GetState(), {} :: { [number]: { [string]: number } }
	while iter:Step() do
		if
			state:IsExit()
			and not state:ThreadStackIsUnderflowed()
			and not state:ThreadStackWasOverflowed()
		then
			local entered = iter:GetCurrentThreadStackElement(state:ThreadStackDepth())
			local label: string? = names[state:TimerId()]
			local frame: number = state:FrameId()
			if label then
				local took = (state:Timestamp() - entered:EnterTimestamp()) * toMs
				frames[frame] = frames[frame] or {}
				frames[frame][label] = (frames[frame][label] or 0) + took
			end
		end
	end
	for _, labels in frames do
		for label, took in labels do
			found[label] = found[label] or {}
			table.insert(found[label], took)
		end
	end
	iter:Dispose()
	session:Dispose()
end

local function labelTimes(): { [string]: { [string]: number } }
	local found: { [string]: { number } } = {}
	for _ = 1, CAPTURES do
		capture(found)
		task.wait(0.5)
	end
	LibMP.Control:EnableProfiler(false)
	local all = {}
	for label, times in found do
		all[label] = digest(times)
	end
	return all
end

-- The draw calls and the triangles of this view, without the shadows, which are the engine's.
local function drawn(): { [string]: number }
	local passes = SceneAnalysisService:GetTriangleCompositionAsync()
	local calls, triangles = passes.Sizes.Drawcalls, passes.Sizes.Triangles
	local shadowCalls = 0
	for _, pass in passes.Children or {} do
		if pass.Name == "Shadows" then
			shadowCalls = pass.Sizes.Drawcalls
			triangles -= pass.Sizes.Triangles
		end
	end
	return { calls = calls - shadowCalls, shadowCalls = shadowCalls, triangles = triangles }
end

local camera = assert(Workspace.CurrentCamera, "no camera")
if VIEW then
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = VIEW
	task.wait(5)
end
local view = camera.ViewportSize
local frames = frameTimes()
local result = {
	view = `{view.X}x{view.Y}`,
	quality = settings().Rendering.QualityLevel.Name,
	fps = math.round(1000 / frames.mean * 10) / 10,
	frames = frames,
	drawn = drawn(),
	labels = labelTimes(),
	scripts = SceneAnalysisService:GetScriptMemoryAsync(),
}
return HttpService:JSONEncode(result)
