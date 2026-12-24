--!strict
-- WonderSteps: the steps the specs of the rare beasts share (spec 007, J4): what the server tells of them
-- and which light the effects show then, by the name of the part it hangs from.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local FRAME = 1 / 60

local WonderSteps = {}

-- Sends `values` as the server would, and forgets `cleared`.
function WonderSteps.send(
	harness: ClientHarness.Harness,
	values: { [string]: unknown },
	cleared: { string }?
)
	local listener = assert(harness.stateListener, "expected ClientState to listen")
	listener({ values = values, cleared = cleared or {} })
end

-- A rare beast of `kind` that came `ago` seconds ago at `at`.
function WonderSteps.wonder(
	harness: ClientHarness.Harness,
	id: string,
	kind: string,
	at: Vector3,
	ago: number?
): { [string]: unknown }
	return {
		id = id,
		species = "swamp_common",
		kind = kind,
		biome = "Swamp",
		x = at.X,
		z = at.Z,
		at = harness.clock:now() - (ago or 0),
		fell = false,
	}
end

-- Lets `seconds` go by in short frames, on every clock.
function WonderSteps.wait(harness: ClientHarness.Harness, seconds: number)
	for _ = 1, math.ceil(seconds / FRAME) do
		ClientHarness.advance(harness, FRAME)
	end
end

-- Lets the slow looks of the controllers happen.
function WonderSteps.look(harness: ClientHarness.Harness)
	task.wait()
	WonderSteps.wait(harness, BeastLook.ViewCheckSeconds + FRAME)
end

local function effectsOf(harness: ClientHarness.Harness): Instance
	return assert(harness.viewRoot:FindFirstChild("Effects"), "expected the effects")
end

-- The parts named `name` with some light on: a beam with a width, specks that come out or a trail.
function WonderSteps.lit(harness: ClientHarness.Harness, name: string): { BasePart }
	local found = {}
	for _, spot in effectsOf(harness):GetDescendants() do
		if spot.Name ~= name or not spot:IsA("BasePart") then
			continue
		end
		for _, item in spot:GetDescendants() do
			local isOn = (item:IsA("Beam") and item.Enabled and item.Width0 > 0)
				or (item:IsA("ParticleEmitter") and item.Enabled)
				or (item:IsA("Trail") and item.Enabled)
			if isOn then
				table.insert(found, spot)
				break
			end
		end
	end
	return found
end

-- The shapes that show at the feet of a mutated beast, or of who carries it.
function WonderSteps.crowns(harness: ClientHarness.Harness): { BasePart }
	local found = {}
	for _, spot in effectsOf(harness):GetChildren() do
		local isCrown = spot.Name == "MutantCrown" and spot:IsA("BasePart")
		local piece = if isCrown then spot:FindFirstChildWhichIsA("HandleAdornment") else nil
		if piece and piece.Visible then
			table.insert(found, spot :: BasePart)
		end
	end
	return found
end

-- How many `className` there are among the effects, on or off.
function WonderSteps.made(harness: ClientHarness.Harness, className: string): number
	local count = 0
	for _, item in effectsOf(harness):GetDescendants() do
		count += if item:IsA(className) then 1 else 0
	end
	return count
end

-- How far two points are on the ground.
function WonderSteps.apart(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

return WonderSteps
