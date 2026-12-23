--!strict
-- Tests for ChatRoom: Roblox's chat window never covers a button the player could press.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Trove = require(ReplicatedStorage.Packages.Trove)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local PHONE, TABLET, PC = Vector2.new(832, 395), Vector2.new(1050, 727), Vector2.new(1627, 866)
local TOUCHED: { [string]: Vector2 } = { phone = PHONE, tablet = TABLET }
-- More than ChatRoom waits between two looks at the chat.
local LOOK = 0.3
-- More than Roblox takes to leave the chat as it starts it.
local SETTLED = 4
-- How many buttons there are at the left edge.
local ALL = 4
local PLOT_1 = WorldLayout.plot(1).origin
-- Long after Roblox opens the chat of a tablet by itself.
local LATE = 20

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local trove = Trove.new()

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
end)

afterEach(function()
	trove:Clean()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- The buttons of the left edge, at home with a cart, on a layer of `size` for a player on `device`.
local function mountOn(size: Vector2, device: Enum.PreferredInput): Frame
	ClientHarness.setPreferredInput(harness, device)
	harness.ownPosition = Vector3.new(PLOT_1.x, 3, PLOT_1.z)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	local cage = { value = 100, at = 1000, rate = 0 }
	local cart = { index = 1, slots = 2, mode = "parked", cage = cage, cageMax = 100 }
	listener({ values = { plot = 1, cart = cart }, cleared = {} })
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(size.X, size.Y)
	layer.Parent = stage
	task.wait()
	for _, screen in
		{
			require(UI.Hud.PanelButtons).build(layer, ctx),
			require(UI.Hud.ShopButton).build(layer, ctx),
			require(UI.Hud.CartHud).build(layer, ctx),
		}
	do
		trove:Add(function()
			screen.destroy()
		end)
	end
	require(UI.Hud.ChatRoom).follow(layer, ctx, trove)
	return layer
end

local function buttonOf(layer: Instance, name: string): GuiObject
	local found = layer:FindFirstChild(name, true)
	assert(found and found:IsA("GuiObject"), `expected {name}`)
	return found
end

-- Whether `piece` and everything over it up to `layer` is drawn.
local function isShown(layer: Instance, piece: Instance): boolean
	local current: Instance? = piece
	while current and current ~= layer do
		if current:IsA("GuiObject") and not current.Visible then
			return false
		end
		current = current.Parent
	end
	return true
end

-- The buttons of the left edge of a layer of `size`: a phone keeps the index inside More.
local function buttonsOn(size: Vector2): { string }
	return {
		"PenButton",
		"OpenShop",
		"CartButton",
		if size == PHONE then "MoreButton" else "IndexButton",
	}
end

-- How many of the buttons of the left edge are drawn on `layer`.
local function shown(layer: Frame): number
	local count = 0
	for _, name in buttonsOn(Vector2.new(layer.Size.X.Offset, layer.Size.Y.Offset)) do
		count += if isShown(layer, buttonOf(layer, name)) then 1 else 0
	end
	return count
end

-- How far from the top of `layer` its lowest button of the left edge ends.
local function lowestOf(layer: Frame): number
	local lowest = 0
	for _, name in buttonsOn(Vector2.new(layer.Size.X.Offset, layer.Size.Y.Offset)) do
		local button = buttonOf(layer, name)
		local bottom = button.AbsolutePosition.Y + button.AbsoluteSize.Y - layer.AbsolutePosition.Y
		lowest = math.max(lowest, bottom)
	end
	return lowest
end

-- The player opens or closes the chat with its button in Roblox's top bar.
local function setChat(open: boolean)
	harness.chatOpen = open
	ClientHarness.advance(harness, LOOK)
end

describe("ChatRoom on touch", function()
	for name, size in TOUCHED do
		it(`takes the left edge of a {name} away while the chat is open`, function()
			-- As Roblox starts it.
			harness.chatOpen = name == "tablet"
			local layer = mountOn(size, Enum.PreferredInput.Touch)
			ClientHarness.advance(harness, SETTLED)
			local before = shown(layer)

			setChat(true)
			local isAway = Stage.waitFor(function()
				return shown(layer) == 0
			end)
			setChat(false)

			expect(before).toBe(ALL)
			expect(isAway).toBe(true)
			expect(shown(layer)).toBe(ALL)
			local pen = buttonOf(layer, "PenButton")
			expect(Stage.waitFor(function()
				return pen.AbsolutePosition.X - layer.AbsolutePosition.X == 16
			end)).toBe(true)
		end)
	end

	it("keeps the chat at the top, clear of the Sleep bars", function()
		for _, size in { PHONE, TABLET } do
			mountOn(size, Enum.PreferredInput.Touch)
			local place = assert(harness.chatPlace, "expected the chat to have a place")
			local bars = (size.X - require(UI.Hud.HudLayout).stackWidth) / 2

			expect(place.atBottom).toBe(false)
			expect(place.room.X).toBeLessThan(bars)
		end
	end)
end)

describe("ChatRoom when the game starts on touch", function()
	it("closes the chat that Roblox opens over the buttons, when it can", function()
		local layer = mountOn(TABLET, Enum.PreferredInput.Touch)
		-- It shows a while after the HUD, and Roblox takes no orders yet.
		harness.chatReady = false
		setChat(true)
		harness.chatReady = true
		ClientHarness.advance(harness, LOOK)
		local closed = not harness.chatOpen
		-- Seen in Studio: Roblox opens it again a moment later.
		setChat(true)
		local closedAgain = not harness.chatOpen
		ClientHarness.advance(harness, SETTLED)
		setChat(true)

		expect(closed).toBe(true)
		expect(closedAgain).toBe(true)
		expect(harness.chatOpen).toBe(true)
		expect(Stage.waitFor(function()
			return shown(layer) == 0
		end)).toBe(true)
	end)

	it("leaves open the chat a player opens on a tablet long after the start", function()
		mountOn(TABLET, Enum.PreferredInput.Touch)
		ClientHarness.advance(harness, LATE)

		setChat(true)

		expect(harness.chatOpen).toBe(true)
	end)

	it("leaves open the chat a player opens on a phone, where Roblox starts it closed", function()
		mountOn(PHONE, Enum.PreferredInput.Touch)

		setChat(true)

		expect(harness.chatOpen).toBe(true)
	end)
end)

describe("ChatRoom with a keyboard", function()
	it("puts the chat under the buttons and leaves both", function()
		harness.chatOpen = true
		local layer = mountOn(PC, Enum.PreferredInput.KeyboardAndMouse)
		ClientHarness.advance(harness, LOOK)
		local place = assert(harness.chatPlace, "expected the chat to have a place")

		expect(place.atBottom).toBe(true)
		expect(harness.chatOpen).toBe(true)
		expect(shown(layer)).toBe(ALL)
		expect(lowestOf(layer)).toBeLessThanOrEqual(PC.Y - place.room.Y)
	end)

	it("does the same in a window as low as a phone", function()
		harness.chatOpen = true
		local layer = mountOn(PHONE, Enum.PreferredInput.KeyboardAndMouse)
		ClientHarness.advance(harness, LOOK)
		local place = assert(harness.chatPlace, "expected the chat to have a place")

		expect(place.atBottom).toBe(true)
		expect(shown(layer)).toBe(ALL)
		expect(lowestOf(layer)).toBeLessThanOrEqual(PHONE.Y - place.room.Y)
	end)
end)

describe("ChatRoom when the player changes the keyboard for touch", function()
	it("follows the player who starts to touch the screen", function()
		mountOn(TABLET, Enum.PreferredInput.KeyboardAndMouse)
		local before = assert(harness.chatPlace, "expected the chat to have a place").atBottom

		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Touch)

		expect(before).toBe(true)
		expect(assert(harness.chatPlace, "expected a place").atBottom).toBe(false)
	end)

	it("leaves open the chat of the player who starts to touch the screen", function()
		harness.chatOpen = true
		local layer = mountOn(TABLET, Enum.PreferredInput.KeyboardAndMouse)

		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Touch)
		ClientHarness.advance(harness, LOOK)

		expect(harness.chatOpen).toBe(true)
		expect(Stage.waitFor(function()
			return shown(layer) == 0
		end)).toBe(true)
	end)
end)
