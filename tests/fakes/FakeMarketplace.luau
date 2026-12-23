--!strict
-- Hand-made marketplace, by key as `ctx.deps.marketplace`: it sells, owns, closes prompts and
-- delivers receipts only when a test says so, and it can hold or fail the reads of the passes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)

-- What became of a receipt: `done` once the handler answered, and then what it answered.
export type Decision = { done: boolean, granted: boolean? }
export type Prompt = { userId: number, key: string }

type Handler = (receipt: Shop.Receipt) -> boolean
-- A read of a pass that waits to be released.
type Read = { key: string, thread: thread }

type Fields = {
	-- Every prompt opened, in order.
	prompts: { Prompt },
	-- The key of every read of a pass, in order.
	reads: { string },
	_promptClosed: Packages.Signal<Player, string, boolean>,
	_forSale: { [string]: true },
	_owned: { [string]: true },
	_failures: number,
	_isHolding: boolean,
	_released: { [string]: true },
	_reads: { Read },
	_handler: Handler?,
}

local FakeMarketplace = {}
FakeMarketplace.__index = FakeMarketplace

export type FakeMarketplace = typeof(setmetatable({} :: Fields, FakeMarketplace))

-- Creates a marketplace with nothing for sale and no pass owned.
function FakeMarketplace.new(): FakeMarketplace
	local promptClosed: Packages.Signal<Player, string, boolean> = Signal.new()
	local fields: Fields = {
		prompts = {},
		reads = {},
		_promptClosed = promptClosed,
		_forSale = {},
		_owned = {},
		_failures = 0,
		_isHolding = false,
		_released = {},
		_reads = {},
		_handler = nil,
	}
	return setmetatable(fields, FakeMarketplace)
end

local function ownedKey(userId: number, key: string): string
	return `{userId}:{key}`
end

-- Puts each of those keys on sale, products and passes alike.
function FakeMarketplace.sell(self: FakeMarketplace, ...: string)
	for _, key in { ... } do
		self._forSale[key] = true
	end
end

-- Takes `key` off sale, as an id that Roblox retires.
function FakeMarketplace.withdraw(self: FakeMarketplace, key: string)
	self._forSale[key] = nil
end

-- From now on the player `userId` owns the pass `key`, or does not.
function FakeMarketplace.own(
	self: FakeMarketplace,
	userId: number,
	key: Shop.PassKey,
	owned: boolean
)
	self._owned[ownedKey(userId, key)] = if owned then true else nil
end

-- The next `count` reads of a pass throw.
function FakeMarketplace.failOwns(self: FakeMarketplace, count: number)
	self._failures = count
end

-- From now on every read of a pass waits until its key, or all of them, is released.
function FakeMarketplace.holdOwns(self: FakeMarketplace)
	self._isHolding = true
	self._released = {}
end

-- Lets the reads of `key` go on, the ones waiting and the next ones; without `key`, all of them.
-- Each answers what the player owns at that moment.
function FakeMarketplace.releaseOwns(self: FakeMarketplace, key: string?)
	if key then
		self._released[key] = true
	else
		self._isHolding = false
	end
	local waiting = self._reads
	self._reads = {}
	for _, read in waiting do
		if key == nil or read.key == key then
			task.spawn(read.thread)
		else
			table.insert(self._reads, read)
		end
	end
end

-- Lets only the read that waits longest go on, and answers `owned` whatever the player owns: one that
-- comes late. With `last`, the one that waits least.
function FakeMarketplace.answerOne(self: FakeMarketplace, owned: boolean, last: boolean?)
	local read = table.remove(self._reads, if last then #self._reads else 1)
	assert(read, "FakeMarketplace: no read of a pass is waiting")
	task.spawn(read.thread, owned)
end

-- Delivers a receipt to whoever handles them, as Roblox does, and returns what becomes of it:
-- `done` stays false while the handler waits. `key` is nil for a product the game does not know.
function FakeMarketplace.receipt(
	self: FakeMarketplace,
	userId: number,
	key: Shop.ProductKey?,
	purchaseId: string
): Decision
	local handler = assert(self._handler, "FakeMarketplace: nobody handles the receipts")
	local decision: Decision = { done = false }
	task.spawn(function()
		decision.granted = handler({ purchaseId = purchaseId, userId = userId, key = key })
		decision.done = true
	end)
	return decision
end

-- The prompt of `key` that `player` had open closes.
function FakeMarketplace.closePrompt(
	self: FakeMarketplace,
	player: Player,
	key: string,
	purchased: boolean
)
	self._promptClosed:Fire(player, key, purchased)
end

-- One read of a pass, which waits while the reads are held.
local function ownsPass(self: FakeMarketplace, player: Player, key: Shop.PassKey): boolean
	table.insert(self.reads, key)
	if self._failures > 0 then
		self._failures -= 1
		error("FakeMarketplace: ownsPass was told to fail")
	end
	if self._isHolding and not self._released[key] then
		table.insert(self._reads, { key = key, thread = coroutine.running() })
		-- What answerOne says; releaseOwns says nothing.
		local answer = coroutine.yield()
		if answer ~= nil then
			return answer
		end
	end
	return self._owned[ownedKey(player.UserId, key)] == true
end

-- Returns this fake typed as what `ctx.deps.marketplace` holds.
function FakeMarketplace.asMarketplace(self: FakeMarketplace): Shop.Marketplace
	return {
		isForSale = function(key: string): boolean
			return self._forSale[key] == true
		end,
		prompt = function(player: Player, key: string)
			table.insert(self.prompts, { userId = player.UserId, key = key })
		end,
		ownsPass = function(player: Player, key: Shop.PassKey): boolean
			return ownsPass(self, player, key)
		end,
		onReceipt = function(handler: Handler)
			self._handler = handler
		end,
		PromptClosed = self._promptClosed,
	}
end

return FakeMarketplace
