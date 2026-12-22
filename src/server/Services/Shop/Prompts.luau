--!strict
-- Prompts: the prompt of Roblox each player has open and which of their products are paid and wait
-- for their receipt (decision D86). One prompt at a time, and a product is not sold again until a
-- receipt of it was processed. The receipt may come before the prompt closes or after.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Shop)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

-- The latest prompt of one key: when it closed with a purchase, whether a receipt of the key was
-- processed since it opened, and the coins its pack showed.
type Attempt = { closedAt: number?, isReceived: boolean, shown: number? }

type Desk = {
	-- The prompt that is open, and since when.
	open: { read key: string, read at: number }?,
	attempts: { [string]: Attempt },
}

local Prompts = {}

local clock: () -> number
-- What each open session has asked for. No other module writes it.
local desks: { [Session]: Desk } = {}

-- Stores the clock of the server. Must not yield.
function Prompts.init(context: Context.ServerContext)
	clock = context.deps.clock
end

-- Starts an empty desk for a session that opened.
function Prompts.track(session: Session)
	desks[session] = { open = nil, attempts = {} }
end

-- Forgets the desk of a session that is closing.
function Prompts.forget(session: Session)
	desks[session] = nil
end

-- Whether something that started at `since` still keeps the shop busy: a close or a receipt that
-- never comes stops doing it after PromptBusySeconds.
local function isRecent(since: number): boolean
	return clock() - since < Config.PromptBusySeconds
end

-- Whether the player of `session` has a prompt open, or paid for `key` and waits for its receipt.
function Prompts.isBusy(session: Session, key: string): boolean
	local desk = desks[session]
	if desk == nil or (desk.open and isRecent(desk.open.at)) then
		return true
	end
	local attempt = desk.attempts[key]
	return attempt ~= nil and attempt.closedAt ~= nil and isRecent(attempt.closedAt)
end

-- The prompt of `key` opened now; `shown` is what the pack pays at this moment. What was known of
-- an earlier prompt of the key is forgotten.
function Prompts.opened(session: Session, key: string, shown: number?)
	local desk = desks[session]
	if desk then
		desk.open = { key = key, at = clock() }
		desk.attempts[key] = { closedAt = nil, isReceived = false, shown = shown }
	end
end

-- The client says that the prompt of `key` closed. Returns whether that is the prompt it has open;
-- if not, nothing changes. With `awaitsReceipt` the key stays busy until its receipt is processed,
-- unless that happened already.
function Prompts.closed(session: Session, key: string, awaitsReceipt: boolean): boolean
	local desk = desks[session]
	if desk == nil or desk.open == nil or desk.open.key ~= key then
		return false
	end
	desk.open = nil
	local attempt = desk.attempts[key]
	if attempt and awaitsReceipt and not attempt.isReceived then
		attempt.closedAt = clock()
	else
		desk.attempts[key] = nil
	end
	return true
end

-- A receipt of `key` that this server had not seen was processed, granted or not.
function Prompts.received(session: Session, key: string)
	local desk = desks[session]
	local attempt = if desk then desk.attempts[key] else nil
	if desk == nil or attempt == nil then
		return
	end
	if attempt.closedAt then
		desk.attempts[key] = nil
	else
		attempt.isReceived = true
		attempt.shown = nil
	end
end

-- The coins the pack `key` showed when its prompt opened; 0 when there is none to honor.
function Prompts.shownOf(session: Session, key: string): number
	local desk = desks[session]
	local attempt = if desk then desk.attempts[key] else nil
	return if attempt then attempt.shown or 0 else 0
end

return Prompts
