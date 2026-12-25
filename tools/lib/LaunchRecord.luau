--!strict
-- What tools/launch remembers between runs, in tools/launch-record.json: what it has created and what it
-- was waiting for. Commit it: without it a run cannot tell its pictures from those of a person.
local serde = require("@lune/serde")

local LaunchIo = require("./LaunchIo")

type World = LaunchIo.World
type Map = { [string]: string }

export type Record = {
	-- The asset of each picture, by its content, and the upload that is not over yet.
	images: Map,
	uploads: Map,
	-- The same for the home page, by game and content.
	home: Map,
	homeUploads: Map,
	-- The thumbnails this tool chose last for the home page of each game.
	chosen: Map,
	-- The id of each pass, product and badge, by game, kind and key; `pending` while it is being created.
	goods: Map,
	-- The table of texts of each game.
	tables: Map,
}

local LaunchRecord = {}

LaunchRecord.PATH = "tools/launch-record.json"

-- Returns the record, empty the first time. One that cannot be read stops the step.
function LaunchRecord.read(world: World): Record
	local saved: LaunchIo.Json = {}
	if world.exists(LaunchRecord.PATH) then
		local decoded = LaunchIo.decode(world.read(LaunchRecord.PATH))
		if decoded == nil then
			error(`{LaunchRecord.PATH} is not a JSON object: bring it back from git`, 0)
		end
		saved = decoded
	end
	return {
		images = LaunchIo.object(saved, "images"),
		uploads = LaunchIo.object(saved, "uploads"),
		home = LaunchIo.object(saved, "home"),
		homeUploads = LaunchIo.object(saved, "homeUploads"),
		chosen = LaunchIo.object(saved, "chosen"),
		goods = LaunchIo.object(saved, "goods"),
		tables = LaunchIo.object(saved, "tables"),
	}
end

-- Keeps the record. It is written after each creation, so a run cut half way loses nothing.
function LaunchRecord.save(world: World, record: Record)
	world.write(LaunchRecord.PATH, serde.encode("json", record, true) .. "\n")
end

-- What tells a picture from another, whatever its name.
function LaunchRecord.mark(picture: string): string
	return serde.hash("sha256", picture)
end

return LaunchRecord
