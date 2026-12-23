--!strict
-- clocked: builds a copy of the place that times every label of ours in every frame, to measure it in
-- Studio (docs/rendimiento.md). `lune run tools/clocked` writes build/clocked.rbxl; the repository is not
-- touched. How to read the times is in tests/perf/Clock.luau.
local fs = require("@lune/fs")
local process = require("@lune/process")

local COPY = "build/clocked"
local OUTPUT = "build/clocked.rbxl"
local PROJECT = "default.project.json"
local CLOCK = "tests/perf/Clock.luau"
-- What the game calls for a label, and what the copy does instead.
local REQUIRED = 'require(game:GetService("ReplicatedStorage").Shared.Clock)'

-- Puts the clock where the labels are in every file under `folder`, and returns how many labels.
local function clock(folder: string): number
	local count = 0
	for _, name in fs.readDir(folder) do
		local path = `{folder}/{name}`
		if fs.isDir(path) then
			count += clock(path)
		elseif string.match(name, "%.luau$") then
			local source, found =
				string.gsub(fs.readFile(path), "debug%.profilebegin%(", `{REQUIRED}.enter(`)
			if found > 0 then
				source = string.gsub(source, "debug%.profileend%(%)", `{REQUIRED}.leave()`)
				fs.writeFile(path, source)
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
local count = clock(`{COPY}/src`)
fs.copy(CLOCK, `{COPY}/src/shared/Clock.luau`)
local result = process.exec(
	"rojo",
	{ "build", `{COPY}/{PROJECT}`, "-o", OUTPUT },
	{ stdio = "inherit" }
)
print(`{count} labels with a clock in {OUTPUT}`)
process.exit(result.code)
