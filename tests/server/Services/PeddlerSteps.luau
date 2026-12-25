--!strict
-- PeddlerSteps: the steps the specs of the night peddler share: having him come with something, his next night
-- and walking up to him.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Peddler)
local NightConfig = require(ReplicatedStorage.Shared.Config.Night)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

type Harness = ServerHarness.Harness

-- Long enough for PlayerStateSync to send what changed.
local SEND_SECONDS = 0.2
-- No list of a shelf is as long as this.
local MOST_VISITS = 30

local PeddlerSteps = {}

-- Lets the clock get to `at`, of the clock of the night, in one frame.
function PeddlerSteps.goTo(h: Harness, at: number)
	ServerHarness.step(h, at - h.ctx.Night.now())
	ServerHarness.run(h, SEND_SECONDS)
end

-- Whether he has `goods` in the visit `visit`.
local function brings(visit: number, goods: string): boolean
	for _, ware in PeddlerRules.waresOf(visit) do
		if ware.Goods == goods then
			return true
		end
	end
	return false
end

-- Has him come, the next time he brings `goods` (anything when absent), and open.
function PeddlerSteps.open(h: Harness, goods: string?)
	local visit = PeddlerRules.at(h.ctx.Night.now()).visit
	for _ = 1, MOST_VISITS do
		if goods == nil or brings(visit, goods) then
			break
		end
		visit += Config.EveryNights
	end
	-- The night falls first: a clock that went over it would find him selling.
	PeddlerSteps.goTo(h, visit * NightConfig.EverySeconds)
	PeddlerSteps.goTo(h, visit * NightConfig.EverySeconds + Config.ComeSeconds + 1)
end

-- Lets the clock get to the next night.
function PeddlerSteps.nextNight(h: Harness)
	local index = math.floor(h.ctx.Night.now() / NightConfig.EverySeconds) + 1
	PeddlerSteps.goTo(h, index * NightConfig.EverySeconds)
end

-- Puts the player of `session` in his circle.
function PeddlerSteps.toHim(h: Harness, session: Context.Session)
	local center = Config.At + Config.Circle
	h.ctx.Movement.teleport(session, CFrame.new(center.X, 3, center.Y))
	ServerHarness.run(h, SEND_SECONDS)
end

return PeddlerSteps
