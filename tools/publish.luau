--!strict
-- Builds the place and publishes it as a new version through Open Cloud.
-- `lune run tools/publish -- staging` publishes default.project.json to the test universe.
-- `lune run tools/publish -- staging --project spikes/x/spike.project.json` publishes another project.
-- `lune run tools/publish -- staging --dry-run` builds and shows the target without uploading.
-- Before uploading, lib/RehearsalGuard asks for the trial of the saved profiles (tools/rehearse). With
-- `--without-rehearsal` it only warns: the trial of this version can never be done after that.
-- Before building, lib/ReleaseGuard refuses what would only show after publishing.
-- The key comes from the environment variable ROBLOX_OPEN_CLOUD_API_KEY and is never printed.
local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")
local task = require("@lune/task")

local LaunchRecord = require("./lib/LaunchRecord")
local Publish = require("./lib/Publish")
local RehearsalGuard = require("./lib/RehearsalGuard")
local ReleaseGuard = require("./lib/ReleaseGuard")

local ENVIRONMENT_DOC = "docs/entorno.md"
local DEFAULT_PROJECT = "default.project.json"
local SHOP_CONFIG = "src/shared/Config/Shop.luau"
local PROFILE_RULES = "src/shared/Rules/ProfileRules.luau"
local OUTPUT = "build/publish.rbxl"
local BOUNDARY = "dwtb-publish-7f3c1a9e5b2d4c68"
local POLL_SECONDS = 2
local POLL_ATTEMPTS = 60

local function fail(message: string): never
	print(`publish: {message}`)
	return process.exit(1)
end

local function valueOf(flag: string, default: string): string
	local index = table.find(process.args, flag)
	return if index then process.args[index + 1] or default else default
end

local function environmentOf(): ReleaseGuard.Environment
	for _, argument in process.args do
		if argument == "staging" or argument == "production" then
			return argument :: ReleaseGuard.Environment
		end
	end
	return fail("say where to publish: lune run tools/publish -- <staging|production>")
end

local function build(project: string)
	if not fs.isDir("build") then
		fs.writeDir("build")
	end
	print(`$ rojo build {project} -o {OUTPUT}`)
	local result = process.exec("rojo", { "build", project, "-o", OUTPUT }, { stdio = "inherit" })
	if result.code ~= 0 then
		fail(`rojo build failed (exit {result.code})`)
	end
end

-- Stops here when the guard finds a reason not to publish this project, dry run or not.
local function guard(environment: ReleaseGuard.Environment, project: string)
	local shop = if fs.isFile(SHOP_CONFIG) then fs.readFile(SHOP_CONFIG) else ""
	local problems = ReleaseGuard.problems(environment, fs.readFile(project), shop)
	for _, problem in problems do
		print(`publish: {problem}`)
	end
	if #problems > 0 then
		fail(`{#problems} reasons not to publish {project} to {environment}`)
	end
end

-- Warns that publishing now spoils the trial of the saved profiles, and stops unless it was accepted.
-- The mark is always the one of the test game: that is where the trial is done.
local function guardProfiles(environment: ReleaseGuard.Environment)
	local test = Publish.targetOf(fs.readFile(ENVIRONMENT_DOC), "staging")
	local rehearsals = LaunchRecord.read(LaunchRecord.DISK).rehearsals
	local mark = if test then rehearsals[test.universeId] else nil
	local problem = RehearsalGuard.problem(environment, mark, fs.readFile(PROFILE_RULES))
	if problem then
		print(`publish: WARNING, {problem}`)
	end
	if RehearsalGuard.stops(problem, process.args) then
		fail(`nothing was uploaded; {RehearsalGuard.SKIP} publishes all the same`)
	end
end

-- Sends the place file and returns the address of the operation that processes it.
local function upload(target: Publish.Target, key: string): string
	local body = Publish.multipart(BOUNDARY, Publish.requestOf(target), fs.readFile(OUTPUT))
	local response = net.request({
		url = Publish.urlOf(target),
		method = "PATCH",
		headers = {
			["x-api-key"] = key,
			["Content-Type"] = `multipart/form-data; boundary={BOUNDARY}`,
		},
		body = body,
	})
	if not response.ok then
		return fail(Publish.explain(response.statusCode, response.body))
	end
	local operationUrl = Publish.operationUrlOf(response.body)
	if operationUrl == nil then
		return fail(`the server accepted the place but named no operation: {response.body}`)
	end
	return operationUrl
end

-- Polls the operation until Roblox finishes processing the upload.
local function waitFor(operationUrl: string, key: string): Publish.Outcome
	for _ = 1, POLL_ATTEMPTS do
		local response = net.request({ url = operationUrl, headers = { ["x-api-key"] = key } })
		if not response.ok then
			return fail(Publish.explain(response.statusCode, response.body))
		end
		local outcome = Publish.outcomeOf(response.body)
		if outcome.done then
			return outcome
		end
		task.wait(POLL_SECONDS)
	end
	return fail(`the operation did not finish in {POLL_ATTEMPTS * POLL_SECONDS} s: {operationUrl}`)
end

local function main()
	local environment = environmentOf()
	local target, problem = Publish.targetOf(fs.readFile(ENVIRONMENT_DOC), environment)
	if target == nil then
		fail(problem or "no target")
		return
	end
	local isDryRun = table.find(process.args, "--dry-run") ~= nil
	local key = process.env[Publish.KEY_VARIABLE]
	local keyProblem = Publish.keyProblem(key)
	if keyProblem and not isDryRun then
		fail(keyProblem)
		return
	end

	local project = valueOf("--project", DEFAULT_PROJECT)
	guard(environment, project)
	guardProfiles(environment)
	build(project)
	print(`target: {environment}, universe {target.universeId}, place {target.placeId}`)
	if isDryRun or key == nil then
		print("publish: dry run, nothing uploaded")
		return
	end
	local outcome = waitFor(upload(target, key), key)
	if outcome.problem or not outcome.published then
		fail(outcome.problem or `version {outcome.version} was saved but not published`)
		return
	end
	print(`publish: version {outcome.version} of place {target.placeId} is live in {environment}`)
end

main()
