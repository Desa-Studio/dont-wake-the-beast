--!strict
-- Puts in Roblox what the launch needs: settings, data to forget, passes, products, badges, languages,
-- texts, icon and thumbnails. Without --apply it changes nothing. Run it again as often as needed: it does the rest.
-- `lune run tools/launch -- production` shows the whole plan, without a key and without network.
-- `lune run tools/launch -- production --look` reads Roblox and says what is missing.
-- `lune run tools/launch -- production --apply passes,products` does those steps; `all`, every one.
-- `--replace`, with --apply, also changes the icon and the home page that a person chose.
-- `--retry`, with --apply, creates again what was cut half way, once a person has seen it is not there.
-- `lune run tools/launch -- staging production --key` gives the address to create the key.
-- The key comes from the environment variable ROBLOX_LAUNCH_API_KEY and is never printed.
local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")
local task = require("@lune/task")

local Badges = require("../src/shared/Config/Badges")
local Game = require("../src/shared/Config/Game")
local LaunchCalls = require("./lib/LaunchCalls")
local LaunchHttp = require("./lib/LaunchHttp")
local LaunchPlan = require("./lib/LaunchPlan")
local LaunchRun = require("./lib/LaunchRun")
local Shop = require("../src/shared/Config/Shop")

local ENVIRONMENT_DOC = "docs/entorno.md"
local USAGE =
	"use: lune run tools/launch -- <staging|production> [--look | --apply <steps|all> [--replace] [--retry] | --key]"

local function fail(message: string): never
	print(`launch: {message}`)
	return process.exit(1)
end

local function hasFlag(flag: string): boolean
	return table.find(process.args, flag) ~= nil
end

local function environments(): { string }
	local found = {}
	for _, argument in process.args do
		if argument == "staging" or argument == "production" then
			table.insert(found, argument)
		end
	end
	return if #found > 0 then found else fail(USAGE)
end

-- The steps after --apply; every one for `all` and for --look.
local function stepsAsked(): { string }
	local index = table.find(process.args, "--apply")
	local asked = if index then process.args[index + 1] else "all"
	if asked == nil or string.sub(asked, 1, 2) == "--" then
		return fail(
			`say what to do after --apply: all, or some of {table.concat(LaunchRun.STEPS, ",")}`
		)
	end
	return if asked == "all" then table.clone(LaunchRun.STEPS) else string.split(asked, ",")
end

local function targetOf(environment: string): LaunchCalls.Target
	local target, problem = LaunchCalls.targetOf(fs.readFile(ENVIRONMENT_DOC), environment)
	if target == nil then
		return fail(problem or "no target")
	end
	return target
end

local function showKeyLink()
	local targets = {}
	for _, environment in environments() do
		table.insert(targets, targetOf(environment))
	end
	print(LaunchCalls.keyLink(targets))
end

local function readPlan(): (LaunchPlan.Plan, { string })
	return LaunchPlan.of({
		environment = fs.readFile(ENVIRONMENT_DOC),
		prices = fs.readFile("docs/precios.md"),
		badges = fs.readFile("docs/insignias.md"),
		page = fs.readFile("docs/pagina.md"),
		texts = fs.readFile("assets/page/locale/game.csv"),
		products = Shop.Products,
		passes = Shop.Passes,
		badgeIds = Badges.Ids,
		title = Game.Title,
		seats = Game.MaxPlayers,
		exists = fs.isFile,
	})
end

local function sender(key: string): (LaunchHttp.Request) -> LaunchHttp.Response
	return function(request)
		assert(LaunchHttp.isRoblox(request.url), "the key only travels to Roblox")
		local headers: { [string]: string | { string } } = { ["x-api-key"] = key }
		if request.contentType then
			headers["Content-Type"] = request.contentType
		end
		local response = net.request({
			url = request.url,
			method = request.method,
			headers = headers,
			body = request.body,
		})
		return { ok = response.ok, statusCode = response.statusCode, body = response.body }
	end
end

local function today(): string
	return os.date("!%Y-%m-%d") :: string
end

local function run(plan: LaunchPlan.Plan, environment: string, mayWrite: boolean)
	local target = targetOf(environment)
	local steps = stepsAsked()
	local key = process.env[LaunchCalls.KEY_VARIABLE]
	if key == nil or key == "" then
		fail(
			`set the environment variable {LaunchCalls.KEY_VARIABLE}; --key gives the address to create it`
		)
		return
	end
	print(
		`launch: {if mayWrite then "changing" else "only looking at"} {environment}, universe {target.universeId}`
	)
	local problems = LaunchRun.run({
		plan = plan,
		target = target,
		steps = steps,
		mayWrite = mayWrite,
		mayReplace = hasFlag("--replace"),
		mayRetry = hasFlag("--retry"),
		send = sender(key),
		read = fs.readFile,
		exists = fs.isFile,
		write = fs.writeFile,
		say = print,
		wait = function(seconds)
			task.wait(seconds)
		end,
		today = today,
	})
	if #problems > 0 then
		local list = table.concat(problems, "\n  ")
		fail(`{#problems} steps did not finish; fix them and run it again:\n  {list}`)
	end
	print(if mayWrite then "launch: done" else "launch: nothing was changed")
end

local function main()
	if hasFlag("--key") then
		showKeyLink()
		return
	end
	local asked = environments()
	if #asked > 1 then
		fail("one game at a time")
	end
	local mayWrite = hasFlag("--apply")
	if mayWrite and hasFlag("--look") then
		fail("--look changes nothing and --apply does: say one of them")
	end
	local plan, problems = readPlan()
	if #problems > 0 then
		fail(`the plan is not right yet:\n  {table.concat(problems, "\n  ")}`)
	end
	if mayWrite or hasFlag("--look") then
		run(plan, asked[1], mayWrite)
		return
	end
	for _, line in LaunchPlan.describe(plan) do
		print(line)
	end
	print("launch: this is only the plan; nothing was sent to Roblox")
end

main()
