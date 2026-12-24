--!strict
-- Flock: the birds that sleep on a giant and fly off as it stirs (Config/GiantLooks.Birds): two wings of a
-- block each, up and away on every side, smaller as they go. Made once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GiantLooks = require(ReplicatedStorage.Shared.Config.GiantLooks)
local Blocks = require(script.Parent.Blocks)

local LOOK = GiantLooks.Birds
-- The golden angle sends each one its own way.
local SPREAD = math.pi * (3 - math.sqrt(5))
-- How long after the one before each one leaves, in seconds, and the share of its way in which it is gone.
local APART, GONE = 0.12, 0.15

type Bird = { read left: Part, read right: Part }

local Flock = {}

local folder: Folder? = nil
local home: Instance? = nil
local birds: { Bird } = {}
local from: Vector3? = nil
local elapsed = 0

-- Makes the birds, out of sight, for `parent`.
function Flock.mount(parent: Instance)
	local made = Instance.new("Folder")
	made.Name = "GiantBirds"
	for index = 1, LOOK.Count do
		local color = LOOK.Colors[(index - 1) % #LOOK.Colors + 1]
		table.insert(birds, {
			left = Blocks.part("Wing", LOOK.Wing, color, made),
			right = Blocks.part("Wing", LOOK.Wing, color, made),
		})
	end
	folder, home = made, parent
end

-- Takes the birds of a flight away.
function Flock.stop()
	from = nil
	if folder then
		folder.Parent = nil
	end
end

function Flock.clear()
	Flock.stop()
	if folder then
		folder:Destroy()
	end
	table.clear(birds)
	folder, home = nil, nil
end

-- They fly off from `crown`.
function Flock.scatter(crown: Vector3)
	if folder then
		from, elapsed = crown, 0
		folder.Parent = home
	end
end

-- Moves the flight on by `seconds`.
function Flock.step(seconds: number)
	local start = from
	if start == nil then
		return
	end
	elapsed += seconds
	if elapsed >= LOOK.Seconds + LOOK.Count * APART then
		Flock.stop()
		return
	end
	for index, bird in birds do
		local done = math.clamp((elapsed - index * APART) / LOOK.Seconds, 0, 1)
		local angle = index * SPREAD
		local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local perch = start + way * (6 + index)
		-- Up first and then away.
		local at = perch
			+ way * LOOK.Away * done ^ 1.4
			+ Vector3.new(0, LOOK.Rise * (1 - (1 - done) ^ 2), 0)
		local body = CFrame.lookAt(at, at + way + Vector3.new(0, 0.5 * (1 - done), 0))
		local fold = 0.9 * math.sin((elapsed * LOOK.Flaps + index * 0.37) * 2 * math.pi)
		local size = math.min(1, (1 - done) / GONE)
		local wing = LOOK.Wing * math.max(size, 0.05)
		bird.left.Size, bird.right.Size = wing, wing
		bird.left.CFrame = body * CFrame.Angles(0, 0, -fold) * CFrame.new(-wing.X / 2, 0, 0)
		bird.right.CFrame = body * CFrame.Angles(0, 0, fold) * CFrame.new(wing.X / 2, 0, 0)
	end
end

return Flock
