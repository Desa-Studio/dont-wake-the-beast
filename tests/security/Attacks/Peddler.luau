--!strict
-- Attacks on the night peddler (spec 009, K): buying from him while he is away, from afar, without the coins or
-- the room, and twice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local AttackTypes = require(ReplicatedStorage.Tests.security.Attacks.AttackTypes)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PeddlerSteps = require(ReplicatedStorage.Tests.server.Services.PeddlerSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

type Attack = AttackTypes.Attack
type Scene = Scene.Scene

-- The requests to the night peddler, who is open, by default with the player by his side.
local PEDDLER = "BuyFromPeddler"
local function atPeddler(shelf: number, isFar: boolean?): (scene: Scene) -> Scene.Args
	return function(scene: Scene): Scene.Args
		PeddlerSteps.open(scene.h)
		if not isFar then
			PeddlerSteps.toHim(scene.h, scene.session)
		end
		return { visit = PeddlerRules.at(scene.h.ctx.Night.now()).visit, shelf = shelf }
	end
end
local peddlers: { Attack } = {
	{
		name = "the peddler while he is away",
		action = PEDDLER,
		code = "peddler_gone",
		saved = { coins = 1e9 },
		arrange = function(): Scene.Args
			return { visit = 1, shelf = 1 }
		end,
	},
	{
		name = "something of the peddler from the plot",
		action = PEDDLER,
		code = "too_far",
		saved = { coins = 1e9 },
		arrange = atPeddler(1, true),
	},
	{
		name = "something of the peddler without the coins",
		action = PEDDLER,
		code = "no_coins",
		arrange = atPeddler(1),
	},
	{
		name = "a beast of the peddler with the pen full",
		action = PEDDLER,
		code = "pen_full",
		saved = { coins = 1e9, beasts = PenSteps.beasts(10, "meadow_common") },
		arrange = atPeddler(2),
	},
	{
		name = "the same thing of the peddler twice",
		action = PEDDLER,
		code = "sold_out",
		saved = { coins = 1e9 },
		arrange = function(scene: Scene): Scene.Args
			local args = atPeddler(2)(scene)
			Scene.must(scene, PEDDLER, args)
			ServerHarness.step(scene.h, 1)
			return args
		end,
	},
}

return { peddlers }
