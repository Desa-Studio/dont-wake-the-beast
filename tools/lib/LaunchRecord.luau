--!strict
-- What tools/launch remembers between runs, in tools/launch-record.json: what it has created and what it
-- was waiting for. Commit it: without it a run cannot tell its pictures from those of a person.
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local LaunchIo = require("./LaunchIo")

-- What it needs of a disk.
export type Disk = {
	read: (path: string) -> string,
	exists: (path: string) -> boolean,
	write: (path: string, text: string) -> (),
}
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
	-- The ones it was choosing, written before asking: the answer may be lost once Roblox did it.
	choosing: Map,
	-- The id of each pass, product and badge, by game, kind and key; `pending` while it is being created.
	goods: Map,
	-- The table of texts of each game.
	tables: Map,
	-- How far the trial of the saved profiles is, by game (lib/RehearsalGuard).
	rehearsals: Map,
}

local LaunchRecord = {}

-- The disk of this computer.
LaunchRecord.DISK = {
	read = fs.readFile,
	exists = fs.isFile,
	write = function(path: string, text: string)
		fs.writeFile(path, text)
	end,
} :: Disk

LaunchRecord.PATH = "tools/launch-record.json"

-- Returns the record, empty the first time. One that cannot be read stops the step.
function LaunchRecord.read(disk: Disk): Record
	local saved: LaunchIo.Json = {}
	if disk.exists(LaunchRecord.PATH) then
		local decoded = LaunchIo.decode(disk.read(LaunchRecord.PATH))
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
		choosing = LaunchIo.object(saved, "choosing"),
		goods = LaunchIo.object(saved, "goods"),
		tables = LaunchIo.object(saved, "tables"),
		rehearsals = LaunchIo.object(saved, "rehearsals"),
	}
end

-- Keeps the record. It is written after each creation, so a run cut half way loses nothing.
function LaunchRecord.save(disk: Disk, record: Record)
	disk.write(LaunchRecord.PATH, serde.encode("json", record, true) .. "\n")
end

-- What tells a picture from another, whatever its name.
function LaunchRecord.mark(picture: string): string
	return serde.hash("sha256", picture)
end

return LaunchRecord
