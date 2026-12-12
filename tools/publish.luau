--!strict
-- Builds the place and publishes it as a new version through Open Cloud.
-- `lune run tools/publish -- staging` publishes default.project.json to the test universe.
-- `lune run tools/publish -- staging --project spikes/x/spike.project.json` publishes another project.
-- `lune run tools/publish -- staging --dry-run` builds and shows the target without uploading.
-- The key comes from the environment variable ROBLOX_OPEN_CLOUD_API_KEY and is never printed.
local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")

local Publish = require("./lib/Publish")

local ENVIRONMENT_DOC = "docs/entorno.md"
local DEFAULT_PROJECT = "default.project.json"
local OUTPUT = "build/publish.rbxl"

local function fail(message: string): never
	print(`publish: {message}`)
	return process.exit(1)
end

local function valueOf(flag: string, default: string): string
	local index = table.find(process.args, flag)
	return if index then process.args[index + 1] or default else default
end

local function environmentOf(): string
	for _, argument in process.args do
		if argument == "staging" or argument == "production" then
			return argument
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

local function upload(target: Publish.Target, key: string): number
	local response = net.request({
		url = Publish.urlOf(target),
		method = "POST",
		headers = { ["x-api-key"] = key, ["Content-Type"] = "application/octet-stream" },
		body = fs.readFile(OUTPUT),
	})
	if not response.ok then
		return fail(Publish.explain(response.statusCode, response.body))
	end
	local version = Publish.versionOf(response.body)
	if version == nil then
		return fail(`the server accepted the place but sent no version number: {response.body}`)
	end
	return version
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

	build(valueOf("--project", DEFAULT_PROJECT))
	print(`target: {environment}, universe {target.universeId}, place {target.placeId}`)
	if isDryRun or key == nil then
		print("publish: dry run, nothing uploaded")
		return
	end
	local version = upload(target, key)
	print(`publish: version {version} of place {target.placeId} is live in {environment}`)
end

main()
