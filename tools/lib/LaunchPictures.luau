--!strict
-- The icon and the thumbnails of tools/launch. A picture is uploaded once, whatever happens half way: the
-- record keeps its upload before waiting for it. What a person put on the page is not replaced.
local LaunchHttp = require("./LaunchHttp")
local LaunchIo = require("./LaunchIo")
local LaunchPageCalls = require("./LaunchPageCalls")
local LaunchRecord = require("./LaunchRecord")

type World = LaunchIo.World
type Json = LaunchIo.Json
type Record = LaunchRecord.Record

local LaunchPictures = {}

-- Asks how an operation goes; the second value says that Roblox no longer knows it.
local function ask(world: World, request: LaunchHttp.Request): (Json?, boolean)
	local answer, problem, refusal = LaunchIo.try(world, request)
	local isLost = refusal ~= nil and refusal.statusCode == 404
	if answer == nil and not isLost then
		error(problem, 0)
	end
	return answer, isLost
end

-- Waits for an operation of the assets and returns what it gives, or nothing and why it went wrong.
local function finish(world: World, operation: string, what: string): (Json?, string?)
	local done = LaunchIo.poll(world, what, function(): Json?
		local answer, isLost = ask(world, LaunchPageCalls.operation(operation))
		if isLost then
			local lost: Json = { error = { message = "Roblox forgot it; run it again" } }
			return lost
		end
		return if answer and answer.done == true then answer else nil
	end)
	if done.error ~= nil then
		return nil, `{what} failed: {LaunchIo.object(done, "error").message}`
	end
	return LaunchIo.object(done, "response"), nil
end

local function operationOf(answer: Json, what: string): string
	local operation = answer.path
	if type(operation) ~= "string" or not string.match(operation, "^operations/[%w%-_]+$") then
		error(`Roblox took {what} and named no operation`, 0)
	end
	return operation
end

-- Uploads a picture, or goes on waiting for the upload of an earlier run, and remembers its asset.
local function uploadImage(world: World, record: Record, path: string, picture: string)
	local mark, what = LaunchRecord.mark(picture), `the upload of {path}`
	if record.uploads[mark] == nil then
		local call = LaunchPageCalls.uploadImage(world.target, path, picture)
		record.uploads[mark] = operationOf(LaunchIo.call(world, call), what)
		LaunchRecord.save(world, record)
	end
	local result, problem = finish(world, record.uploads[mark], what)
	local asset = if result then result.assetId else nil
	-- It ended, well or badly: a bad one is uploaded again the next time.
	record.uploads[mark] = nil
	record.images[mark] = if asset then tostring(asset) else nil
	LaunchRecord.save(world, record)
	if asset == nil then
		error(problem or `{what} gave no picture`, 0)
	end
end

-- Returns the asset of a picture, uploading it if it has none; nil when only looking.
local function assetOf(world: World, record: Record, path: string): string?
	local picture = world.read(path)
	local mark = LaunchRecord.mark(picture)
	if record.images[mark] == nil then
		LaunchIo.act(world, `upload {path}`, function()
			uploadImage(world, record, path, picture)
		end)
	end
	return record.images[mark]
end

local function ourAssets(record: Record): { [string]: boolean }
	local isOurs: { [string]: boolean } = {}
	for _, asset in record.images do
		isOurs[`assets/{asset}`] = true
	end
	return isOurs
end

-- Returns the icon and the thumbnails of the page. It stops when one of them is ours and the record does
-- not know it, or when the icon is of a person.
local function artNow(world: World, record: Record): Json
	local current = LaunchIo.call(world, LaunchPageCalls.placeArt(world.target))
	if tostring(current.assetId) ~= world.target.placeId then
		error("Roblox answered without the page; nothing was changed, run it again later", 0)
	end
	local isOurs = ourAssets(record)
	for _, one in LaunchIo.list(current, "previews") do
		for _, picture in world.plan.thumbnails do
			if one.altText == picture.alt and not isOurs[one.asset] then
				error(
					`the page already has {picture.path} and {LaunchRecord.PATH} does not know it: bring the record that put it`,
					0
				)
			end
		end
	end
	local icon = current.icon
	if icon ~= nil and icon ~= "" and not isOurs[icon] and not world.mayReplace then
		error("the page has an icon that this tool did not put: say --replace to change it", 0)
	end
	return current
end

