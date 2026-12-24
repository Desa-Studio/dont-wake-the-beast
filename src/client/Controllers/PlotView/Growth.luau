--!strict
-- Growth: a pen that is built again: from the front to the back, what stood gives way to what comes, which
-- rises from the ground a piece after another behind a line of dust, and the rails run out (spec 007, P1).
-- When each piece stands is of Rules/PlotLookRules.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlotLooks = require(ReplicatedStorage.Shared.Config.PlotLooks)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local PlotLookRules = require(ReplicatedStorage.Shared.Rules.PlotLookRules)
local Assembly = require(script.Parent.Assembly)

type Assembly = Assembly.Assembly
type Item = Assembly.Item

export type Growth = {
	read before: Assembly?,
	read after: Assembly,
	read dust: BasePart,
	read emitter: ParticleEmitter,
	seconds: number,
}

-- How far under its place a piece starts, in studs.
local DEPTH = 3
-- A part cannot be smaller.
local LEAST = 0.05
local DUST_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local DUST_COLOR = ColorSequence.new(Color3.fromRGB(226, 208, 170))
local DUST_THROUGH = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.55),
	NumberSequenceKeypoint.new(1, 1),
})
local DUST_SIZE = NumberSequence.new(2.5, 6)

local Growth = {}

local function sizeAt(item: Item, share: number): Vector3
	local size = if item.long
		then Vector3.new(item.size.X, item.size.Y, item.size.Z * share)
		else item.size * share
	return size:Max(Vector3.one * LEAST)
end

local function place(item: Item, origin: CFrame, seconds: number)
	if item.long then
		local share = PlotLookRules.stretched(item.front, item.back, seconds)
		local size = sizeAt(item, share)
		-- Its front stays where it is.
		item.part.Size = size
		item.part.CFrame = origin * item.frame * CFrame.new(0, 0, (size.Z - item.size.Z) / 2)
		item.part.LocalTransparencyModifier = if share > 0 then 0 else 1
		return
	end
	local share = PlotLookRules.grown(item.front, seconds)
	item.part.Size = sizeAt(item, share)
	item.part.CFrame = origin * CFrame.new(0, DEPTH * (share - 1), 0) * item.frame
	item.part.LocalTransparencyModifier = if share > 0 then 0 else 1
end

-- The line of dust that goes over the plot, at `origin`.
local function buildDust(origin: CFrame, parent: Instance): (BasePart, ParticleEmitter)
	local line = Instance.new("Part")
	line.Name = "Dust"
	line.Anchored = true
	line.CanCollide = false
	line.CanQuery = false
	line.CanTouch = false
	line.Transparency = 1
	line.Size = Vector3.new(WorldConfig.PlotWidth, 1, 1)
	line.CFrame = origin
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = DUST_TEXTURE
	emitter.Color = DUST_COLOR
	emitter.Transparency = DUST_THROUGH
	emitter.Size = DUST_SIZE
	-- What is left of it is gone by the time the last piece stands.
	emitter.Lifetime = NumberRange.new(0.25, PlotLooks.RiseSeconds)
	emitter.Speed = NumberRange.new(3, 7)
	emitter.SpreadAngle = Vector2.new(40, 40)
	emitter.Rate = 45
	emitter.Parent = line
	line.Parent = parent
	return line, emitter
end

-- Starts building `after`, which stands in the world already, over `before`. The dust goes in `parent`.
function Growth.start(before: Assembly?, after: Assembly, parent: Instance): Growth
	local dust, emitter = buildDust(after.origin, parent)
	local growth: Growth = {
		before = before,
		after = after,
		dust = dust,
		emitter = emitter,
		seconds = 0,
	}
	for _, item in after.items do
		place(item, after.origin, 0)
	end
	return growth
end

-- Goes on for `seconds` more. Returns whether everything stands: the caller drops `before` then.
function Growth.step(growth: Growth, seconds: number): boolean
	local was = growth.seconds
	local now = was + seconds
	growth.seconds = now
	local isDone = now >= PlotLooks.GrowSeconds
	local after, before = growth.after, growth.before
	for _, item in after.items do
		-- What stood already, or waits yet, stays as it is.
		local ends = PlotLookRules.arrival(item.back) + PlotLooks.RiseSeconds
		if isDone or (was < ends and now > PlotLookRules.arrival(item.front)) then
			place(item, after.origin, if isDone then PlotLooks.GrowSeconds else now)
		end
	end
	if before then
		for _, item in before.items do
			if now >= PlotLookRules.arrival(item.back) then
				item.part.LocalTransparencyModifier = 1
			end
		end
	end
	local along = math.min(now / (PlotLooks.GrowSeconds - PlotLooks.RiseSeconds), 1)
	growth.dust.CFrame = after.origin * CFrame.new(0, 0.5, along * WorldConfig.PlotDepth)
	growth.emitter.Enabled = along < 1
	return isDone
end

-- Ends `growth` where it is: `after` stands whole and the dust goes.
function Growth.finish(growth: Growth)
	Assembly.settle(growth.after)
	for _, item in growth.after.items do
		item.part.LocalTransparencyModifier = 0
	end
	growth.dust:Destroy()
end

return Growth
