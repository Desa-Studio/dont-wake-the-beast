--!strict
-- The passes, the products and the badges of tools/launch. Roblox deletes none of them, so each one is
-- looked for, by its id and by its name, before it is created.
local LaunchCalls = require("./LaunchCalls")
local LaunchIo = require("./LaunchIo")
local LaunchHttp = require("./LaunchHttp")
local LaunchIds = require("./LaunchIds")
local LaunchPlan = require("./LaunchPlan")
local LaunchRecord = require("./LaunchRecord")

type World = LaunchIo.World
type Json = LaunchIo.Json
type Kind = LaunchIds.Kind

local LaunchStore = {}

-- In place of its id in the record, while nobody knows whether Roblox created it.
local PENDING = "pending"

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

local function recordKey(world: World, kind: Kind, key: string): string
	return `{world.target.universeId}:{kind}:{key}`
end

-- Remembers an id for this game and writes it in the configuration, unless it is already there. An answer
-- without an id stops here: the next run finds what it created by its name.
local function keepId(world: World, kind: Kind, key: string, name: string, id: unknown)
	if type(id) ~= "number" or id <= 0 then
		error(`Roblox did not say the id of {name}: run it again to find it`, 0)
	end
	local record, slot = LaunchRecord.read(world), recordKey(world, kind, key)
	if world.mayWrite and record.goods[slot] ~= tostring(id) then
		record.goods[slot] = tostring(id)
		LaunchRecord.save(world, record)
	end
	local path = fileOf(kind)
	if LaunchIds.idIn(kind, world.target.environment, world.read(path), key) == id then
		return
	end
	LaunchIo.act(world, `write the id {id} of {name} in {path}`, function()
		local written = LaunchIds.withId(kind, world.target.environment, world.read(path), key, id)
		if written == nil then
			error(`{path} has no row {key}: write its id {id} by hand`, 0)
		end
		world.write(path, written)
	end)
end

-- Finds one in the list of Roblox: by the id this tool remembers for this game, by the one the game has
-- or by its name. What it created and is not listed, and two with that name, stop the step.
local function find(
	world: World,
	kind: Kind,
	key: string,
	name: string,
	list: { Json },
	idField: string
): Json?
	local kept = LaunchRecord.read(world).goods[recordKey(world, kind, key)]
	local own = tonumber(kept)
	local id = own or LaunchIds.idIn(kind, world.target.environment, world.read(fileOf(kind)), key)
	local found: { Json } = {}
	for _, one in list do
		if id ~= nil and one[idField] == id then
			return one
		elseif one.name == name then
			table.insert(found, one)
		end
	end
	if own then
		error(
			`{name} was created with the id {own} and Roblox does not list it: wait and run it again`,
			0
		)
	elseif #found > 1 then
		error(`Roblox has two called {name}: rename the one that is not used`, 0)
	end
	if #found == 0 and kept == PENDING and not world.mayRetry then
		error(
			`the creation of {name} was cut and Roblox does not list it. Look at it in the dashboard in some minutes: if it is not there, run it again with --retry`,
			0
		)
	end
	return found[1]
end

-- Creates one, writing down first that it is being created. Only an answer that says no clears that: after
-- any other, it may be there although nobody has seen it.
local function create(
	world: World,
	kind: Kind,
	key: string,
	call: LaunchHttp.Request
): (Json?, string?, LaunchHttp.Response?)
	local record, slot = LaunchRecord.read(world), recordKey(world, kind, key)
	record.goods[slot] = PENDING
	LaunchRecord.save(world, record)
	local answer, problem, refusal = LaunchIo.try(world, call)
	local code = if refusal then refusal.statusCode else 0
	-- 408 is a wait that ran out, not a no.
	if code >= 400 and code < 500 and code ~= 408 then
		record.goods[slot] = nil
		LaunchRecord.save(world, record)
	end
	return answer, problem, refusal
end

