--!strict
-- Tests for what every piece of UI/Primitives keeps: a handle with its instance and destroy,
-- gamepad focus and a touch area on the interactive ones, and nothing left behind.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local Theme = require(UI.Theme)
local LayersTypes = require(UI.Primitives.Layers)

type Handlers = LayersTypes.Handlers

type Piece = { read instance: Instance, read destroy: () -> () }

-- The smallest area a finger hits reliably, in real pixels of the screen.
local REAL_TOUCH = 44

local Primitives = UI.Primitives
local Button: typeof(require(Primitives.Button))
local Icon: typeof(require(Primitives.Icon))
local ItemSlot: typeof(require(Primitives.ItemSlot))
local Label: typeof(require(Primitives.Label))
local ProgressBar: typeof(require(Primitives.ProgressBar))
local Toast: typeof(require(Primitives.Toast))
local Window: typeof(require(Primitives.Window))
local Layers: typeof(require(Primitives.Layers))
local App: ClientContext.AppInterface
local Motion: typeof(require(UI.Motion))
local root: ScreenGui
local frame: Packages.Signal<number>

local function nothing() end

local function newButton(style: Theme.ButtonStyle): Piece
	return Button.new(root, { text = "Go", theme = "green", style = style, onActivated = nothing })
end

-- One of each piece, in the states that own the most: an icon, a selection, a pulse, a toast.
local function buildAll(): { Piece }
	local slot = ItemSlot.new(root, { icon = "Paw", rarity = "Epic" })
	slot.setSelected(true)
	slot.setQuantity(3)
	local window = Window.new(root, { title = "Pen", header = "blue", icon = "Paw" })
	window.open()
	local toasts = Toast.new(root, {})
	Toast.show("Saved", "good")
	return {
		Button.new(root, {
			text = "Go",
			theme = "green",
			style = "Stud",
			icon = "Coin",
			onActivated = nothing,
		}),
		newButton("Glossy"),
		newButton("Chunky"),
		slot,
		window,
		toasts,
		Label.new(root, { text = "Hello", size = "title" }),
		ProgressBar.new(root, { tone = "danger" }),
		Icon.new(root, { name = "Coin", size = 48 }),
	}
end

-- Every piece a player can press: the buttons, the slot and the close button of the window.
local function buildInteractive(): { GuiButton }
	local window = Window.new(root, { title = "Pen", header = "blue" })
	local slot = ItemSlot.new(root, { icon = "Paw" })
	local buttons: { GuiButton } = { slot.instance, window.closeButton.instance }
	local styles: { Theme.ButtonStyle } = { "Stud", "Glossy", "Chunky" }
	for _, style in styles do
		local button = newButton(style).instance
		assert(button:IsA("GuiButton"), "expected Button to be a GuiButton")
		table.insert(buttons, button)
	end
	return buttons
end

-- Whether the engine already destroyed `instance`: only then is its Parent locked.
local function isDestroyed(instance: Instance): boolean
	local accepted = pcall(function()
		instance.Parent = root
	end)
	return not accepted
end

beforeEach(function()
	jest.resetModules()
	Button = require(Primitives.Button)
	Icon = require(Primitives.Icon)
	ItemSlot = require(Primitives.ItemSlot)
	Label = require(Primitives.Label)
	ProgressBar = require(Primitives.ProgressBar)
	Toast = require(Primitives.Toast)
	Window = require(Primitives.Window)
	Layers = require(Primitives.Layers)
	App = require(UI.App)
	Motion = require(UI.Motion)
	root = Stage.mount()
	frame = Signal.new()
	Motion.start(frame)
end)

afterEach(function()
	root:Destroy()
end)

