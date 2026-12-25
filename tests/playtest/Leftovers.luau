--!strict
-- Leftovers: what a server still has of the players of tests/playtest once all of them left: a session, a
-- beast in some arms or loose, a cart, or a service that holds on to somebody who is not there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local Day = require(script.Parent.Day)
local Kid = require(script.Parent.Kid)

-- How long the server goes on alone: past what a loose beast lasts and what comes back later.
local ALONE_SECONDS = 120
-- How many frames the garbage collector gets, and how much garbage each, so that it runs.
local FRAMES = 400
local TABLES = 40
local TABLE_SIZE = 20000
-- The latest call of an event keeps its arguments until the next one.
local KEPT_BY_EVENTS = 1

export type Watched = { [any]: true }

local Leftovers = {}

-- From now on remembers, without holding on to them, the sessions of `day`.
function Leftovers.watch(day: Day.Day): Watched
	-- Reason: weak keys: a session is forgotten here once nobody else keeps it.
	local sessions: Watched = setmetatable({}, { __mode = "k" }) :: any
	for _, session in day.h.ctx.PlayerSession.all() do
		sessions[session] = true
	end
	day.h.ctx.PlayerSession.SessionAdded:Connect(function(session)
		sessions[session] = true
	end)
	return sessions
end

local function countOf(sessions: Watched): number
	local count = 0
	for _ in sessions do
		count += 1
	end
	return count
end

-- How many of `sessions` somebody still keeps after the garbage collector ran.
local function kept(sessions: Watched): number
	for _ = 1, FRAMES do
		if countOf(sessions) <= KEPT_BY_EVENTS then
			break
		end
		for _ = 1, TABLES do
			local _garbage = table.create(TABLE_SIZE, 0)
		end
		task.wait()
	end
	return countOf(sessions)
end

-- Every kid leaves, whatever it is doing. Returns what is left of them some time later.
function Leftovers.of(day: Day.Day, sessions: Watched): { string }
	local h, left = day.h, {}
	for _, kid in day.kids do
		Kid.leave(kid)
	end
	ServerHarness.run(h, ALONE_SECONDS)
	task.wait()
	Day.look(day)
	if #h.ctx.PlayerSession.all() > 0 then
		table.insert(left, `{#h.ctx.PlayerSession.all()} sessions`)
	end
	for _, beast in h.ctx.Beasts.all() do
		if beast.state == "Carried" or beast.state == "Loose" then
			table.insert(left, `{beast.id}, {beast.state}`)
		end
	end
	local carts = assert(h.root:FindFirstChild("Carts"), "expected a world with carts")
	if #carts:GetChildren() > 0 then
		table.insert(left, `{#carts:GetChildren()} carts`)
	end
	local count = kept(sessions)
	if count > KEPT_BY_EVENTS then
		table.insert(left, `{count} sessions that something keeps`)
	end
	return left
end

return Leftovers
