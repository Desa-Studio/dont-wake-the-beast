--!strict
-- MarketplaceSim: trial purchases (decision D93). It wraps the real marketplace and sells for
-- pretend what has no id yet: its receipts reach the same handler as the real ones. What has an id
-- goes through untouched. It gives paid things for free, so it refuses to exist in a server without
-- the development shortcuts: a mistake in Main stops the boot instead of opening the shop.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Signal = require(ReplicatedStorage.Packages.Signal)
local DevToolsConfig = require(ReplicatedStorage.Shared.Config.DevTools)
local ShopConfig = require(ReplicatedStorage.Shared.Config.Shop)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local DevToolsRules = require(ReplicatedStorage.Shared.Rules.DevToolsRules)
local ShopIds = require(ReplicatedStorage.Shared.Rules.ShopIds)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)

-- What a trial purchase does: it is paid; the player closes the prompt without paying; the receipt
-- is late; it comes twice; or the receipt of the next Speed step comes before it.
export type Mode = "Buy" | "Cancel" | "Late" | "Twice" | "Ahead"
-- The mode is one for the whole server, and stays until somebody changes it.
export type Sim = Shop.Marketplace & { read mode: () -> Mode, read nextMode: () -> Mode }

type Delay = (seconds: number, fn: () -> ()) -> ()
type Handler = (receipt: Shop.Receipt) -> boolean
-- Hands receipts to the shop and keeps the ones it refused.
type Desk = {
	read setHandler: (handler: Handler) -> (),
	-- Delivers `receipt`, `copies` times at once, and then what its player has refused so far.
	read deliver: (receipt: Shop.Receipt, copies: number) -> (),
}

type State = {
	read live: Shop.Marketplace,
	read delay: Delay,
	read desk: Desk,
	read promptClosed: Packages.Signal<Player, string, boolean>,
	-- The passes bought in this server, by user id and key.
	read owned: { [string]: true },
	mode: Mode,
}

local SCOPE = "MarketplaceSim"
local SECONDS = DevToolsConfig.Purchases

local MODES: { Mode } = { "Buy", "Cancel", "Late", "Twice", "Ahead" }
table.freeze(MODES)

local MarketplaceSim = {}

-- The modes in the order `nextMode` goes round them; a simulator starts in the first.
MarketplaceSim.MODES = MODES

-- Whether `key` is in the shop with an empty id.
local function isSimulated(key: string): boolean
	local row = ShopConfig.Products[key] or ShopConfig.Passes[key]
	return row ~= nil and ShopIds.of(row, game.GameId) == 0
end

local function receiptOf(userId: number, key: Shop.ProductKey): Shop.Receipt
	-- A new GUID each time: a purchase id never meets one that a profile already saved.
	local purchaseId = `sim-{HttpService:GenerateGUID(false)}`
	return table.freeze({ purchaseId = purchaseId, userId = userId, key = key })
end

local function newDesk(): Desk
	local handler: Handler? = nil
	-- The receipts each player has paid and the shop has not granted, by user id and purchase id.
	local refused: { [number]: { [string]: Shop.Receipt } } = {}

	-- Hands over one receipt in a thread of its own, since the handler may wait. As in Roblox, a
	-- handler that throws has not granted it; unlike there, neither has a missing one, so it shows.
	local function hand(receipt: Shop.Receipt)
		task.spawn(function()
			local isDone, answer = false, "nobody handles the receipts" :: unknown
			if handler then
				isDone, answer = pcall(handler, receipt)
			end
			local isGranted = isDone and answer == true
			if not isDone then
				Log.warn(SCOPE, `the receipt of {receipt.key} was not handled: {answer}`)
			end
			local ofPlayer = refused[receipt.userId] or {}
			refused[receipt.userId] = ofPlayer
			ofPlayer[receipt.purchaseId] = if isGranted then nil else receipt
			local result = if isGranted then "granted" else "refused"
			Log.info(SCOPE, `receipt of {receipt.key}, {receipt.purchaseId}: {result}`)
		end)
	end

	return {
		setHandler = function(newHandler: Handler)
			handler = newHandler
		end,
		deliver = function(receipt: Shop.Receipt, copies: number)
			local again = refused[receipt.userId] or {}
			refused[receipt.userId] = {}
			for _ = 1, copies do
				hand(receipt)
			end
			for _, old in again do
				hand(old)
			end
		end,
	}
