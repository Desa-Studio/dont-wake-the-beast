--!strict
-- Quality gate: the one command that decides whether a task is done.
-- `lune run tools/check` runs format, lint, types, architecture, tests and the place build, in
-- that order, and stops at the first step that fails with that step's exit code.
-- `lune run tools/check -- --fast` runs format and lint only.
-- `lune run tools/check -- --backend open-cloud` picks the test backend (default: studio-cli).
local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")

local Publish = require("./lib/Publish")

type Step = { name: string, fast: boolean, run: () -> number }

local SOURCES = { "src", "tests", "tools" }
local CACHE_DIR = ".cache"
local ENVIRONMENT_DOC = "docs/entorno.md"
local TYPES_URL =
	"https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/%s/scripts/globalTypes.d.luau"
-- A cold Studio start can take longer than the runner's default window of 45 s.
local STUDIO_BOOT_TIMEOUT_MS = "150000"

local function hasFlag(flag: string): boolean
	return table.find(process.args, flag) ~= nil
end

local function valueOf(flag: string, default: string): string
	local index = table.find(process.args, flag)
	return if index then process.args[index + 1] or default else default
end

-- Runs a program with its output on the terminal and returns its exit code.
local function run(program: string, arguments: { string }, env: { [string]: string }?): number
	print(`$ {program} {table.concat(arguments, " ")}`)
	local result = process.exec(program, arguments, { stdio = "inherit", env = env })
	return result.code
end

local function withSources(arguments: { string }): { string }
	local all = table.clone(arguments)
	return table.move(SOURCES, 1, #SOURCES, #all + 1, all)
end

-- The luau-lsp version of rokit.toml, so the Roblox type definitions match the analyzer.
local function analyzerVersion(): string
	local version = string.match(fs.readFile("rokit.toml"), "luau%-lsp@([%w%.%-]+)")
	assert(version, "rokit.toml does not pin luau-lsp")
	return version
end

-- Returns the path of the Roblox type definitions, downloading them once per analyzer version.
local function robloxTypes(): string?
	local version = analyzerVersion()
	local path = `{CACHE_DIR}/globalTypes-{version}.d.luau`
	if fs.isFile(path) then
		return path
	end
	local url = string.format(TYPES_URL, version)
	print(`downloading {url}`)
	local response = net.request({ url = url, method = "GET" })
	if not response.ok then
		print(`could not download the Roblox type definitions: HTTP {response.statusCode}`)
		return nil
	end
	if not fs.isDir(CACHE_DIR) then
		fs.writeDir(CACHE_DIR)
	end
	fs.writeFile(path, response.body)
	return path
end

local function checkTypes(): number
	local definitions = robloxTypes()
	if not definitions then
		return 1
	end
	-- The test project is a superset of the game: its sourcemap also resolves tests/.
	local code = run("rojo", { "sourcemap", "test.project.json", "-o", "sourcemap.json" })
	if code ~= 0 then
		return code
	end
	return run(
		"luau-lsp",
		withSources({
			"analyze",
			`--definitions=@roblox={definitions}`,
			"--sourcemap=sourcemap.json",
			"--settings=.luau-analyze.json",
		})
	)
end

-- Arguments and environment of the test runner for `backend`. Open Cloud runs upload the test
-- build to the CI place of docs/entorno.md and need a formatter that does not stream, so the key
-- only needs to save places and run Luau sessions.
local function runnerFor(backend: string): ({ string }?, { [string]: string })
	local env = { JEST_ROBLOX_STUDIO_BOOT_TIMEOUT = STUDIO_BOOT_TIMEOUT_MS }
	if backend ~= "open-cloud" then
		return { "--backend", backend }, env
	end
	local target, problem = Publish.targetOf(fs.readFile(ENVIRONMENT_DOC), "ci")
	if target == nil then
		print(`check: {problem}`)
		return nil, env
	end
	env.JEST_ROBLOX_UNIVERSE_ID = target.universeId
	env.JEST_ROBLOX_PLACE_ID = target.placeId
	return { "--backend", backend, "--formatters", "agent" }, env
end

local function runTests(): number
	local code = run("lune", { "run", "tools/tests/arch.test" })
	if code ~= 0 then
		return code
	end
	local arguments, env = runnerFor(valueOf("--backend", "studio-cli"))
	if arguments == nil then
		return 1
	end
	return run("jest-roblox", arguments, env)
end

local STEPS: { Step } = {
	{
		name = "format",
		fast = true,
		run = function()
			return run("stylua", withSources({ "--check" }))
		end,
	},
	{
		name = "lint",
		fast = true,
		run = function()
			return run("selene", SOURCES)
		end,
	},
	{ name = "types", fast = false, run = checkTypes },
	{
		name = "architecture",
		fast = false,
		run = function()
			return run("lune", { "run", "tools/arch" })
		end,
	},
	{ name = "tests", fast = false, run = runTests },
	{
		name = "build",
		fast = false,
		run = function()
			if not fs.isDir("build") then
				fs.writeDir("build")
			end
			return run("rojo", { "build", "default.project.json", "-o", "build/game.rbxl" })
		end,
	},
}

local fastOnly = hasFlag("--fast")
local started = os.time()
local ran = 0

for _, step in STEPS do
	if fastOnly and not step.fast then
		continue
	end
	ran += 1
	print(`\n== {ran}. {step.name} ==`)
	local code = step.run()
	if code ~= 0 then
		print(`\ncheck: FAILED at {step.name} (exit {code})`)
		process.exit(code)
	end
end

print(`\ncheck: {ran} steps passed in {os.time() - started} s`)
