--!strict
-- Attacks on the giant that wakes up (spec 007, G1): calming it from where nobody can, or when there is
-- none.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Scene = require(ReplicatedStorage.Tests.security.Scene)
local AttackTypes = require(ReplicatedStorage.Tests.security.Attacks.AttackTypes)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local GiantSteps = require(ReplicatedStorage.Tests.server.Services.Giant.GiantSteps)

type Attack = AttackTypes.Attack
type Scene = Scene.Scene

local ACTION = "GiantCalm"
local GIANT = "Bull"

local function onALight(scene: Scene)
	GiantSteps.put(scene.h, scene.session, GiantSteps.light(GIANT, 1))
end

local calms: { Attack } = {
	{
		name = "calming a giant while none wakes up",
		action = ACTION,
		code = "not_available",
		arrange = function(scene: Scene): Scene.Args
			onALight(scene)
			return { on = true }
		end,
	},
	{
		name = "calming a giant from the plot",
		action = ACTION,
		code = "too_far",
		arrange = function(scene: Scene): Scene.Args
			GiantSteps.wake(scene.h, GIANT)
			Scene.put(scene, Scene.ownPlot(scene).spawn)
			return { on = true }
		end,
	},
	{
		name = "calming a giant with a beast in the arms",
		action = ACTION,
		code = "carrying",
		arrange = function(scene: Scene): Scene.Args
			GiantSteps.wake(scene.h, GIANT)
			CartSteps.capture(scene.h, scene.session)
			onALight(scene)
			return { on = true }
		end,
	},
}

return { calms }
