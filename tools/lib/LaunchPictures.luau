--!strict
-- The icon and the thumbnails of tools/launch. A picture is uploaded once: assets/page/uploads.json
-- remembers it by its content.
local LaunchIo = require("./LaunchIo")
local LaunchPageCalls = require("./LaunchPageCalls")

type World = LaunchIo.World
type Json = LaunchIo.Json

local LaunchPictures = {}

local function uploadImage(world: World, path: string, picture: string): string
	local sent = LaunchIo.call(world, LaunchPageCalls.uploadImage(world.target, path, picture))
	local operation = sent.path
	if type(operation) ~= "string" or not string.match(operation, "^operations/[%w%-_]+$") then
		error(`Roblox took {path} and named no operation`, 0)
	end
	local done = LaunchIo.poll(world, `the upload of {path}`, function(): Json?
		local answer = LaunchIo.call(world, LaunchPageCalls.operation(operation))
		return if answer.done == true then answer else nil
	end)
	local asset = LaunchIo.object(done, "response").assetId
	if asset == nil then
		local reason = LaunchIo.object(done, "error").message
		error(`Roblox did not keep {path}: {reason}`, 0)
	end
	return tostring(asset)
end

-- Returns the asset of a picture, uploading it if no game of the group has it; nil when only looking.
local function assetOf(world: World, record: LaunchIo.Record, path: string): string?
	local picture = world.read(path)
	local mark = LaunchIo.mark(picture)
	if record.images[mark] == nil then
		LaunchIo.act(world, `upload {path}`, function()
			record.images[mark] = uploadImage(world, path, picture)
			LaunchIo.saveRecord(world, record)
		end)
	end
	return record.images[mark]
end

-- The list of thumbnails the page should have: what somebody else put there, such as a video, first
-- and as it was, and then ours.
local function previewsWith(record: LaunchIo.Record, current: { Json }, ours: { Json }): { Json }
	local isOurs: { [string]: boolean } = {}
	for _, asset in record.images do
		isOurs[`assets/{asset}`] = true
	end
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
		if one.asset ~= b[index].asset or one.altText ~= b[index].altText then
			return false
		end
	end
	return true
end

function LaunchPictures.images(world: World)
	local record = LaunchIo.record(world)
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
	local current = LaunchIo.call(world, LaunchPageCalls.placeArt(world.target))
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
		LaunchIo.call(world, LaunchPageCalls.setPlaceArt(world.target, changes))
	end)
end

local function uploadHome(world: World, path: string, picture: string): string
	local file = string.match(path, "[^/]+$") or path
	local sent = LaunchIo.call(world, LaunchPageCalls.uploadHome(world.target, path, picture))
	local operation = LaunchIo.object(sent, "fileToOperationIdDict")[file]
	if type(operation) ~= "string" then
		error(`Roblox took {path} for the home page and named no operation`, 0)
	end
	return LaunchIo.poll(world, `the upload of {path}`, function(): string?
		local answer = LaunchIo.call(world, LaunchPageCalls.homeUpload(world.target, operation))
		local results = LaunchIo.object(answer, "uploadThumbnailStatusDict")
		return LaunchIo.object(results, operation).homepageThumbnailId
	end)
end

-- Returns the thumbnails the home page shows now, or stops when somebody chose one of them by hand.
local function homeNow(world: World, record: LaunchIo.Record): { [string]: boolean }
	local isOurs: { [string]: boolean } = {}
	for mark, id in record.home do
		if string.sub(mark, 1, #world.target.universeId + 1) == `{world.target.universeId}:` then
			isOurs[id] = true
		end
	end
	local active: { [string]: boolean } = {}
	local answer = LaunchIo.call(world, LaunchPageCalls.activeHome(world.target))
	for _, config in LaunchIo.list(answer, "personalizedConfigs") do
		for _, one in LaunchIo.list(config, "thumbnails") do
			if not isOurs[one.homepageThumbnailId] then
				error("the home page shows thumbnails somebody chose by hand: change them there", 0)
			end
			active[one.homepageThumbnailId] = true
		end
	end
	return active
end

-- The home page keeps its own copies, and choosing them again starts its numbers from zero: it is
-- only done when the ones it shows are not these.
function LaunchPictures.home(world: World)
	local record = LaunchIo.record(world)
	local active = homeNow(world, record)
	local ids, isSame = {}, true
	for _, picture in world.plan.thumbnails do
		if not picture.onHome then
			continue
		end
		local bytes = world.read(picture.path)
		local mark = `{world.target.universeId}:{LaunchIo.mark(bytes)}`
		if record.home[mark] == nil then
			LaunchIo.act(world, `upload {picture.path} for the home page`, function()
				record.home[mark] = uploadHome(world, picture.path, bytes)
				LaunchIo.saveRecord(world, record)
			end)
		end
		local id = record.home[mark]
		isSame = isSame and id ~= nil and active[id] == true
		table.insert(ids, id)
	end
	if isSame then
		world.say("  the home page is right")
		return
	end
	LaunchIo.act(world, "choose the five thumbnails of the home page", function()
		LaunchIo.call(world, LaunchPageCalls.setHome(world.target, ids))
	end)
end

return LaunchPictures