local function goodsIn(world: World, kind: "pass" | "product"): { Json }
	local all: { Json } = {}
	local token: string? = nil
	repeat
		local answer = LaunchIo.call(world, LaunchCalls.goods(kind, world.target, token))
		local page = LaunchIo.need(answer, FIELDS[kind].list)
		table.move(page, 1, #page, #all + 1, all)
		token = answer.nextPageToken
	until token == nil or token == ""
	return all
end

local function isUpToDate(good: LaunchPlan.Good, one: Json): boolean
	local price = LaunchIo.object(one, "priceInformation").defaultPriceInRobux
	return LaunchIo.isSame(one.name, good.name)
		and LaunchIo.isSame(one.description, good.text)
		and price == good.robux
		and one.isForSale == true
		and one.isManagedPricingEnabled ~= true
end

local function createGood(world: World, good: LaunchPlan.Good)
	local fields = FIELDS[good.kind]
	-- Looked for once more: another run may have created it since this one began.
	local list = goodsIn(world, good.kind)
	if find(world, good.kind, good.key, good.name, list, fields.id) then
		error(`somebody has just created {good.name}: run it again`, 0)
	end
	local call = LaunchCalls.createGood(good, world.target, world.read(good.icon))
	local answer, problem = create(world, good.kind, good.key, call)
	if answer == nil then
		error(problem, 0)
	end
	keepId(world, good.kind, good.key, good.name, answer[fields.id])
end

local function putGoods(world: World, kind: "pass" | "product", goods: { LaunchPlan.Good })
	local fields = FIELDS[kind]
	local list = goodsIn(world, kind)
	-- All of them are looked for before the first one is created: a doubt leaves nothing half done.
	local existing: { [string]: Json? } = {}
	for _, good in goods do
		existing[good.key] = find(world, kind, good.key, good.name, list, fields.id)
	end
	for _, good in goods do
		local label = `the {kind} {good.name} ({good.robux} Robux)`
		local one = existing[good.key]
		if one == nil then
			LaunchIo.act(world, `create {label}`, function()
				createGood(world, good)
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
		local page = LaunchIo.need(answer, "data")
		table.move(page, 1, #page, #all + 1, all)
		cursor = answer.nextPageCursor
	until cursor == nil or cursor == ""
	return all
end

local function createBadge(world: World, badge: LaunchPlan.Badge)
	local picture = world.read(badge.icon)
	local call = LaunchCalls.createBadge(badge, world.target, picture, world.today())
	local answer, problem, refusal = create(world, "badge", badge.key, call)
	if answer then
		keepId(world, "badge", badge.key, badge.name, answer.id)
		return
	end
	local details = if refusal then LaunchIo.decode(refusal.body) else nil
	local first = if details then LaunchIo.list(details, "errors")[1] else nil
	if first and first.code == COSTS_MORE then
		error(`Roblox asks Robux for {badge.name} today, so nothing was spent; run it tomorrow`, 0)
	end
	error(problem, 0)
end

local function freeToday(world: World, list: { Json }): number
	local free, today = LaunchPlan.FREE_BADGES, world.today()
	for _, one in list do
		if string.sub(tostring(one.created), 1, 10) == today then
			free -= 1
		end
	end
	return free
end

-- Creates the badges that still fit in the free ones of today. A badge is only good in the game it was
-- made for, so the test game has none.
function LaunchStore.badges(world: World)
	if world.target.environment == "staging" then
		world.say("  the badges are created only in the real game")
		return
	end
	local list = badgesIn(world)
	local free = freeToday(world, list)
	local existing: { [string]: Json? } = {}
	for _, badge in world.plan.badges do
		existing[badge.key] = find(world, "badge", badge.key, badge.name, list, "id")
	end
	for _, badge in world.plan.badges do
		local one = existing[badge.key]
		if one then
			local isSame = LaunchIo.isSame(one.name, badge.name)
				and LaunchIo.isSame(one.description, badge.text)
				and one.enabled == true
			local note = if isSame then "" else ", with another text or off: look at it"
			world.say(`  the badge {badge.name} is there{note}`)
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