-- The list of thumbnails the page should have: what somebody else put there, such as a video, first
-- and as it was, and then ours.
local function previewsWith(record: Record, current: { Json }, ours: { Json }): { Json }
	local isOurs = ourAssets(record)
	local all: { Json } = {}
	for _, one in current do
		if not isOurs[one.asset] then
			local kept: Json = { asset = one.asset, altText = one.altText }
			table.insert(all, kept)
		end
	end
	return table.move(ours, 1, #ours, #all + 1, all)
end

local function isSameList(a: { Json }, b: { Json }): boolean
	if #a ~= #b then
		return false
	end
	for index, one in a do
		if one.asset ~= b[index].asset or not LaunchIo.isSame(one.altText, b[index].altText) then
			return false
		end
	end
	return true
end

function LaunchPictures.images(world: World)
	local record = LaunchRecord.read(world)
	-- Before uploading anything: a doubt about the page leaves nothing behind.
	local current = artNow(world, record)
	local icon = assetOf(world, record, world.plan.icon)
	local ours: { Json } = {}
	for _, picture in world.plan.thumbnails do
		local asset = assetOf(world, record, picture.path)
		if asset then
			local one: Json = { asset = `assets/{asset}`, altText = picture.alt }
			table.insert(ours, one)
		end
	end
	if icon == nil or #ours < #world.plan.thumbnails then
		world.say(`  would put the icon and {#world.plan.thumbnails} thumbnails on the page`)
		return
	end
	local changes: Json = {}
	if current.icon ~= `assets/{icon}` then
		changes.icon = `assets/{icon}`
	end
	local before = LaunchIo.list(current, "previews")
	local previews = previewsWith(record, before, ours)
	if not isSameList(before, previews) then
		changes.previews = previews
	end
	if next(changes) == nil then
		world.say("  the icon and the thumbnails are right")
		return
	end
	LaunchIo.act(world, `put the icon and {#previews} thumbnails on the page`, function()
		local answer = LaunchIo.call(world, LaunchPageCalls.setPlaceArt(world.target, changes))
		local _, problem = finish(world, operationOf(answer, "the page"), "the change of the page")
		if problem then
			error(problem, 0)
		end
	end)
end

-- The home page keeps its own copies of the pictures, one per game.
local function homeMark(world: World, picture: string): string
	return `{world.target.universeId}:{LaunchRecord.mark(picture)}`
end

local function uploadHome(world: World, record: Record, path: string, picture: string)
	local mark, file = homeMark(world, picture), string.match(path, "[^/]+$") or path
	if record.homeUploads[mark] == nil then
		local call = LaunchPageCalls.uploadHome(world.target, path, picture)
		local sent = LaunchIo.object(LaunchIo.call(world, call), "fileToOperationIdDict")
		if type(sent[file]) ~= "string" then
			error(`Roblox took {path} for the home page and named no operation`, 0)
		end
		record.homeUploads[mark] = sent[file]
		LaunchRecord.save(world, record)
	end
	local operation = record.homeUploads[mark]
	local id = LaunchIo.poll(world, `the upload of {path}`, function(): string?
		local answer, isLost = ask(world, LaunchPageCalls.homeUpload(world.target, operation))
		if isLost or answer == nil then
			return ""
		end
		local results = LaunchIo.object(answer, "uploadThumbnailStatusDict")
		return LaunchIo.object(results, operation).homepageThumbnailId
	end)
	record.homeUploads[mark] = nil
	record.home[mark] = if id ~= "" then id else nil
	LaunchRecord.save(world, record)
	if id == "" then
		error(`the upload of {path} failed: Roblox forgot it; run it again`, 0)
	end
end

-- What the home page shows, in one text whatever its order.
local function setOf(ids: { string }): string
	local sorted = table.clone(ids)
	table.sort(sorted)
	return table.concat(sorted, " ")
end

-- Returns the thumbnails the home page shows now and whether this tool chose them. It stops when a person
-- did, unless it may replace them.
local function homeNow(world: World, record: Record): (string, boolean)
	local ids: { string } = {}
	local answer = LaunchIo.call(world, LaunchPageCalls.activeHome(world.target))
	for _, config in LaunchIo.need(answer, "personalizedConfigs") do
		for _, one in LaunchIo.need(config, "thumbnails") do
			table.insert(ids, tostring(one.homepageThumbnailId))
		end
	end
	local now = setOf(ids)
	local game = world.target.universeId
	local isOurs = now == "" or now == record.chosen[game] or now == record.choosing[game]
	if not isOurs and not world.mayReplace then
		error("the home page shows thumbnails that a person chose: say --replace to change them", 0)
	end
	return now, isOurs
end

-- Choosing the thumbnails of the home page starts its numbers from zero: it is only done when the ones
-- it shows are not exactly these.
function LaunchPictures.home(world: World)
	local record = LaunchRecord.read(world)
	local now, isOurs = homeNow(world, record)
	local ids: { string } = {}
	local count = 0
	for _, picture in world.plan.thumbnails do
		if not picture.onHome then
			continue
		end
		count += 1
		local bytes = world.read(picture.path)
		local mark = homeMark(world, bytes)
		if record.home[mark] == nil then
			LaunchIo.act(world, `upload {picture.path} for the home page`, function()
				uploadHome(world, record, picture.path, bytes)
			end)
		end
		table.insert(ids, record.home[mark])
	end
	local wanted = setOf(ids)
	if #ids == count and now == wanted then
		world.say("  the home page is right")
		return
	end
	LaunchIo.act(world, `choose the {count} thumbnails of the home page`, function()
		local game = world.target.universeId
		-- If this never arrives, what it shows now is still ours, or still of a person.
		if isOurs then
			record.chosen[game] = now
		end
		record.choosing[game] = wanted
		LaunchRecord.save(world, record)
		LaunchIo.call(world, LaunchPageCalls.setHome(world.target, ids))
		record.chosen[game], record.choosing[game] = wanted, nil
		LaunchRecord.save(world, record)
	end)
end

return LaunchPictures
