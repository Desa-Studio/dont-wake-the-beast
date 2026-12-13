--!strict
-- Spike of R002-T005 (spec 002, trial P2): 120 copies of the probe model, moved from the client.
--
-- It needs ReplicatedStorage.ProbeTemplate: a Model with one MeshPart per piece (Body, Head,
-- LegFL, LegFR, LegBL, LegBR) and the whole model as one piece (Whole), each at its place around
-- the model's pivot. Workspace attributes choose the variant without editing:
--   CrowdMode         "none" (empty stage), "pieces" (every copy in pieces, moving), "levels"
--                     (pieces near, one still piece far) or "whole" (every copy as one piece)
--   CrowdSwitchStuds  where "levels" changes from pieces to one piece
-- Each run writes its numbers, as JSON, into the Workspace attribute CrowdResult.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")

local COPIES = 120
local GROUPS = 4
local COLUMNS = 10
local NEAR_STUDS = 20
local FAR_STUDS = 100
local SPACING = Vector3.new(7, 0, 6)
local SWING = math.rad(20)
local SWING_SPEED = 4
local WARM_UP_SECONDS = 3
local MEASURE_SECONDS = 30
-- Far above the game's world, so that nothing else is in view.
local STAGE = Vector3.new(0, 900, 0)
local EYE = STAGE + Vector3.new(0, 9, 0)

-- Where each moving piece turns, from the piece's own centre: legs at their top, the head at
-- its back.
local JOINTS: { [string]: Vector3 } = {
	Head = Vector3.new(0, 0, 1),
	LegFL = Vector3.new(0, 0.75, 0),
	LegFR = Vector3.new(0, 0.75, 0),
	LegBL = Vector3.new(0, 0.75, 0),
	LegBR = Vector3.new(0, 0.75, 0),
}
-- Legs on a diagonal swing together, as in a trot.
local PHASES: { [string]: number } =
	{ Head = 0, LegFL = 0, LegBR = 0, LegFR = math.pi, LegBL = math.pi }

type Piece = { part: MeshPart, rest: CFrame, joint: Vector3?, phase: number }
type Copy = { at: CFrame, distance: number, pieces: { Piece }, whole: MeshPart, inPieces: boolean? }

local template = ReplicatedStorage:WaitForChild("ProbeTemplate") :: Model
local folder = Instance.new("Folder")
folder.Name = "Crowd"
folder.Parent = Workspace

local function prepared(source: Instance): MeshPart
	local part = source:Clone() :: MeshPart
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

local function build(): { Copy }
	local pivot = template:GetPivot()
	local copies: { Copy } = {}
	local perGroup = COPIES // GROUPS
	for group = 0, GROUPS - 1 do
		local depth = NEAR_STUDS + (FAR_STUDS - NEAR_STUDS) * group / (GROUPS - 1)
		for index = 0, perGroup - 1 do
			local column, row = index % COLUMNS, index // COLUMNS
			local offset =
				Vector3.new((column - (COLUMNS - 1) / 2) * SPACING.X, 0, -depth - row * SPACING.Z)
			local at = CFrame.new(STAGE + offset)
			local pieces: { Piece } = {}
			local whole: MeshPart? = nil
			for _, child in template:GetChildren() do
				if child:IsA("MeshPart") then
					local rest = pivot:ToObjectSpace(child.CFrame)
					local part = prepared(child)
					part.CFrame = at * rest
					if child.Name == "Whole" then
						whole = part
					else
						table.insert(
							pieces,
							{
								part = part,
								rest = rest,
								joint = JOINTS[child.Name],
								phase = PHASES[child.Name] or 0,
							}
						)
					end
				end
			end
			assert(whole, "ProbeTemplate has no Whole piece")
			table.insert(
				copies,
				{ at = at, distance = (at.Position - EYE).Magnitude, pieces = pieces, whole = whole }
			)
		end
	end
	return copies
end

local copies = build()
local movedParts: { BasePart } = {}
local movedTo: { CFrame } = {}

