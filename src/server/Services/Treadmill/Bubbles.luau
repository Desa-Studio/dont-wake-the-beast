--!strict
-- Bubbles: the bubbles each player who trains may pop (spec 009, line E). They come out as Rules/BubbleRules
-- counts them, so there is nothing to run here: since when each player trains and the last bubble they
-- popped is all it takes to pay each one once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BubbleRules = require(ReplicatedStorage.Shared.Rules.BubbleRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

type Run = { read from: number, popped: number }

local Bubbles = {}

local ctx: Context.ServerContext
-- Who trains now.
local runs: { [Session]: Run } = {}

-- Stores the context. Must not yield.
function Bubbles.init(context: Context.ServerContext)
	ctx = context
end

-- Counts the bubbles of the player of `session` from `at`, or stops for nil, and tells the client.
function Bubbles.follow(session: Session, at: number?)
	runs[session] = if at then { from = at, popped = 0 } else nil
	ctx.PlayerStateSync.set(session, "bubblesFrom", at)
end

-- Takes bubble `number` of the player of `session` at `at`: whether it is the one that is out and they had
-- not popped it.
function Bubbles.take(session: Session, number: number, at: number): boolean
	local run = runs[session]
	if run == nil or number <= run.popped or number ~= BubbleRules.numberAt(run.from, at) then
		return false
	end
	run.popped = number
	return true
end

return Bubbles
