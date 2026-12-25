--!strict
-- The passes, the products and the badges of tools/launch. Roblox deletes none of them, so each one is
-- looked for, by its id and by its name, before it is created.
local LaunchCalls = require("./LaunchCalls")
local LaunchIo = require("./LaunchIo")
local LaunchPlan = require("./LaunchPlan")

type World = LaunchIo.World
type Json = LaunchIo.Json
type Kind = "pass" | "product" | "badge"

local LaunchStore = {}

local SHOP = "src/shared/Config/Shop.luau"
local BADGES = "src/shared/Config/Badges.luau"
-- What Roblox answers when a badge would cost more than what it was told to accept.
local COSTS_MORE = 18

-- The names of the answers for passes and for products.
local FIELDS: { [string]: { list: string, id: string } } = {
	pass = { list = "gamePasses", id = "gamePassId" },
	product = { list = "developerProducts", id = "productId" },
}
table.freeze(FIELDS)

local function fileOf(kind: Kind): string
	return if kind == "badge" then BADGES else SHOP
end

-- Writes an id in the configuration of the game, unless it is already there.
local function keepId(world: World, kind: Kind, key: string, name: string, id: number)
	local path = fileOf(kind)
	if LaunchPlan.idIn(kind, world.read(path), key) == id then
		return
	end
	LaunchIo.act(world, `write the id {id} of {name} in {path}`, function()
		local written = LaunchPlan.withId(kind, world.read(path), key, id)
		if written == nil then
			error(`{path} has no row {key}: write its id {id} by hand`, 0)
		end
		world.write(path, written)
	end)
end

-- Finds one in the list of Roblox by the id the game has or by its name. Two with that name are a
-- question for a person.
local function find(list: { Json }, idField: string, id: number?, name: string): Json?
	local found: Json? = nil
	for _, one in list do
		if one[idField] == id then
			return one
		elseif one.name == name then
			if found then
				error(`Roblox has two called {name}: rename the one that is not used`, 0)
			end
			found = one
		end
	end
	return found
end

local function goodsIn(world: World, kind: "pass" | "product"): { Json }
	local all: { Json } = {}
	local token: string? = nil
	repeat
		local answer = LaunchIo.call(world, LaunchCalls.goods(kind, world.target, token))
		local page = answer[FIELDS[kind].list]
		if type(page) ~= "table" then
			error(`Roblox did not answer with the list of each {kind}`, 0)
		end
		table.move(page, 1, #page, #all + 1, all)
		token = answer.nextPageToken
	until token == nil or token == ""
	return all
end

local function isUpToDate(good: LaunchPlan.Good, one: Json): boolean
	local price = LaunchIo.object(one, "priceInformation").defaultPriceInRobux
	return one.name == good.name
		and one.description == good.text
		and price == good.robux
		and one.isForSale == true
		and one.isManagedPricingEnabled ~= true
end

local function putGoods(world: World, kind: "pass" | "product", goods: { LaunchPlan.Good })
	local fields = FIELDS[kind]
	local list = goodsIn(world, kind)
	local shop = world.read(SHOP)
	-- All of them are looked for before the first one is created: nothing is half done by a doubt.
	local existing: { [string]: Json } = {}
	for _, good in goods do
		existing[good.key] =
			find(list, fields.id, LaunchPlan.idIn(kind, shop, good.key), good.name) :: any
	end
	for _, good in goods do
		local label = `the {kind} {good.name} ({good.robux} Robux)`
		local one = existing[good.key]
		if one == nil then
			LaunchIo.act(world, `create {label}`, function()
				local picture = world.read(good.icon)
				local call = LaunchCalls.createGood(good, world.target, picture)
				keepId(world, kind, good.key, good.name, LaunchIo.call(world, call)[fields.id])
			end)
			continue
		end
		if isUpToDate(good, one) then
			world.say(`  {label} is there`)
		else
			LaunchIo.act(world, `change {label}`, function()
				LaunchIo.call(world, LaunchCalls.updateGood(good, world.target, one[fields.id]))
			end)
		end
		keepId(world, kind, good.key, good.name, one[fields.id])
	end
end

function LaunchStore.passes(world: World)
	putGoods(world, "pass", world.plan.passes)
end

function LaunchStore.products(world: World)
	putGoods(world, "product", world.plan.products)
end

local function badgesIn(world: World): { Json }
	local all: { Json } = {}
	local cursor: string? = nil
	repeat
		local answer = LaunchIo.call(world, LaunchCalls.badges(world.target, cursor))
		if type(answer.data) ~= "table" then
			error("Roblox did not answer with the list of badges", 0)
		end
		table.move(answer.data, 1, #answer.data, #all + 1, all)
		cursor = answer.nextPageCursor
	until cursor == nil or cursor == ""
	return all
end

local function createBadge(world: World, badge: LaunchPlan.Badge)
	local call = LaunchCalls.createBadge(badge, world.target, world.read(badge.icon))
	local answer, problem, refusal = LaunchIo.try(world, call)
	if answer then
		keepId(world, "badge", badge.key, badge.name, answer.id)
		return
	end
	local errors = refusal and refusal.errors
	local isCost = type(errors) == "table" and errors[1] and errors[1].code == COSTS_MORE
	if isCost then
		error(`Roblox asks Robux for {badge.name} today, so nothing was spent; run it tomorrow`, 0)
	end
	error(problem, 0)
end

-- Creates the badges that still fit in the free ones of today.
function LaunchStore.badges(world: World)
	local list = badgesIn(world)
	local source, today = world.read(BADGES), world.today()
	local free = LaunchPlan.FREE_BADGES
	for _, one in list do
		if string.sub(tostring(one.created), 1, 10) == today then
			free -= 1
		end
	end
	for _, badge in world.plan.badges do
		local one = find(list, "id", LaunchPlan.idIn("badge", source, badge.key), badge.name)
		if one then
			local isSame = one.name == badge.name and one.description == badge.text and one.enabled
			world.say(
				`  the badge {badge.name} is there{if isSame
					then ""
					else ", with another text or off: look at it"}`
			)
			keepId(world, "badge", badge.key, badge.name, one.id)
		elseif free <= 0 then
			world.say(
				`  the badge {badge.name} waits for tomorrow: today's five free ones are used`
			)
		else
			free -= 1
			LaunchIo.act(world, `create the badge {badge.name}, for 0 Robux`, function()
				createBadge(world, badge)
			end)
		end
	end
end

return LaunchStore
