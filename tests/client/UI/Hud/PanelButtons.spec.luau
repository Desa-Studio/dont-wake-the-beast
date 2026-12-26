--!strict
-- Tests for PanelButtons: the shop, the index and the menu, and what the server refuses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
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
	it("opens the shop, the index and the menu", function()
		local opens: { [string]: string } =
			{ OpenShop = "Shop", IndexButton = "Index", MoreButton = "More" }
		for name, panel in opens do
			handlers[name].activate(nil)
			expect(ctx.PanelControls.current()).toBe(panel)
		end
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
local PLACE = require(UI.Theme).Hud.Buttons

-- The buttons on a layer of `size`, by name, and whether each shows.
local function buttonsOn(size: Vector2): { [string]: ImageButton }
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(size.X, size.Y)
	layer.Parent = stage
	task.wait()
	screen.destroy()
	screen = require(UI.Hud.PanelButtons).build(layer, ctx)
	local found = {}
	for _, piece in screen.instance:GetDescendants() do
		if piece:IsA("ImageButton") then
			found[piece.Name] = piece
		end
	end
	return found
end

-- The middle of `button`, which a pulse does not move.
local function middleOf(button: ImageButton): Vector2
	return button.AbsolutePosition + button.AbsoluteSize / 2
end

local function hasMark(button: ImageButton): boolean
	local mark = button:FindFirstChild("Mark")
	return mark ~= nil and mark:IsA("GuiObject") and mark.Visible
end

describe("PanelButtons on each screen", function()
	it("goes in a row of tiles on a phone and in a column on a bigger one", function()
		local phone = buttonsOn(PHONE)
		Stage.still(stage)
		local shop, index, menu = phone.OpenShop, phone.IndexButton, phone.MoreButton
		local tile, small = PLACE.Tile.Size.X, PLACE.Menu.Size.X
		-- The index goes last, where the cart and the treadmill take its place.
		local step = (tile + small) / 2 + PLACE.Gap
		expect(middleOf(shop).Y).toBeCloseTo(middleOf(index).Y, 0)
		expect(middleOf(menu).X - middleOf(shop).X).toBeCloseTo(step, 0)
		expect(middleOf(index).X - middleOf(menu).X).toBeCloseTo(step, 0)

		local tablet = buttonsOn(TABLET)
		Stage.still(stage)
		local top, middle = tablet.OpenShop, tablet.IndexButton
		expect(middleOf(middle).X).toBeCloseTo(middleOf(top).X, 0)
		expect(middleOf(middle).Y - middleOf(top).Y).toBeCloseTo(PLACE.Size.Y + PLACE.Gap, 0)
	end)
end)

describe("The names of PanelButtons", function()
	it("says on each button what it is, the menu too, on every screen", function()
		for _, size in { PHONE, TABLET } do
			buttonsOn(size)
			local names = {}
			for _, name in { "OpenShop", "IndexButton", "MoreButton" } do
				table.insert(names, Probe.buttonText(screen.instance, name))
			end
			expect(names).toEqual({ "Shop", "Index", "Menu" })
		end
	end)
end)

describe("PanelButtons.setMark", function()
	it("lights the menu for what is inside it, and the index for its own", function()
		local PanelButtons = require(UI.Hud.PanelButtons)
		local buttons = buttonsOn(PHONE)
		local before = hasMark(buttons.MoreButton)

		PanelButtons.setMark("Index", true)
		local index = { hasMark(buttons.IndexButton), hasMark(buttons.MoreButton) }
		PanelButtons.setMark("Index", false)
		PanelButtons.setMark("Pen", true)
		local pen = { hasMark(buttons.IndexButton), hasMark(buttons.MoreButton) }
		PanelButtons.setMark("Pen", false)

		expect(before).toBe(false)
		expect(index).toEqual({ true, false })
		expect(pen).toEqual({ false, true })
		expect(hasMark(buttons.MoreButton)).toBe(false)
	end)
end)

describe("PanelButtons of the carts and the biomes", function()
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

describe("PanelButtons of the companion", function()
	it("explains why a beast does not follow", function()
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")

		for _, code in { "no_such_beast", "not_ready" } do
			ctx.CompanionControls.Refused:Fire(code)
		end

		expect(show.mock.calls).toEqual({
			{ "That beast is gone. Try again.", "bad" },
			{ "Still loading. Try again.", "bad" },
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
