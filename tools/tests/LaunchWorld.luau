--!strict
-- Runs tools/launch against a Roblox and a disk that live in memory.
local FakeRoblox = require("./FakeRoblox")
local LaunchCalls = require("../lib/LaunchCalls")
local LaunchFixture = require("./LaunchFixture")
local LaunchPlan = require("../lib/LaunchPlan")
local LaunchRun = require("../lib/LaunchRun")

local LaunchWorld = {}

LaunchWorld.SHOP = "src/shared/Config/Shop.luau"
LaunchWorld.BADGES = "src/shared/Config/Badges.luau"
LaunchWorld.RECORD = "tools/launch-record.json"

export type World = {
	fake: FakeRoblox.Fake,
	files: { [string]: string },
	said: { string },
	environment: string,
	mayReplace: boolean,
	mayRetry: boolean,
}

-- A game just created, and a repository without ids.
function LaunchWorld.new(): World
	return {
		fake = FakeRoblox.new(),
		files = {
			[LaunchWorld.SHOP] = LaunchFixture.SHOP,
			[LaunchWorld.BADGES] = LaunchFixture.BADGES,
		},
		said = {},
		environment = "production",
		mayReplace = false,
		mayRetry = false,
	}
end

-- Runs the steps on that world and returns the problems it ends with, in one text.
function LaunchWorld.run(world: World, mayWrite: boolean, steps: { string }?): string
	local target =
		assert(LaunchCalls.targetOf(LaunchFixture.ENVIRONMENT, world.environment), "target")
	local problems = LaunchRun.run({
		plan = LaunchPlan.of(LaunchFixture.sources()),
		target = target,
		steps = steps or LaunchRun.STEPS,
		mayWrite = mayWrite,
		mayReplace = world.mayReplace,
		mayRetry = world.mayRetry,
		send = world.fake.send,
		read = function(path)
			return world.files[path] or `picture {path}`
		end,
		exists = function(path)
			return world.files[path] ~= nil
		end,
		write = function(path, text)
			assert(mayWrite, "showing writes no file")
			world.files[path] = text
		end,
		say = function(line)
			table.insert(world.said, line)
		end,
		wait = function() end,
		today = function()
			return world.fake.today
		end,
	})
	return table.concat(problems, "\n")
end

-- Returns everything it has said, in one text.
function LaunchWorld.said(world: World): string
	return table.concat(world.said, "\n")
end

return LaunchWorld
