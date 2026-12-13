--!strict
-- Throwaway spike for trial D40 (R001-T013): does Server Authority carry a character with a box
-- in its arms and a cart pulled on foot without visible jumps? Not part of the game.
-- `SpikeMode` on the Workspace says which project built the place: "authority" (the server runs
-- the simulation and clients predict) or "fallback" (the client moves, the server samples).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MODE = workspace:GetAttribute("SpikeMode") or "authority"
local TRACK_WIDTH = 14
local FAST_FACTOR = 1.4
local BASE_SPEED = 16
-- Fallback mode: how often the server looks at where the client put the character.
local SAMPLE_SECONDS = 0.25
-- Fallback mode: how far past the allowed speed a sample may be before it counts.
local SPEED_SLACK = 1.5

type Rig = { case: string, parts: { Instance } }

local rigs: { [Player]: Rig } = {}

local function part(props: { [string]: any }): Part
	local made = Instance.new("Part")
	made.Anchored = true
	made.TopSurface = Enum.SurfaceType.Smooth
	made.BottomSurface = Enum.SurfaceType.Smooth
	for name, value in props do
		(made :: any)[name] = value
	end
	return made
end

-- The track: about 200 studs of walking with three turns, two ramps and a row of bumps.
local function buildTrack(): Model
	local track = Instance.new("Model")
	track.Name = "Track"
	local cursor = CFrame.new(0, 0, -12)
	local function straight(length: number, color: Color3)
		part({
			Name = "Straight",
			Size = Vector3.new(TRACK_WIDTH, 1, length),
			CFrame = cursor * CFrame.new(0, -0.5, -length / 2),
			Color = color,
			Parent = track,
		})
		cursor *= CFrame.new(0, 0, -length)
	end
	local function turn(degrees: number)
		part({
			Name = "Corner",
			Size = Vector3.new(TRACK_WIDTH * 1.5, 1, TRACK_WIDTH * 1.5),
			CFrame = cursor * CFrame.new(0, -0.5, -TRACK_WIDTH / 2),
			Color = Color3.fromRGB(120, 124, 135),
			Parent = track,
		})
		cursor *= CFrame.new(0, 0, -TRACK_WIDTH / 2) * CFrame.Angles(0, math.rad(degrees), 0)
		cursor *= CFrame.new(0, 0, -TRACK_WIDTH / 2)
	end
	local function ramp(length: number, degrees: number)
		cursor *= CFrame.Angles(math.rad(degrees), 0, 0)
		straight(length, Color3.fromRGB(214, 143, 67))
		cursor *= CFrame.Angles(math.rad(-degrees), 0, 0)
	end
	local grey = Color3.fromRGB(163, 166, 175)
	straight(45, grey)
	turn(45)
	straight(30, grey)
	ramp(24, 14)
	straight(14, grey)
	ramp(24, -14)
	turn(-90)
	local bumpsStart = cursor
	straight(40, grey)
	for index = 1, 10 do
		part({
			Name = "Bump",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(TRACK_WIDTH, 1.4, 1.4),
			CFrame = bumpsStart * CFrame.new(0, -0.35, -4 - index * 3.2),
			Color = Color3.fromRGB(230, 86, 86),
			Parent = track,
		})
	end
	turn(45)
	straight(45, grey)
	part({
		Name = "Finish",
		Size = Vector3.new(24, 1, 24),
		CFrame = cursor * CFrame.new(0, -0.5, -12),
		Color = Color3.fromRGB(88, 201, 120),
		Parent = track,
	})
	track.Parent = workspace
	return track
end

local function clearRig(player: Player)
	local rig = rigs[player]
	if rig then
		for _, item in rig.parts do
			item:Destroy()
		end
	end
	rigs[player] = nil
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Case A: a box welded in front of the chest, like a beast carried in the arms.
local function carryBox(player: Player, root: BasePart): { Instance }
	local box = part({
		Name = "CarriedBox",
		Anchored = false,
		CanCollide = false,
		Size = Vector3.new(2.6, 2.6, 2.6),
		Color = Color3.fromRGB(255, 196, 61),
		CustomPhysicalProperties = PhysicalProperties.new(0.35, 0.3, 0.2),
	})
	box.CFrame = root.CFrame * CFrame.new(0, 0.4, -2.2)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = box
	weld.Parent = box
	box.Parent = player.Character
	return { box }
end

