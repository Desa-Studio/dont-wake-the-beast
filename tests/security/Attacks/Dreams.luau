--!strict
-- Attacks on the Dream Bed (spec 010, P): a dream for a beast that is not there or cannot grow, two at once,
-- a dream started over, and the sale of who sleeps.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Scene = require(ReplicatedStorage.Tests.security.Scene)
local AttackTypes = require(ReplicatedStorage.Tests.security.Attacks.AttackTypes)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

type Attack = AttackTypes.Attack
type Scene = Scene.Scene

local function with(args: Scene.Args): (scene: Scene) -> Scene.Args
	return function(): Scene.Args
		return args
	end
end

-- A normal beast and one as big as they get.
local PEN: PenSteps.Saved = {
	beasts = { { species = "meadow_common" }, { species = "swamp_rare", size = "Large" } },
}
local BED = "DreamBed"
-- A pen with its first beast in the bed for hours still, on the clock of any test.
local DREAMING: PenSteps.Saved = {
	beasts = { { species = "meadow_common", wakesAt = 1e10 }, { species = "swamp_rare" } },
}
-- The same with no room for another one.
local FULL: PenSteps.Saved = { beasts = PenSteps.beasts(10, "meadow_common") }
FULL.beasts[1].wakesAt = 1e10

local dreams: { Attack } = {
	{
		name = "a dream for a beast of another size",
		action = BED,
		code = "no_such_beast",
		saved = PEN,
		arrange = with({ index = 1, species = "meadow_common", size = "Small", on = true }),
	},
	{
		name = "a dream for a beast as big as they get",
		action = BED,
		code = "no_growth",
		saved = PEN,
		arrange = with({ index = 2, species = "swamp_rare", size = "Large", on = true }),
	},
	{
		name = "a second beast in the bed",
		action = BED,
		code = "bed_taken",
		saved = DREAMING,
		arrange = with({ index = 2, species = "swamp_rare", on = true }),
	},
	{
		name = "the same beast in the bed again, to start its dream over",
		action = BED,
		code = "bed_taken",
		saved = DREAMING,
		arrange = with({ index = 1, species = "meadow_common", on = true }),
	},
	{
		name = "a beast out of the bed that is not in it",
		action = BED,
		code = "not_asleep",
		saved = DREAMING,
		arrange = with({ index = 2, species = "swamp_rare", on = false }),
	},
	{
		name = "a sale of the beast that sleeps",
		action = "SellBeast",
		code = "asleep",
		saved = DREAMING,
		arrange = with({ index = 1, species = "meadow_common" }),
	},
	{
		name = "the beast that sleeps, to make room for the one that comes",
		action = "ResolveFullPen",
		code = "asleep",
		saved = FULL,
		arrange = function(scene: Scene): Scene.Args
			PenSteps.carryHome(scene.h, scene.player, scene.session)
			return { index = 1, species = "meadow_common" }
		end,
	},
}

return { dreams }
