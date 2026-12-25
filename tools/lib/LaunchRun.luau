--!strict
-- Runs the steps of tools/launch, one after another. One that fails stops there and the others go on;
-- running it again looks at what there is and does the rest.
local LaunchForget = require("./LaunchForget")
local LaunchIo = require("./LaunchIo")
local LaunchPictures = require("./LaunchPictures")
local LaunchSettings = require("./LaunchSettings")
local LaunchStore = require("./LaunchStore")
local LaunchTexts = require("./LaunchTexts")

local LaunchRun = {}

local RUN: { [string]: (LaunchIo.World) -> () } = {
	settings = LaunchSettings.settings,
	forget = LaunchForget.forget,
	passes = LaunchStore.passes,
	products = LaunchStore.products,
	badges = LaunchStore.badges,
	languages = LaunchTexts.languages,
	texts = LaunchTexts.texts,
	images = LaunchPictures.images,
	home = LaunchPictures.home,
}
table.freeze(RUN)

LaunchRun.STEPS = table.freeze({
	"settings",
	"forget",
	"passes",
	"products",
	"badges",
	"languages",
	"texts",
	"images",
	"home",
})

-- Runs `world.steps` and returns what went wrong, one text per step.
function LaunchRun.run(world: LaunchIo.World): { string }
	for _, step in world.steps do
		if RUN[step] == nil then
			return { `there is no step "{step}": use {table.concat(LaunchRun.STEPS, ", ")}` }
		end
	end
	if world.mayRetry and #world.steps > 1 then
		return { "--retry creates again what a person has looked for: say one step with it" }
	end
	local problems: { string } = {}
	for _, step in world.steps do
		world.say(`{step}:`)
		local ok, problem = pcall(RUN[step], world)
		if not ok then
			table.insert(problems, `{step}: {problem}`)
			world.say(`  stopped: {problem}`)
		end
	end
	-- Only for information: whatever happens there, what was done has its summary.
	local ok, problem = pcall(LaunchSettings.reach, world)
	if not ok then
		world.say(`reach: not read: {problem}`)
	end
	return problems
end

return LaunchRun
