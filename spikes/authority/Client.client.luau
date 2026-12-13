--!strict
-- Throwaway spike for trial D40 (R001-T013): a readout of what the player sees, so the trial
-- has numbers besides an impression. It counts "jumps": frames where the character or the cart
-- moved much further than its speed allows, which is what a correction from the server looks like.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local player = Players.LocalPlayer
-- A frame counts as a jump when the move is this many times what the speed allows, plus a margin.
local JUMP_FACTOR = 2.5
local JUMP_MARGIN = 0.9

local gui = Instance.new("ScreenGui")
gui.Name = "SpikeReadout"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 8)
label.Size = UDim2.new(0.96, 0, 0, 96)
label.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
label.BackgroundTransparency = 0.2
label.TextColor3 = Color3.fromRGB(255, 255, 255)
label.TextScaled = true
label.Font = Enum.Font.RobotoMono
label.Parent = gui

local jumps, worst = 0, 0
local cartJumps, cartWorst = 0, 0
local lastRoot: Vector3? = nil
local lastCart: Vector3? = nil
local lastCase = ""
local frames, frameTime = 0, 0
local fps = 0

local function flat(position: Vector3): Vector3
	return Vector3.new(position.X, 0, position.Z)
end

RunService.RenderStepped:Connect(function(dt: number)
	frames += 1
	frameTime += dt
	if frameTime >= 1 then
		fps = math.round(frames / frameTime)
		frames, frameTime = 0, 0
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not root or not root:IsA("BasePart") then
		lastRoot, lastCart = nil, nil
		return
	end
	local case = character:GetAttribute("SpikeCase") or "none"
	if case ~= lastCase then
		-- A new case starts its own count; attaching the rig moves things on purpose.
		jumps, worst, cartJumps, cartWorst = 0, 0, 0, 0
		lastRoot, lastCart = nil, nil
		lastCase = case
	end
	local allowed = humanoid.WalkSpeed * dt * JUMP_FACTOR + JUMP_MARGIN
	local now = flat(root.Position)
	if lastRoot then
		local moved = (now - lastRoot).Magnitude
		if moved > allowed then
			jumps += 1
			worst = math.max(worst, moved)
		end
	end
	lastRoot = now
	local cart = workspace:FindFirstChild("Cart")
	local body = cart and cart:FindFirstChild("Body")
	if body and body:IsA("BasePart") then
		local cartNow = flat(body.Position)
		if lastCart then
			local moved = (cartNow - lastCart).Magnitude
			if moved > allowed then
				cartJumps += 1
				cartWorst = math.max(cartWorst, moved)
			end
		end
		lastCart = cartNow
	else
		lastCart = nil
	end
	local ping = math.round(player:GetNetworkPing() * 1000)
	local memory = math.round(Stats:GetTotalMemoryUsageMb())
	-- What the engine itself says, so a published server proves the mode instead of the project.
	local read, engineMode = pcall(function(): string
		return workspace.AuthorityMode.Name
	end)
	label.Text = string.format(
		"%s (engine %s, server-owned %s) | %s | speed %.1f | ping %d ms | %d fps | %d MB\njumps %d (worst %.1f) | cart jumps %d (worst %.1f)\nserver sees %.1f studs/s (peak %.1f) | violations %d",
		workspace:GetAttribute("SpikeMode") or "?",
		if read then engineMode else "?",
		tostring(character:GetAttribute("ServerOwned")),
		case,
		humanoid.WalkSpeed,
		ping,
		fps,
		memory,
		jumps,
		worst,
		cartJumps,
		cartWorst,
		character:GetAttribute("ServerSpeed") or 0,
		character:GetAttribute("ServerPeak") or 0,
		character:GetAttribute("Violations") or 0
	)
end)
