--!strict
-- Why tools/publish waits for the trial of the saved profiles (tools/rehearse): once a server of a new
-- version opens a profile, the old one is gone and nobody can compare it. No files here.

local RehearsalGuard = {}

-- Returns the version of the profile that the source of Rules/ProfileRules writes, or nil.
function RehearsalGuard.versionOf(rules: string): string?
	return string.match(rules, "\nlocal CURRENT_VERSION = (%d+)")
end

-- Writes what is remembered of a trial: the version of the profile, `read` or `passed`, and the date.
function RehearsalGuard.mark(version: number, state: "read" | "passed", today: string): string
	return `{version} {state} {today}`
end

-- Returns why not to publish to `environment` yet, or nil. `mark` is what is remembered of the trial.
function RehearsalGuard.problem(environment: string, mark: string?, rules: string): string?
	local version = RehearsalGuard.versionOf(rules)
	if version == nil then
		return "Rules/ProfileRules does not say its CURRENT_VERSION"
	end
	local tried, state = string.match(mark or "", "^(%d+) (%a+)")
	if tried ~= version then
		return `nobody has read a profile from before version {version}. Publishing first spoils the trial: run "lune run tools/rehearse -- --before"`
	elseif environment == "production" and state ~= "passed" then
		return `the trial of version {version} of the profile has not passed: run "lune run tools/rehearse -- --after"`
	end
	return nil
end

RehearsalGuard.SKIP = "--without-rehearsal"

-- Whether that problem stops a publication with these arguments. A dry run uploads nothing.
function RehearsalGuard.stops(problem: string?, arguments: { string }): boolean
	return problem ~= nil
		and table.find(arguments, "--dry-run") == nil
		and table.find(arguments, RehearsalGuard.SKIP) == nil
end

return RehearsalGuard
