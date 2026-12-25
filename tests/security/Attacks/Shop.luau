--!strict
-- Attacks on the cart, the shop of Robux and the actions whose handler refuses nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Scene = require(ReplicatedStorage.Tests.security.Scene)
local AttackTypes = require(ReplicatedStorage.Tests.security.Attacks.AttackTypes)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local EscapeSteps = require(ReplicatedStorage.Tests.server.Services.Trip.EscapeSteps)

type Attack = AttackTypes.Attack
type Harness = ServerHarness.Harness
type Scene = Scene.Scene

local WITH_CART: PenSteps.Saved = { rebirths = 2 }
local WITH_BROKEN_CART: PenSteps.Saved = { rebirths = 2, cartBroken = true }

-- A request that needs nothing before it.
local function with(args: Scene.Args): (scene: Scene) -> Scene.Args
	return function(): Scene.Args
		return args
	end
end

local function fromMeadow(scene: Scene): Scene.Args
	Scene.toMeadow(scene)
	return {}
end

-- With a beast in the cart, back on the own plot but out of the delivery zone.
local function loaded(scene: Scene): Scene.Args
	CartSteps.capture(scene.h, scene.session)
	CartSteps.toPlot(scene.h, scene.session)
	return {}
end

-- The same four refusals for taking the cart out and for parking it.
local function movesOf(action: string): { Attack }
	return {
		{
			name = `{action} without a cart`,
			action = action,
			code = "no_cart",
			arrange = with({}),
		},
		{
			name = `{action} with a broken cart`,
			action = action,
			code = "broken",
			saved = WITH_BROKEN_CART,
			arrange = with({}),
		},
		{
			name = `{action} with a load`,
			action = action,
			code = "carrying",
			saved = WITH_CART,
			arrange = loaded,
		},
		{
			name = `{action} from afar`,
			action = action,
			code = "too_far",
			saved = WITH_CART,
			arrange = fromMeadow,
		},
	}
end

local REPAIR = "CartRepair"
local repairs: { Attack } = {
	{ name = "a repair without a cart", action = REPAIR, code = "no_cart", arrange = with({}) },
	{
		name = "a repair of a whole cart",
		action = REPAIR,
		code = "not_broken",
		saved = WITH_CART,
		arrange = with({}),
	},
	{
		name = "a repair from afar",
		action = REPAIR,
		code = "too_far",
		saved = WITH_BROKEN_CART,
		arrange = fromMeadow,
	},
	{
		name = "a repair without coins",
		action = REPAIR,
		code = "no_coins",
		saved = WITH_BROKEN_CART,
		arrange = with({}),
	},
}

-- What puts `key` on sale before anybody enters.
local function selling(key: string): (h: Harness) -> ()
	return function(h: Harness)
		h.marketplace:sell(key)
	end
end

-- Asks for `args` once, which opens a prompt, and hands them over to ask again.
local function again(action: string, args: Scene.Args): (scene: Scene) -> Scene.Args
	return function(scene: Scene): Scene.Args
		Scene.must(scene, action, args)
		return args
	end
end

local PRODUCT = "BuyProduct"
local products: { Attack } = {
	{
		name = "a product that is not on sale",
		action = PRODUCT,
		code = "coming_soon",
		arrange = with({ key = "SpeedX2" }),
	},
	{
		name = "a second prompt over the first",
		action = PRODUCT,
		code = "busy",
		before = selling("SpeedX2"),
		arrange = again(PRODUCT, { key = "SpeedX2" }),
	},
	{
		name = "a Speed step they have",
		action = PRODUCT,
		code = "already_owned",
		saved = { speedStep = 1 },
		before = selling("SpeedX2"),
		arrange = with({ key = "SpeedX2" }),
	},
	{
		name = "Speed x4 without x2",
		action = PRODUCT,
		code = "needs_previous",
		before = selling("SpeedX4"),
		arrange = with({ key = "SpeedX4" }),
	},
	{
		name = "an Instant Repair of a whole cart",
		action = PRODUCT,
		code = "cart_fine",
		saved = WITH_CART,
		before = selling("InstantRepair"),
		arrange = with({ key = "InstantRepair" }),
	},
	{
		name = "a Calm Refill with every charge",
		action = PRODUCT,
		code = "calm_full",
		before = selling("CalmRefill"),
		arrange = with({ key = "CalmRefill" }),
	},
	{
		name = "a Second Chance outside its window, as a product",
		action = PRODUCT,
		code = "bad_request",
		before = selling("SecondChance"),
		arrange = with({ key = "SecondChance" }),
	},
}

