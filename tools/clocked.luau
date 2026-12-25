--!strict
-- clocked: builds a copy of the place that times every label of ours in every frame, to measure it in
-- Studio (docs/rendimiento.md). `lune run tools/clocked` writes build/clocked.rbxl; the repository is not
-- touched. How to read the times is in tests/perf/Clock.luau.
local fs = require("@lune/fs")
local process = require("@lune/process")

local ClockSites = require("./lib/ClockSites")

local COPY = "build/clocked"
local OUTPUT = "build/clocked.rbxl"
local PROJECT = "default.project.json"
local CLOCK = "tests/perf/Clock.luau"

-- Puts the clock where the labels are in every file of the copy under `folder`, from the root, and returns how many labels.
local function clock(folder: string): number
	local count = 0
	for _, name in fs.readDir(`{COPY}/{folder}`) do
		local path = `{folder}/{name}`
		local copied = `{COPY}/{path}`
		if fs.isDir(copied) then
			count += clock(path)
		elseif string.match(name, "%.luau$") then
			local source, found = ClockSites.stamp(fs.readFile(copied), path)
			if found > 0 then
				fs.writeFile(copied, source)
				count += found
			end
		end
	end
	return count
end

if fs.isDir(COPY) then
	fs.removeDir(COPY)
end
fs.writeDir(COPY)
for _, folder in { "src", "Packages", "vendor" } do
	fs.copy(folder, `{COPY}/{folder}`)
end
fs.copy(PROJECT, `{COPY}/{PROJECT}`)
local count = clock("src")
fs.copy(CLOCK, `{COPY}/src/shared/Clock.luau`)
local result = process.exec(
	"rojo",
	{ "build", `{COPY}/{PROJECT}`, "-o", OUTPUT },
	{ stdio = "inherit" }
)
print(`{count} labels with a clock in {OUTPUT}`)
process.exit(result.code)