describe("interactive primitives", function()
	it("every interactive primitive is selectable with a gamepad", function()
		for _, button in buildInteractive() do
			expect(button.Selectable).toBe(true)
			-- Its own focus ring, instead of the engine's default rectangle.
			local ring = button.SelectionImageObject
			assert(ring, "no focus ring")
			-- The engine ignores its AnchorPoint: only the corner can center it on the piece.
			local gap = Theme.Sizes.Focus.Gap
			expect(ring.AnchorPoint).toEqual(Vector2.zero)
			expect(ring.Position).toEqual(UDim2.fromOffset(-gap, -gap))
		end
	end)

	it(
		"every interactive primitive keeps 44 real px of touch area at the smallest scale",
		function()
			-- A layer never scales below this, however small the screen.
			local smallest = App.scaleFor(Vector2.new(1, 1))
			expect(App.scaleFor(Vector2.new(705, 338))).toBeGreaterThanOrEqual(smallest)
			local buttons = buildInteractive()
			task.wait()
			for _, button in buttons do
				local limit = button:FindFirstChildOfClass("UISizeConstraint")
				assert(limit, `expected {button.Name} to have a UISizeConstraint`)

				-- The size it is drawn at, and the floor a screen cannot resize it under, in real px.
				expect(button.AbsoluteSize.X * smallest).toBeGreaterThanOrEqual(REAL_TOUCH)
				expect(button.AbsoluteSize.Y * smallest).toBeGreaterThanOrEqual(REAL_TOUCH)
				expect(limit.MinSize.X * smallest).toBeGreaterThanOrEqual(REAL_TOUCH)
				expect(limit.MinSize.Y * smallest).toBeGreaterThanOrEqual(REAL_TOUCH)
			end
		end
	)
end)

describe("interactive primitives wiring and navigation", function()
	it(
		"every interactive primitive wires its engine events to the handlers of its handle",
		function()
			local wire = jest.spyOn(Layers, "wire")
			local button = Button.new(
				root,
				{ text = "Go", theme = "green", style = "Stud", onActivated = nothing }
			)
			local slot = ItemSlot.new(root, { icon = "Paw" })

			local wiredTo: { [Instance]: Handlers } = {}
			for _, call in wire.mock.calls do
				wiredTo[call[1]] = call[3]
			end
			local buttonHandlers = wiredTo[button.instance]
			local slotHandlers = wiredTo[slot.instance]
			assert(
				buttonHandlers and slotHandlers,
				"expected Button and ItemSlot to call Layers.wire"
			)
			-- What a screen or a test calls on the handle is exactly what the engine events call.
			expect(buttonHandlers.activate).toBe(button.activate)
			expect(buttonHandlers.hover).toBe(button.hover)
			expect(buttonHandlers.press).toBe(button.press)
			expect(buttonHandlers.release).toBe(button.release)
			expect(slotHandlers.activate).toBe(slot.activate)
		end
	)

	it("keeps gamepad navigation inside a window", function()
		local window = Window.new(root, { title = "Pen", header = "blue" })

		expect(window.instance.SelectionGroup).toBe(true)
		expect(window.instance.SelectionBehaviorUp).toBe(Enum.SelectionBehavior.Stop)
		expect(window.instance.SelectionBehaviorDown).toBe(Enum.SelectionBehavior.Stop)
		expect(window.instance.SelectionBehaviorLeft).toBe(Enum.SelectionBehavior.Stop)
		expect(window.instance.SelectionBehaviorRight).toBe(Enum.SelectionBehavior.Stop)
		-- The focus that enters a window lands on its content before its close button.
		expect(window.closeButton.instance.SelectionOrder).toBeGreaterThan(0)
	end)
end)

describe("cleanup", function()
	it("destroy leaves no connection and no instance behind", function()
		local pieces = buildAll()
		local rings: { GuiObject } = {}
		for _, descendant in root:GetDescendants() do
			if descendant:IsA("GuiButton") and descendant.SelectionImageObject then
				table.insert(rings, descendant.SelectionImageObject)
			end
		end
		-- The pieces that spin and pulse registered in Motion, and none connected to the frame.
		expect(Motion.activeCount()).toBeGreaterThan(0)
		expect(#rings).toBeGreaterThan(0)

		for _, piece in pieces do
			piece.destroy()
		end

		expect(#root:GetChildren()).toBe(0)
		for _, piece in pieces do
			expect(isDestroyed(piece.instance)).toBe(true)
		end
		-- The focus rings live outside the tree: nothing would take them down with the piece.
		for _, ring in rings do
			expect(isDestroyed(ring)).toBe(true)
		end
		expect(Motion.activeCount()).toBe(0)
		expect(#frame:GetConnections()).toBe(1)
		-- A frame after the cleanup has nothing to move and nothing to fail on.
		frame:Fire(1 / 60)
	end)

	it("drops a pending toast when its stack is destroyed", function()
		local toasts = Toast.new(root, {})
		Toast.show("Saved", "good")

		toasts.destroy()
		-- With the stack gone, a toast has nowhere to show and must not fail.
		Toast.show("Late", "info")
		task.wait()

		expect(#root:GetChildren()).toBe(0)
	end)
end)