local PASS = "BuyPass"
local passes: { Attack } = {
	{
		name = "a pass that is not on sale",
		action = PASS,
		code = "coming_soon",
		arrange = with({ key = "Vip" }),
	},
	{
		name = "a second prompt of a pass",
		action = PASS,
		code = "busy",
		before = selling("Vip"),
		arrange = again(PASS, { key = "Vip" }),
	},
	{
		name = "a pass they own",
		action = PASS,
		code = "already_owned",
		before = function(h: Harness)
			h.marketplace:sell("Vip")
			h.marketplace:own(Scene.ATTACKER, "Vip", true)
		end,
		arrange = with({ key = "Vip" }),
	},
	{
		name = "a pass Roblox has not read yet",
		action = PASS,
		code = "not_ready",
		before = function(h: Harness)
			h.marketplace:sell("Vip")
			h.marketplace:holdOwns()
		end,
		arrange = with({ key = "Vip" }),
	},
}

local CHANCE, NO_THANKS = "SecondChanceRequest", "SecondChanceDecline"
local function window(scene: Scene): Scene.Args
	EscapeSteps.open(scene.h, scene.player, scene.session)
	return {}
end

local chances: { Attack } = {
	{
		name = "a Second Chance without a window",
		action = CHANCE,
		code = "no_window",
		before = selling("SecondChance"),
		arrange = with({}),
	},
	{
		name = "a Second Chance taken off sale",
		action = CHANCE,
		code = "coming_soon",
		before = selling("SecondChance"),
		arrange = function(scene: Scene): Scene.Args
			window(scene)
			scene.h.marketplace:withdraw("SecondChance")
			return {}
		end,
	},
	{
		name = "a second prompt of a Second Chance",
		action = CHANCE,
		code = "busy",
		before = selling("SecondChance"),
		arrange = function(scene: Scene): Scene.Args
			window(scene)
			Scene.must(scene, CHANCE)
			return {}
		end,
	},
	{
		name = "saying no to a Second Chance that nobody offered",
		action = NO_THANKS,
		code = "no_window",
		before = selling("SecondChance"),
		arrange = with({}),
	},
	{
		name = "saying no to a Second Chance that is being paid",
		action = NO_THANKS,
		code = "busy",
		before = selling("SecondChance"),
		arrange = function(scene: Scene): Scene.Args
			window(scene)
			Scene.must(scene, CHANCE)
			return {}
		end,
	},
}

-- What the router refuses for the actions that a ready player may always ask for.
local function malformed(action: string, args: Scene.Args): Attack
	return {
		name = `{action} with arguments that make no sense`,
		action = action,
		code = "bad_request",
		arrange = with(args),
	}
end

local plain: { Attack } = {
	malformed("Ping", { coins = 1000 }),
	malformed("CaptureCancel", { userId = Scene.NEIGHBOUR }),
	malformed("CalmCancel", { userId = Scene.NEIGHBOUR }),
	malformed("SprintSet", { on = 3 }),
	malformed("TreadmillDismount", { speed = 1e9 }),
	malformed("PromptClosed", { key = "Vip", isPurchased = true }),
	malformed("PromptClosed", { key = "SpeedX2", isPurchased = false, userId = Scene.NEIGHBOUR }),
	malformed("SetSettings", {}),
	malformed("SetSettings", { coins = 1e9 }),
}

local lists: { { Attack } } =
	{ movesOf("CartTakeOut"), movesOf("CartPark"), repairs, products, passes, chances, plain }

return lists
