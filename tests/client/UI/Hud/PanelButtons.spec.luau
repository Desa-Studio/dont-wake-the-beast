--!strict
-- Tests for PanelButtons: the HUD buttons that open the pen and the upgrades panels.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local LayersTypes = require(UI.Primitives.Layers)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
-- The handlers of each button of the screen, by name, caught on their way to Layers.wire.
local handlers: { [string]: LayersTypes.Handlers }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	local wire = jest.spyOn(require(UI.Primitives.Layers), "wire")
	screen = require(UI.Hud.PanelButtons).build(stage, ctx)
	handlers = {}
	for _, call in wire.mock.calls do
		handlers[call[1].Name] = call[3]
	end
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

describe("PanelButtons", function()
	it("Pen opens the pen panel and Upgrades the upgrades panel", function()
		handlers.PenButton.activate(nil)
		expect(ctx.PanelControls.current()).toBe("Pen")

		handlers.UpgradesButton.activate(nil)
		expect(ctx.PanelControls.current()).toBe("Upgrades")
	end)

	it("shows each refusal of a sale or a purchase as a bad toast", function()
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		harness.answers.BuyUpgrade = function()
			return Result.fail("no_coins")
		end
		harness.answers.ResolveFullPen = function()
			return Result.fail("still_full")
		end

		ctx.EconomyControls.buy("Pen")
		ctx.EconomyControls.resolveFullPen(1, { species = "meadow_common" })

		expect(show.mock.calls).toEqual({
			{ "Not enough coins!", "bad" },
			{ "Still no room. Sell the new beast instead.", "bad" },
		})
	end)
end)

describe("PanelButtons of the progress", function()
	it("opens the rebirth panel", function()
		handlers.RebirthButton.activate(nil)

		expect(ctx.PanelControls.current()).toBe("Rebirth")
	end)

	it("explains a refused rebirth and a beast that is gone", function()
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		local codes = { "needs_speed", "needs_coins", "carrying", "training", "max_rebirths" }
		local served = 0
		harness.answers.Rebirth = function()
			served += 1
			return Result.fail(codes[served])
		end
		harness.answers.ResolveFullPen = function()
			return Result.fail("nothing_waiting")
		end

		for _ in codes do
			ctx.ProgressControls.rebirth()
		end
		ctx.EconomyControls.resolveFullPen(0, { species = "meadow_common" })

		expect(show.mock.calls).toEqual({
			{ "Train more Speed first.", "bad" },
			{ "Not enough coins!", "bad" },
			{ "Drop off your beast first.", "bad" },
			{ "Step off the treadmill first.", "bad" },
			{ "Max rebirths reached!", "bad" },
			{ "That beast is gone.", "bad" },
		})
	end)
end)

local PHONE, TABLET = Vector2.new(832, 395), Vector2.new(1050, 727)

-- The buttons on a layer of `size`, by name, and whether each shows.
local function buttonsOn(size: Vector2): { [string]: ImageButton }
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(size.X, size.Y)
	layer.Parent = stage
	task.wait()
	screen.destroy()
	screen = require(UI.Hud.PanelButtons).build(layer, ctx)
	local found = {}
	for _, piece in screen.instance:GetChildren() do
		if piece:IsA("ImageButton") then
			found[piece.Name] = piece
		end
	end
	return found
end

-- The names of `buttons` that show, in the order in which a player reads them.
local function shownOf(buttons: { [string]: ImageButton }): { string }
	local names = {}
	for name, button in buttons do
		if button.Visible then
			table.insert(names, name)
		end
	end
	table.sort(names, function(one, other)
		local a, b = buttons[one].AbsolutePosition, buttons[other].AbsolutePosition
		return if a.Y == b.Y then a.X < b.X else a.Y < b.Y
	end)
	return names
end

local function hasMark(button: ImageButton): boolean
	local mark = button:FindFirstChild("Mark")
	return mark ~= nil and mark:IsA("GuiObject") and mark.Visible
