--!strict
-- Tests for the pieces that only show: Label, ItemSlot and Icon.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ShopConfig = require(ReplicatedStorage.Shared.Config.Shop)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local Assets = require(UI.Assets)

local Primitives = UI.Primitives
local Icon: typeof(require(Primitives.Icon))
local ItemSlot: typeof(require(Primitives.ItemSlot))
local Label: typeof(require(Primitives.Label))
local root: ScreenGui

local function textOf(instance: Instance, name: string): TextLabel
	local label = instance:FindFirstChild(name, true)
	assert(label and label:IsA("TextLabel"), `expected a TextLabel named {name}`)
	return label
end

local function strokeOf(instance: Instance, name: string): UIStroke
	local stroke = instance:FindFirstChild(name, true)
	assert(stroke and stroke:IsA("UIStroke"), `expected a UIStroke named {name}`)
	return stroke
end

beforeEach(function()
	jest.resetModules()
	Icon = require(Primitives.Icon)
	ItemSlot = require(Primitives.ItemSlot)
	Label = require(Primitives.Label)
	root = Stage.mount()
end)

afterEach(function()
	root:Destroy()
end)

describe("Label", function()
	it("writes its text on the label and on its offset copy, without rebuilding", function()
		local label = Label.new(root, { text = "Coins", size = "body" })
		local before = #label.instance:GetDescendants()

		label.setText("1,250")

		expect(textOf(label.instance, "Text").Text).toBe("1,250")
		expect(textOf(label.instance, "TextShadow").Text).toBe("1,250")
		expect(#label.instance:GetDescendants()).toBe(before)
	end)

	it("is never flat: an outline tinted like its offset copy, in every size", function()
		local sizes: { "small" | "body" | "title" } = { "small", "body", "title" }
		for _, size in sizes do
			local label = Label.new(root, { text = "Hi", size = size })
			local front = textOf(label.instance, "Text")
			local outline = front:FindFirstChildOfClass("UIStroke")
			assert(outline, "expected the text to have an outline")

			expect(outline.Thickness).toBeGreaterThan(0)
			expect(textOf(label.instance, "TextShadow").TextColor3).toBe(outline.Color)
		end
	end)

	it("grows with the size it is asked for", function()
		local small = Label.new(root, { text = "Hi", size = "small" })
		local title = Label.new(root, { text = "Hi", size = "title" })

		expect(title.instance.Size.Y.Offset).toBeGreaterThan(small.instance.Size.Y.Offset)
	end)
end)

describe("ItemSlot", function()
	it("shows a quantity and hides it when there is none", function()
		local slot = ItemSlot.new(root, { icon = "Paw", rarity = "Rare" })
		local quantity = textOf(slot.instance, "Quantity")
		expect(quantity.Visible).toBe(false)

		slot.setQuantity(12)
		expect(quantity.Visible).toBe(true)
		expect(quantity.Text).toBe("x12")

		slot.setQuantity(0)
		expect(quantity.Visible).toBe(false)
	end)

	it("marks the selected slot with its selection outline", function()
		local slot = ItemSlot.new(root, { icon = "Paw" })
		local selection = strokeOf(slot.instance, "Selection")
		expect(selection.Enabled).toBe(false)

		slot.setSelected(true)
		expect(selection.Enabled).toBe(true)

		slot.setSelected(false)
		expect(selection.Enabled).toBe(false)
	end)

	it("calls onActivated when the player picks it", function()
		local picks = 0
		local slot = ItemSlot.new(root, {
			icon = "Paw",
			onActivated = function()
				picks += 1
			end,
		})

		slot.activate()

		expect(picks).toBe(1)
	end)

	it("refuses a rarity the Theme does not have", function()
		expect(function()
			ItemSlot.new(root, { icon = "Paw", rarity = "Shiny" })
		end).toThrow("unknown rarity")
	end)
end)

describe("Icon pictures", function()
	it("has a picture of its own for every name but Capture, which no button shows", function()
		local owners: { [string]: string } = {}
		for name, id in Assets.Icons do
			-- Vibration is drawn and waits to be uploaded (spec 013).
			if name ~= "Capture" and not (name == "Vibration" and id == "") then
				expect(string.match(id, "^rbxassetid://%d+$")).toBe(id)
				expect(owners[id]).toBeNil()
				owners[id] = name
			end
		end
	end)

	it("shows no letter for anything the shop sells", function()
		for _, rows in { ShopConfig.Products, ShopConfig.Passes } do
			for _, row in rows do
				local icon = Icon.new(root, { name = row.Icon, size = 48 })

				expect(icon.instance:FindFirstChild("Tile")).toBeNil()
			end
		end
	end)
end)

describe("Icon", function()
	it("has the size it is asked for", function()
		local icon = Icon.new(root, { name = "Coin", size = 48 })

		expect(icon.instance.Size).toBe(UDim2.fromOffset(48, 48))
	end)

	it("draws its image from Assets once the image is uploaded", function()
		assert(Assets.Icons.Coin ~= "", "expected Coin to be uploaded")
		local icon = Icon.new(root, { name = "Coin", size = 48 })
		local image = icon.instance:FindFirstChild("Image")
		assert(image and image:IsA("ImageLabel"), "expected an ImageLabel named Image")

		expect(image.Image).toBe(Assets.Icons.Coin)
		local tile = icon.instance:FindFirstChild("Tile")
		expect(tile == nil or not (tile :: GuiObject).Visible).toBe(true)
	end)

	it("draws a lettered tile while the image is not uploaded", function()
		-- Capture is the one name without an image.
		assert(Assets.Icons.Capture == "", "expected Capture not to be uploaded yet")
		local icon = Icon.new(root, { name = "Capture", size = 48 })
		local tile = icon.instance:FindFirstChild("Tile")
		assert(tile and tile:IsA("Frame"), "expected a Frame named Tile")

		expect(tile.Visible).toBe(true)
		expect(textOf(tile, "Letter").Text).toBe("C")
	end)

	it("refuses a name Assets does not have", function()
		expect(function()
			Icon.new(root, { name = "NoSuchIcon", size = 48 })
		end).toThrow("unknown icon")
	end)
end)
