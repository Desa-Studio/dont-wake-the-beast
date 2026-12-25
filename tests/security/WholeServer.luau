--!strict
-- WholeServer: what must always hold in a server, whatever its players did: no beast in two arms or in
-- nobody's, and every profile fit to load again as it is.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local RebirthSteps = require(ReplicatedStorage.Tests.server.Services.RebirthSteps)

type Harness = ServerHarness.Harness

local WholeServer = {}

-- What is wrong with the beasts: one in two arms, in the arms of somebody else, or in nobody's.
local function beastProblems(h: Harness): { string }
	local problems, carriers = {}, {} :: { [string]: number }
	for _, session in h.ctx.PlayerSession.all() do
		for _, id in h.ctx.Trip.cargoOf(session) do
			if carriers[id] then
				table.insert(problems, `{id} is carried twice`)
			end
			carriers[id] = session.userId
		end
	end
	for id, holder in carriers do
		if h.ctx.Beasts.get(id) == nil then
			table.insert(problems, `{holder} carries {id}, which is not in the world`)
		end
	end
	for _, beast in h.ctx.Beasts.all() do
		local holder = carriers[beast.id]
		if (beast.state == "Carried") ~= (holder ~= nil) or beast.carrier ~= holder then
			table.insert(problems, `{beast.id} is {beast.state}, of {beast.carrier} and {holder}`)
		end
	end
	return problems
end

-- What is wrong with the Dream Bed of `session`: two in it, or another one than the service says.
local function bedProblems(
	h: Harness,
	session: Context.Session,
	profile: Profile.Profile
): { string }
	local asleep: { number } = {}
	for index, beast in profile.beasts do
		if beast.wakesAt then
			table.insert(asleep, index)
		end
	end
	local bed = h.ctx.Pen.bedOf(session)
	local isWhole = #asleep <= 1 and asleep[1] == (if bed then bed.index else nil)
	return if isWhole
		then {}
		else { `the beds of {session.userId} are {table.concat(asleep, ", ")}` }
end

-- What is wrong with what each player has.
local function playerProblems(h: Harness): { string }
	local problems = {}
	for _, session in h.ctx.PlayerSession.all() do
		local profile = assert(session.profile, "expected a profile")
		-- As the next server reads it, on a copy: it refuses what it cannot, and names what it mends.
		local ok, _, mended = pcall(ProfileRules.migrate, RebirthSteps.copy(profile))
		if not ok or #mended > 0 then
			table.insert(problems, `the profile of {session.userId} does not load as it is`)
		end
		table.move(ProfileRules.validate(profile), 1, 99, #problems + 1, problems)
		local capacity = h.ctx.Pen.capacityOf(session)
		if #profile.beasts > capacity then
			table.insert(problems, `{#profile.beasts} beasts in a pen of {capacity}`)
		end
		table.move(bedProblems(h, session, profile), 1, 9, #problems + 1, problems)
		local seen: { [string]: true } = {}
		for _, id in profile.purchaseIds do
			if seen[id] then
				table.insert(problems, `the receipt {id} is there twice`)
			end
			seen[id] = true
		end
		for index, code in profile.codes do
			if table.find(profile.codes, code) ~= index then
				table.insert(problems, `the code {code} paid twice`)
			end
		end
		if h.ctx.Trip.calmChargesOf(session) < 0 then
			table.insert(problems, "less than no Calm charges")
		end
	end
	return problems
end

-- Everything that is wrong in the server of `h` now; empty when nothing is.
function WholeServer.problems(h: Harness): { string }
	local problems = beastProblems(h)
	table.move(playerProblems(h), 1, 99, #problems + 1, problems)
	return problems
end

return WholeServer