end

describe("PanelButtons and More", function()
	it("keeps Pen, Upgrades and Rebirth outside on a phone", function()
		local buttons = buttonsOn(PHONE)

		expect(shownOf(buttons)).toEqual({
			"PenButton",
			"UpgradesButton",
			"RebirthButton",
			"MoreButton",
		})
		-- Two by two, 10 px apart, from the corner.
		local more = buttons.MoreButton
		local corner = more.AbsolutePosition + more.AbsoluteSize - stage.AbsolutePosition
		expect(corner).toEqual(Vector2.new(16 + 80 + 10 + 80, 16 + 72 + 10 + 72))
	end)

	it("folds Biomes, Index and Settings behind More on a phone", function()
		local buttons = buttonsOn(PHONE)

		expect(buttons.BiomesButton.Visible).toBe(false)
		expect(buttons.IndexButton.Visible).toBe(false)
		handlers.MoreButton.activate(nil)
		expect(ctx.PanelControls.current()).toBe("More")
	end)

	it("shows no More on a tablet", function()
		expect(shownOf(buttonsOn(TABLET))).toEqual({
			"PenButton",
			"UpgradesButton",
			"RebirthButton",
			"BiomesButton",
			"IndexButton",
		})
	end)
end)

describe("PanelButtons.setMark", function()
	it("lights a mark on More when something inside has one", function()
		local PanelButtons = require(UI.Hud.PanelButtons)
		local buttons = buttonsOn(PHONE)
		local before = hasMark(buttons.MoreButton)

		PanelButtons.setMark("Index", true)
		local lit = hasMark(buttons.MoreButton) and hasMark(buttons.IndexButton)
		PanelButtons.setMark("Pen", true)
		PanelButtons.setMark("Index", false)

		expect(before).toBe(false)
		expect(lit).toBe(true)
		expect(hasMark(buttons.MoreButton)).toBe(false)
		expect(hasMark(buttons.PenButton)).toBe(true)
	end)
end)

describe("PanelButtons of the carts and the biomes", function()
	it("opens the biomes panel", function()
		handlers.BiomesButton.activate(nil)

		expect(ctx.PanelControls.current()).toBe("Biomes")
	end)

	it("explains each refusal of the cart", function()
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		local codes = { "no_cart", "broken", "not_broken", "too_far", "carrying", "no_coins" }
		local served = 0
		harness.answers.CartTakeOut = function()
			served += 1
			return Result.fail(codes[served])
		end

		for _ in codes do
			ctx.CartControls.takeOut()
			-- Past the lock an answer leaves on the requests of the cart.
			harness.clock:advance(1)
		end

		expect(show.mock.calls).toEqual({
			{ "You don't have a cart yet.", "bad" },
			{ "Your cart is broken.", "bad" },
			{ "Your cart is fine.", "bad" },
			{ "Go to your plot first.", "bad" },
			{ "Drop off your beast first.", "bad" },
			{ "Not enough coins!", "bad" },
		})
	end)
end)

describe("PanelButtons of a biome on sale", function()
	it("explains each refusal of a biome", function()
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")

		for _, code in { "already_open", "needs_previous", "not_available", "no_coins" } do
			ctx.BiomeControls.Refused:Fire(code)
		end

		expect(show.mock.calls).toEqual({
			{ "Already open!", "bad" },
			{ "Unlock the biome before it first.", "bad" },
			{ "Coming soon!", "bad" },
			{ "Not enough coins!", "bad" },
		})
	end)

	it("always says something when a biome is refused, whatever the code", function()
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")

		ctx.BiomeControls.Refused:Fire("server_error")

		expect(show.mock.calls).toEqual({ { "Something went wrong. Try again.", "bad" } })
	end)

	it("tells the player where to go after buying a biome", function()
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")

		ctx.BiomeControls.Bought:Fire("Swamp")

		expect(show.mock.calls).toEqual({ { "Swamp is open! Walk right in!", "good" } })
	end)
end)
