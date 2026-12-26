--!strict
-- Quality gate: the one command that decides whether a task is done.
-- `lune run tools/check` runs format, lint, types, architecture, tests and the place build, in
-- that order, and stops at the first step that fails with that step's exit code.
-- `lune run tools/check -- --fast` runs format and lint only.
-- `lune run tools/check -- --backend open-cloud` picks the test backend (default: studio-cli).
local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")
local task = require("@lune/task")

local CloudSuite = require("./lib/CloudSuite")
local Download = require("./lib/Download")
local Files = require("./lib/Files")
local GateSources = require("./lib/GateSources")
local TestRunner = require("./lib/TestRunner")

type Step = { name: string, fast: boolean, run: () -> number }

local CACHE_DIR = ".cache"
local ENVIRONMENT_DOC = "docs/entorno.md"
-- What the test runner writes for a group of the suite, inside its own scratch folder.
local GROUP_REPORT = ".jest-roblox/group-report.json"
local TYPES_URL =
	"https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/%s/scripts/globalTypes.d.luau"

local function hasFlag(flag: string): boolean
	return table.find(process.args, flag) ~= nil
end

local function valueOf(flag: string, default: string): string
	local index = table.find(process.args, flag)
	return if index then process.args[index + 1] or default else default
end

-- Runs a program with its output on the terminal and returns its exit code and what it printed, the errors last:
-- CloudSuite reads there why a group died. Of the ways of Lune only `inherit` does both.
local function hear(
	program: string,
	arguments: { string },
	env: { [string]: string }?
): (number, string)
	print(`$ {program} {table.concat(arguments, " ")}`)
	local result = process.exec(program, arguments, { stdio = "inherit", env = env })
	return result.code, `{result.stdout}\n{result.stderr}`
end

-- The same for a program whose exit code says it all.
local function run(program: string, arguments: { string }): number
	local code = hear(program, arguments)
	return code
end

local function withSources(arguments: { string }, sources: { string }): { string }
	local all = table.clone(arguments)
	return table.move(sources, 1, #sources, #all + 1, all)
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
	local body = Download.text(url, {
		get = function(from: string): Download.Response
			local response = net.request({ url = from, method = "GET" })
			return { ok = response.ok, statusCode = response.statusCode, body = response.body }
		end,
		wait = function(seconds: number)
			task.wait(seconds)
		end,
		say = print,
	})
	if body == nil then
		return nil
	end
	if not fs.isDir(CACHE_DIR) then
		fs.writeDir(CACHE_DIR)
	end
	fs.writeFile(path, body)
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
		}, GateSources.analyzed)
	)
end

-- Runs the suite in groups of spec files, one Open Cloud task or one Studio after another.
local function runGroups(plan: TestRunner.Plan): number
	local arguments = table.clone(plan.arguments)
	table.insert(arguments, "--outputFile")
	table.insert(arguments, GROUP_REPORT)
	return CloudSuite.run(CloudSuite.specsOf(Files.collect(".", { "tests" })), arguments, {
		run = function(groupArguments: { string }): (number, string?, string?)
			-- The report of an earlier group must not pass for the one of this group.
			if fs.isFile(GROUP_REPORT) then
				fs.removeFile(GROUP_REPORT)
			end
			local code, output = hear("jest-roblox", groupArguments, plan.env)
			return code, if fs.isFile(GROUP_REPORT) then fs.readFile(GROUP_REPORT) else nil, output
		end,
		clock = os.clock,
		wait = function(seconds: number)
			task.wait(seconds)
		end,
		say = print,
	})
end

local function runTests(): number
	local code = run("lune", { "run", "tools/tests/arch.test" })
	if code ~= 0 then
		return code
	end
	local plan, problem = TestRunner.planFor(valueOf("--backend", "studio-cli"), function(): string
		return fs.readFile(ENVIRONMENT_DOC)
	end)
	if plan == nil then
		print(`check: {problem}`)
		return 1
	end
	return runGroups(plan)
end

local STEPS: { Step } = {
	{
		name = "format",
		fast = true,
		run = function()
			return run("stylua", withSources({ "--check" }, GateSources.linted))
		end,
	},
	{
		name = "lint",
		fast = true,
		run = function()
			return run("selene", GateSources.linted)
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
