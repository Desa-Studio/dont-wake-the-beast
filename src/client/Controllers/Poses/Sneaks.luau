--!strict
-- Sneaks: who tiptoes by a sleeping beast and who asks for silence there (spec 007, A1). It looks for the
-- beasts near each player a few times per second, and every frame tells the act of who does nothing else.
-- Only Poses uses it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Poses)
local SneakRules = require(ReplicatedStorage.Shared.Rules.SneakRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Acts = require(script.Parent.Acts)

-- A player near a sleeping beast: how far it is, whether they tiptoe and for how long they have stood.
type Sneak = { root: BasePart, gap: number, sneaks: boolean, still: number }

local Sneaks = {}

local near: { [number]: Sneak } = {}

-- How far, on the ground, the nearest of `beasts` is from `at`.
local function gapOf(at: Vector3, beasts: { ClientContext.NearBeast }): number
	local least = math.huge
	for _, beast in beasts do
		local way = beast.position - at
		least = math.min(least, Vector2.new(way.X, way.Z).Magnitude)
	end
	return least
end

-- Looks again at who of `players` is near one of `beasts`, those that sleep.
function Sneaks.look(
	beasts: { ClientContext.NearBeast },
	players: { [number]: Instance },
	rootOf: (userId: number) -> BasePart?
)
	for userId in near do
		if players[userId] == nil or #beasts == 0 then
			near[userId] = nil
		end
	end
	if #beasts == 0 then
		return
	end
	for userId in players do
		local root = rootOf(userId)
		local gap = if root then gapOf(root.Position, beasts) else math.huge
		local entry = near[userId]
		if root == nil or gap > Config.Sneak.LeaveStuds then
			near[userId] = nil
		elseif entry then
			entry.root, entry.gap = root, gap
		else
			near[userId] = { root = root, gap = gap, sneaks = false, still = 0 }
		end
	end
end

-- Adds to `acts` those of who is near a sleeping beast and has none, `seconds` after the last time.
-- `runs` tells who is known to sprint, and `walkOf` how fast each one walks.
function Sneaks.read(
	acts: { [number]: Acts.Act },
	seconds: number,
	runs: (userId: number) -> boolean,
	walkOf: (userId: number) -> number
)
	for userId, entry in near do
		if acts[userId] then
			entry.sneaks, entry.still = false, 0
			continue
		end
		local velocity = entry.root.AssemblyLinearVelocity
		local pace = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		entry.still = if pace > Config.Pull.MovingSpeed then 0 else entry.still + seconds
		local shown = if runs(userId) then math.huge else pace
		entry.sneaks = SneakRules.sneaks(entry.sneaks, entry.gap, shown, walkOf(userId))
		if entry.sneaks then
			acts[userId] = if SneakRules.hushes(entry.still) then "hush" else "sneak"
		end
	end
end

return Sneaks
