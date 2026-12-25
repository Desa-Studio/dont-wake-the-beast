--!strict
-- Cases for lib/LaunchRun when the line is cut: what Roblox did and could not say.
local Harness = require("../Harness")
local LaunchWorld = require("../LaunchWorld")

local expectContains = Harness.expectContains
local expectEqual = Harness.expectEqual
local test = Harness.test

local newWorld, run, saidBy = LaunchWorld.new, LaunchWorld.run, LaunchWorld.said

local REACH = "audience-reach"
local HOME_CHOICE, HOME_PICTURE = "/personalization/create", "assets/page/thumb-1.jpg"

-- Cuts the line at the next call to an address with `piece`, after Roblox did what it asks.
local function cutAt(world: LaunchWorld.World, piece: string)
	local send = world.fake.send
	world.fake.send = function(request)
		local response = send(request)
		if string.find(request.url, piece, 1, true) then
			world.fake.send = send
			error("the line was cut", 0)
		end
		return response
	end
end

test("its own choice of the home page is not taken for one of a person", function()
	for _, changesAfter in { false, true } do
		local world = newWorld()
		cutAt(world, HOME_CHOICE)
		expectContains(run(world, true, { "home" }), "cut", "problem")
		assert(world.fake.active, "Roblox did it")
		if changesAfter then
			world.files[HOME_PICTURE] = "another picture"
		end
		expectEqual(run(world, true, { "home" }), "", `again, {changesAfter}`)
	end
end)

test("a choice of the home page that never arrived leaves the one before as its own", function()
	local world = newWorld()
	run(world, true, { "home" })
	local first = world.fake.active
	world.files[HOME_PICTURE] = "another picture"
	cutAt(world, HOME_CHOICE)
	expectContains(run(world, true, { "home" }), "cut", "problem")
	world.fake.active = first
	expectEqual(run(world, true, { "home" }), "", "again")
end)

test("replacing the choice of a person that Roblox refused has to be said again", function()
	local world = newWorld()
	world.fake.active = { "of a person" }
	world.mayReplace = true
	local send = world.fake.send
	world.fake.send = function(request)
		if string.find(request.url, HOME_CHOICE, 1, true) then
			return { ok = false, statusCode = 403, body = "{}" }
		end
		return send(request)
	end
	expectContains(run(world, true, { "home" }), "403", "refused")
	world.fake.send, world.mayReplace = send, false
	expectContains(run(world, true, { "home" }), "--replace", "problem")
	expectEqual(assert(world.fake.active, "active")[1], "of a person", "still theirs")
end)

test("after a cut, the choice of a person is still theirs", function()
	local world = newWorld()
	cutAt(world, HOME_CHOICE)
	run(world, true, { "home" })
	world.fake.active = { "of a person" }
	expectContains(run(world, true, { "home" }), "--replace", "problem")
end)

test("a cut while it looks at the reach does not lose the summary of what was done", function()
	local world = newWorld()
	world.fake.refuse["POST https://apis.roblox.com/game-passes"] =
		{ ok = false, statusCode = 400, body = "{}" }
	cutAt(world, REACH)
	expectContains(run(world, true, { "passes" }), "passes:", "the summary")
	expectContains(saidBy(world), "reach: not read", "the reach")
end)

return {}