local function show(copy: Copy, inPieces: boolean)
	if copy.inPieces == inPieces then
		return
	end
	copy.inPieces = inPieces
	copy.whole.Parent = if inPieces then nil else folder
	for _, piece in copy.pieces do
		piece.part.Parent = if inPieces then folder else nil
	end
end

local function hide(copy: Copy)
	copy.inPieces = nil
	copy.whole.Parent = nil
	for _, piece in copy.pieces do
		piece.part.Parent = nil
	end
end

local function arrange(mode: string, switch: number): number
	local moving = 0
	for _, copy in copies do
		if mode == "none" then
			-- The empty stage, to know what the rest of the place costs.
			hide(copy)
			continue
		end
		local inPieces = mode == "pieces" or (mode == "levels" and copy.distance <= switch)
		show(copy, inPieces)
		if inPieces then
			moving += 1
		end
	end
	return moving
end

local function step(now: number)
	local count = 0
	for _, copy in copies do
		if not copy.inPieces then
			continue
		end
		for _, piece in copy.pieces do
			local joint = piece.joint
			if joint then
				local turn = CFrame.Angles(math.sin(now * SWING_SPEED + piece.phase) * SWING, 0, 0)
				count += 1
				movedParts[count] = piece.part
				movedTo[count] = copy.at
					* piece.rest
					* CFrame.new(joint)
					* turn
					* CFrame.new(-joint)
			end
		end
	end
	for index = count + 1, #movedParts do
		movedParts[index] = nil
		movedTo[index] = nil
	end
	if count > 0 then
		Workspace:BulkMoveTo(movedParts, movedTo, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function stat(name: string): number?
	local ok, value = pcall(function(): any
		return (Stats :: any)[name]
	end)
	return if ok and type(value) == "number" then value else nil
end

local function aim()
	local camera = Workspace.CurrentCamera :: Camera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(EYE, STAGE + Vector3.new(0, 2, -(NEAR_STUDS + FAR_STUDS) / 2))
end

-- The game's own camera script takes the camera back every frame: aim right after it.
RunService:BindToRenderStep("CrowdCamera", Enum.RenderPriority.Camera.Value + 1, aim)

local run = 0

local function measure()
	run += 1
	local mine = run
	local mode = (Workspace:GetAttribute("CrowdMode") :: string?) or "levels"
	local switch = (Workspace:GetAttribute("CrowdSwitchStuds") :: number?) or 60
	local moving = arrange(mode, switch)
	Workspace:SetAttribute("CrowdResult", "measuring " .. mode)

	local camera = Workspace.CurrentCamera :: Camera

	local started = os.clock()
	local frames, slowest, stepSeconds = 0, 0, 0
	local drawCalls, triangles, samples = 0, 0, 0
	local connection
	connection = RunService.PreRender:Connect(function(dt: number)
		local before = os.clock()
		step(before)
		local spent = os.clock() - before
		local elapsed = before - started
		if elapsed < WARM_UP_SECONDS then
			return
		end
		frames += 1
		stepSeconds += spent
		slowest = math.max(slowest, dt)
		local calls, tris = stat("SceneDrawcallCount"), stat("SceneTriangleCount")
		if calls and tris then
			drawCalls += calls
			triangles += tris
			samples += 1
		end
		if elapsed >= WARM_UP_SECONDS + MEASURE_SECONDS or mine ~= run then
			connection:Disconnect()
			if mine ~= run then
				return
			end
			local result = {
				mode = mode,
				switchStuds = switch,
				copies = #copies,
				copiesInPieces = moving,
				fps = frames / MEASURE_SECONDS,
				slowestFrameMs = slowest * 1000,
				stepMsPerFrame = stepSeconds / frames * 1000,
				drawCalls = if samples > 0 then drawCalls / samples else nil,
				triangles = if samples > 0 then triangles / samples else nil,
				viewport = tostring(camera.ViewportSize),
			}
			Workspace:SetAttribute("CrowdResult", HttpService:JSONEncode(result))
		end
	end)
end

Workspace:GetAttributeChangedSignal("CrowdMode"):Connect(measure)
Workspace:GetAttributeChangedSignal("CrowdSwitchStuds"):Connect(measure)
measure()
