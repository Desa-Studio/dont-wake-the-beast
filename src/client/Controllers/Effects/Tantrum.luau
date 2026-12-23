--!strict
-- Tantrum: the puffs a beast that gets away awake throws where its body is, from a reserve. The
-- shake of its drawing is BeastView's and the only half that shows in `Low`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)

-- The puffs of one tantrum, and how long it has left; 0 while it waits in the reserve.
type Entry = { spot: Part, emitter: ParticleEmitter, left: number }

local Tantrum = {}

local parent: Instance? = nil
local entries: { Entry } = {}
local detail: Creature.Detail = "High"

local function build(folder: Instance): Entry
	local spot = Instance.new("Part")
	spot.Name = "Tantrum"
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanTouch = false
	spot.CanQuery = false
	spot.Transparency = 1
	spot.Size = Vector3.one
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Rate = BeastLook.TantrumRate
	emitter.Lifetime = NumberRange.new(BeastLook.TantrumLifetime)
	emitter.Speed = NumberRange.new(BeastLook.TantrumSpeed)
	emitter.SpreadAngle = Vector2.new(BeastLook.TantrumSpread, BeastLook.TantrumSpread)
	emitter.Size = NumberSequence.new(BeastLook.TantrumSize, 0)
	emitter.Color = ColorSequence.new(BeastLook.TantrumColor)
	emitter.Parent = spot
	spot.Parent = folder
	return { spot = spot, emitter = emitter, left = 0 }
end

-- An entry from the reserve, or a new one when every one in it is playing.
local function free(folder: Instance): Entry
	for _, entry in entries do
		if entry.left <= 0 then
			return entry
		end
	end
	local entry = build(folder)
	table.insert(entries, entry)
	return entry
end

-- Says where the puffs go in the world.
function Tantrum.mount(folder: Instance)
	parent = folder
end

-- Throws the puffs of a tantrum at `at`; none in `Low`.
function Tantrum.play(at: CFrame)
	local folder = parent
	if folder == nil or detail == "Low" then
		return
	end
	local entry = free(folder)
	entry.spot.CFrame = at
	entry.left = BeastLook.TantrumSeconds
	entry.emitter.Enabled = true
end

-- Ends the tantrums whose time is over, which go back to the reserve.
function Tantrum.step(seconds: number)
	for _, entry in entries do
		if entry.left > 0 then
			entry.left -= seconds
			entry.emitter.Enabled = entry.left > 0
		end
	end
end

-- Shows the puffs from now on, or puts out those that play and shows none.
function Tantrum.setDetail(wanted: Creature.Detail)
	detail = wanted
	for _, entry in if wanted == "Low" then entries else {} do
		entry.left = 0
		entry.emitter.Enabled = false
		entry.emitter:Clear()
	end
end

return Tantrum