-- Case B: a cart of one assembly on skids, decorations without mass, one hitch to the character.
local function pullCart(player: Player, root: BasePart): { Instance }
	local cart = Instance.new("Model")
	cart.Name = "Cart"
	local body = part({
		Name = "Body",
		Anchored = false,
		Size = Vector3.new(5, 1.2, 7),
		Color = Color3.fromRGB(120, 86, 60),
		CustomPhysicalProperties = PhysicalProperties.new(0.5, 0.08, 0.1, 1, 1),
	})
	body.CFrame = root.CFrame * CFrame.new(0, -1.6, 8)
	body.Parent = cart
	for index, offset in
		{
			Vector3.new(-2.3, 1.6, -3.3),
			Vector3.new(2.3, 1.6, -3.3),
			Vector3.new(-2.3, 1.6, 3.3),
			Vector3.new(2.3, 1.6, 3.3),
		}
	do
		local post = part({
			Name = `Post{index}`,
			Anchored = false,
			Massless = true,
			CanCollide = false,
			Size = Vector3.new(0.4, 2.4, 0.4),
			Color = Color3.fromRGB(70, 50, 36),
		})
		post.CFrame = body.CFrame * CFrame.new(offset)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = post
		weld.Parent = post
		post.Parent = cart
	end
	local onCart = Instance.new("Attachment")
	onCart.Name = "Hitch"
	onCart.Position = Vector3.new(0, 0.2, -3.5)
	onCart.Parent = body
	local onRoot = Instance.new("Attachment")
	onRoot.Name = "CartHitch"
	onRoot.Position = Vector3.new(0, -1.2, 0.6)
	onRoot.Parent = root
	local rod = Instance.new("RodConstraint")
	rod.Attachment0 = onRoot
	rod.Attachment1 = onCart
	rod.Length = 4
	rod.Visible = true
	rod.Parent = body
	cart.PrimaryPart = body
	cart.Parent = workspace
	if MODE == "fallback" then
		-- The reserve path of the guide: the client that pulls the cart also simulates it.
		body:SetNetworkOwner(player)
	end
	return { cart, onRoot }
end

local function setCase(player: Player, case: string)
	clearRig(player)
	local root = rootOf(player)
	local character = player.Character
	if not root or not character then
		return
	end
	local parts: { Instance } = {}
	if case == "box" then
		parts = carryBox(player, root)
	elseif case == "cart" then
		parts = pullCart(player, root)
	end
	rigs[player] = { case = case, parts = parts }
	character:SetAttribute("SpikeCase", case)
end

local function toggleSpeed(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid then
		return
	end
	local fast = not character:GetAttribute("SpikeFast")
	character:SetAttribute("SpikeFast", fast)
	humanoid.WalkSpeed = if fast then BASE_SPEED * FAST_FACTOR else BASE_SPEED
end

-- The start pad with one pedestal per choice.
local function buildStart()
	local start = Instance.new("SpawnLocation")
	start.Name = "Start"
	start.Anchored = true
	start.Size = Vector3.new(30, 1, 24)
	start.CFrame = CFrame.new(0, -0.5, 0)
	start.Parent = workspace
	local choices: { { text: string, x: number, run: (Player) -> () } } = {
		{
			text = "Empty hands",
			x = -11,
			run = function(player)
				setCase(player, "none")
			end,
		},
		{
			text = "Carry box",
			x = -4,
			run = function(player)
				setCase(player, "box")
			end,
		},
		{
			text = "Pull cart",
			x = 4,
			run = function(player)
				setCase(player, "cart")
			end,
		},
		{ text = "Speed x1.4 on/off", x = 11, run = toggleSpeed },
	}
	for _, choice in choices do
		local pedestal = part({
			Name = choice.text,
			Size = Vector3.new(2, 3, 2),
			CFrame = CFrame.new(choice.x, 1.5, 9),
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(86, 156, 255),
			Parent = workspace,
		})
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = choice.text
		prompt.HoldDuration = 0.3
		prompt.MaxActivationDistance = 7
		prompt.RequiresLineOfSight = false
		prompt.Parent = pedestal
		prompt.Triggered:Connect(choice.run)
	end
end

-- What the server sees of each character, for the readout of the client and for the cheat test.
local function watch()
	local last: { [Player]: Vector3 } = {}
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed < SAMPLE_SECONDS then
			return
		end
		for _, player in Players:GetPlayers() do
			local root = rootOf(player)
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if root and character and humanoid then
				-- Under Server Authority nobody owns the character but the server.
				local owned, owner = pcall(root.GetNetworkOwner, root)
				character:SetAttribute("ServerOwned", owned and owner == nil)
				local flat = Vector3.new(root.Position.X, 0, root.Position.Z)
				local before = last[player]
				if before then
					local speed = (flat - before).Magnitude / elapsed
					character:SetAttribute("ServerSpeed", math.round(speed * 10) / 10)
					local peak = character:GetAttribute("ServerPeak") or 0
					character:SetAttribute(
						"ServerPeak",
						math.max(peak, math.round(speed * 10) / 10)
					)
					if MODE == "fallback" and speed > humanoid.WalkSpeed * SPEED_SLACK then
						local count = (character:GetAttribute("Violations") or 0) + 1
						character:SetAttribute("Violations", count)
					end
				end
				last[player] = flat
			else
				last[player] = nil
			end
		end
		elapsed = 0
	end)
end

Players.PlayerAdded:Connect(function(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		clearRig(player)
		character:SetAttribute("SpikeCase", "none")
		character:SetAttribute("SpikeFast", false)
	end)
end)
Players.PlayerRemoving:Connect(clearRig)

workspace:SetAttribute("SpikeMode", MODE)
buildStart()
buildTrack()
watch()
print(`[spike] mode {MODE}`)
