--!strict
-- The trial of the saved profiles in the test game: that a profile of an older version opens with today's
-- game and loses nothing. It only reads Roblox. The protocol is specs/011-tercer-ciclo/ensayo-guardado.md.
-- `lune run tools/rehearse` says where the trial is and what comes next.
-- `lune run tools/rehearse -- --before` reads the profile, before publishing the new version.
-- `lune run tools/rehearse -- --after` reads it again after playing, and compares.
-- `lune run tools/rehearse -- --key` gives the address of a key that can do only this.
-- The key comes from the environment variable ROBLOX_LAUNCH_API_KEY and is never printed.
local fs = require("@lune/fs")
local process = require("@lune/process")

local GameModules = require("./lib/GameModules")
local LaunchCalls = require("./lib/LaunchCalls")
local LaunchNet = require("./lib/LaunchNet")
local LaunchRecord = require("./lib/LaunchRecord")
local Rehearsal = require("./lib/Rehearsal")
local RehearsalRun = require("./lib/RehearsalRun")

local ENVIRONMENT_DOC = "docs/entorno.md"

local function fail(message: string): never
	print(`rehearse: {message}`)
	return process.exit(1)
end

-- The folder that every worktree of the repository shares: the reading is there after one is removed, and
-- git never commits it.
local function keptAt(): string
	local found = process.exec("git", { "rev-parse", "--path-format=absolute", "--git-common-dir" })
	if not found.ok then
		return fail("this is not a clone of the repository")
	end
	return `{string.gsub(found.stdout, "%s+$", "")}/rehearsal-before.json`
end

local function hasFlag(flag: string): boolean
	return table.find(process.args, flag) ~= nil
end

local function say(problems: { string }, done: string)
	if #problems > 0 then
		fail(`{#problems} problems:\n  {table.concat(problems, "\n  ")}`)
	end
	print(`rehearse: {done}`)
end

local function main()
	local doc = fs.readFile(ENVIRONMENT_DOC)
	local target, problem = LaunchCalls.targetOf(doc, "staging")
	local userId = string.match(doc, "\n|%s*Cuenta del ensayo%s*|%s*`(%d+)`")
	if target == nil or userId == nil then
		fail(problem or `{ENVIRONMENT_DOC} does not say the account of the trial`)
		return
	end
	if hasFlag("--key") then
		print(LaunchCalls.keyLink({ target }, true))
		return
	end
	local disk = LaunchRecord.DISK
	local isBefore, isAfter = hasFlag("--before"), hasFlag("--after")
	if isBefore == isAfter then
		local mark = LaunchRecord.read(disk).rehearsals[target.universeId]
		print(
			`rehearse: {mark or "nothing read yet"}. First --before, then publish and play, then --after`
		)
		return
	end
	local key = process.env[LaunchCalls.KEY_VARIABLE]
	if key == nil or key == "" then
		fail(`set the environment variable {LaunchCalls.KEY_VARIABLE}`)
		return
	end
	local world: RehearsalRun.World = {
		read = disk.read,
		exists = disk.exists,
		write = disk.write,
		universeId = target.universeId,
		userId = userId,
		keptAt = keptAt(),
		rules = Rehearsal.rulesOf(GameModules.load),
		send = LaunchNet.sender(key),
		say = print,
		now = function()
			return os.date("!%Y-%m-%dT%H:%M:%SZ") :: string
		end,
	}
	if isBefore then
		say(
			RehearsalRun.before(world),
			"commit tools/launch-record.json; now the new version can be published"
		)
	else
		say(RehearsalRun.after(world), "the profile lost nothing; commit tools/launch-record.json")
	end
end

main()
