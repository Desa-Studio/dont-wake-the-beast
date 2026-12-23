--!strict
-- Hud: the states of the HUD that Layouts checks. R001-T116 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(script.Parent.Steps)

type Harness = ClientHarness.Harness

local HUD: { Steps.State } = {
	{
		name = "Hud.Fresh",
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			local tutorial = { step = 1, goal = "capture" }
			Steps.push(harness, { plot = 1, calmCharges = 2, coins = 0, tutorial = tutorial })
		end,
	},
	{
		name = "Hud.Carrying",
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			Steps.push(harness, Steps.trip(6, { coins = 3200000, speed = 12500 }))
		end,
	},
	{
		name = "Hud.AtTheBarrier",
		seed = function(harness: Harness)
			harness.ownPosition = Steps.barrier
			Steps.push(harness, Steps.trip(6))
		end,
	},
	{
		name = "Hud.AtTheTreadmill",
		seed = function(harness: Harness)
			harness.ownPosition = Steps.treadmill
			Steps.push(harness, Steps.trip(0))
		end,
	},
	{
		name = "Hud.Capturing",
		seed = function(harness: Harness)
			harness.ownPosition = Steps.wild
			local running = { calm = { endsAt = 1002 }, drinkUntil = 1200 }
			Steps.push(harness, Steps.trip(5, running))
			ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
			ClientHarness.check(harness)
			-- Reason: the context types this signal as one that is only listened to.
			local carry =
				require(StarterPlayer.StarterPlayerScripts.Client.Controllers.Carry) :: any
			carry.CaptureProgress:Fire(0.5)
		end,
	},
	{
		name = "Hud.CartBroken",
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			local cage = { value = 0, at = 1000, rate = 0 }
			local cart = { index = 5, slots = 6, mode = "broken", cage = cage, cageMax = 300 }
			Steps.push(harness, Steps.trip(0, { cart = cart, coins = 3200000 }))
		end,
	},
	{
		name = "Hud.SecondChance",
		seed = function(harness: Harness)
			harness.ownPosition = Steps.wild
			local now = harness.clock:now()
			local escape = { openedAt = now, endsAt = now + 5, requested = false }
			Steps.push(harness, Steps.trip(1, { escape = escape }))
		end,
	},
	{
		name = "Hud.Legendary",
		seed = function(harness: Harness)
			harness.ownPosition = Steps.wild
			local legendary = { species = "meadow_legendary", biome = "Meadow" }
			Steps.push(harness, Steps.trip(1, { legendary = legendary }))
		end,
	},
}
table.freeze(HUD)

return HUD