end

-- Sends the shop what a purchase in `mode` brings once paid: `receipt`, or more than that.
local function send(desk: Desk, delay: Delay, mode: Mode, receipt: Shop.Receipt)
	local step = if receipt.key then ShopRules.stepOf(receipt.key) else nil
	local ahead = if step then ShopRules.keyOf(step + 1) else nil
	if mode == "Ahead" and ahead and isSimulated(ahead) then
		desk.deliver(receiptOf(receipt.userId, ahead), 1)
		delay(SECONDS.AheadSeconds, function()
			desk.deliver(receipt, 1)
		end)
	else
		desk.deliver(receipt, if mode == "Twice" then 2 else 1)
	end
end
-- Whether a trial purchase may exist here: the same rule that gives the shortcuts to a server.
local function assertTrialServer()
	if not DevToolsRules.isEnabled(game.GameId, RunService:IsStudio()) then
		error(`{SCOPE}: universe {game.GameId} has no trial purchases`, 0)
	end
end

local function passKey(player: Player, key: string): string
	return `{player.UserId}:{key}`
end

-- The prompt of `key` closes, as `mode` says.
local function close(state: State, player: Player, key: string, mode: Mode)
	local isPurchased = mode ~= "Cancel"
	if isPurchased and ShopConfig.Passes[key] then
		state.owned[passKey(player, key)] = true
	end
	Log.info(SCOPE, `{player.Name} closed the prompt of {key}: {mode}`)
	state.promptClosed:Fire(player, key, isPurchased)
end

-- Opens the prompt of `key`. As in Roblox, the receipt of a product comes when it is paid and the
-- close when the player presses OK, so the receipt may have ended by then; on Late it comes after.
local function prompt(state: State, player: Player, key: string)
	if not isSimulated(key) then
		state.live.prompt(player, key)
		return
	end
	local mode, desk, delay = state.mode, state.desk, state.delay
	delay(SECONDS.CloseSeconds, function()
		close(state, player, key, mode)
	end)
	-- A pass brings no receipt.
	if mode == "Cancel" or ShopConfig.Passes[key] then
		return
	end
	-- Reason: ValidateShop checks that every row of Products is a ProductKey.
	local receipt = receiptOf(player.UserId, key :: Shop.ProductKey)
	local wait = if mode == "Late"
		then SECONDS.CloseSeconds + SECONDS.LateSeconds
		else SECONDS.PaySeconds
	delay(wait, function()
		send(desk, delay, mode, receipt)
	end)
end
local function nextMode(state: State): Mode
	local index = table.find(MODES, state.mode) or 0
	state.mode = MODES[index % #MODES + 1]
	return state.mode
end

-- Wraps `live` for a trial server; throws in any other. `delay` calls `fn` after some seconds:
-- `task.delay` in the game. It lives as long as the server, and so does its connection to `live`.
function MarketplaceSim.new(live: Shop.Marketplace, delay: Delay): Sim
	assertTrialServer()
	local promptClosed: Packages.Signal<Player, string, boolean> = Signal.new()
	local state: State = {
		live = live,
		delay = delay,
		desk = newDesk(),
		promptClosed = promptClosed,
		owned = {},
		mode = MODES[1],
	}
	live.PromptClosed:Connect(function(player: Player, key: string, isPurchased: boolean)
		promptClosed:Fire(player, key, isPurchased)
	end)
	return table.freeze({
		isForSale = function(key: string): boolean
			return isSimulated(key) or live.isForSale(key)
		end,
		prompt = function(player: Player, key: string)
			prompt(state, player, key)
		end,
		ownsPass = function(player: Player, key: Shop.PassKey): boolean
			if isSimulated(key) then
				return state.owned[passKey(player, key)] == true
			end
			return live.ownsPass(player, key)
		end,
		-- The real one gets the handler too: with none, Roblox takes every purchase as granted.
		onReceipt = function(handler: Handler)
			live.onReceipt(handler)
			state.desk.setHandler(handler)
		end,
		PromptClosed = promptClosed,
		mode = function(): Mode
			return state.mode
		end,
		nextMode = function(): Mode
			return nextMode(state)
		end,
	})
end

return MarketplaceSim
