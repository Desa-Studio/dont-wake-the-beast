--!strict
-- Tests for App.screens: the order in which App registers the screens of the interface.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local App: ClientContext.AppInterface = require(StarterPlayer.StarterPlayerScripts.Client.UI.App)

describe("App.screens", function()
	it("registers the economy HUD after the trip HUD and the panels before the toasts", function()
		local expected = {
			"WeightIndicator",
			"CoinsCounter",
			"PanelButtons",
			"WelcomeBack",
			"PenPanel",
			"UpgradesPanel",
			"FullPenPrompt",
			"Toasts",
		}
		-- The names of the registered screens, keeping only those of the list, in their order.
		local found = {}
		for _, screen in App.screens do
			if table.find(expected, screen.name) then
				table.insert(found, screen.name)
			end
		end

		expect(found).toEqual(expected)
	end)

	it("puts the economy counters in the HUD and the pen panels over it", function()
		local layers: { [string]: ClientContext.ScreenLayer } = {}
		for _, screen in App.screens do
			layers[screen.name] = screen.layer
		end

		for _, name in { "CoinsCounter", "PanelButtons", "WelcomeBack" } do
			expect(layers[name]).toBe("hud")
		end
		for _, name in { "PenPanel", "UpgradesPanel", "FullPenPrompt" } do
			expect(layers[name]).toBe("panel")
		end
	end)
end)

describe("App.screens of the progress", function()
	it(
		"registers the progress HUD after the economy HUD and the rebirth panel before the toasts",
		function()
			local expected = {
				"WelcomeBack",
				"SpeedCounter",
				"TreadmillPrompt",
				"EnergyDrinkButton",
				"FullPenPrompt",
				"RebirthPanel",
				"Toasts",
			}
			local found = {}
			for _, screen in App.screens do
				if table.find(expected, screen.name) then
					table.insert(found, screen.name)
				end
			end

			expect(found).toEqual(expected)
		end
	)

	it("puts the progress counters in the HUD and the rebirth panel over it", function()
		local layers: { [string]: ClientContext.ScreenLayer } = {}
		for _, screen in App.screens do
			layers[screen.name] = screen.layer
		end

		for _, name in { "SpeedCounter", "TreadmillPrompt", "EnergyDrinkButton" } do
			expect(layers[name]).toBe("hud")
		end
		expect(layers.RebirthPanel).toBe("panel")
	end)
end)

describe("App.screens of the carts and the biomes", function()
	it(
		"registers the cart HUD after the progress HUD and the biomes panel before the toasts",
		function()
			local expected = {
				"EnergyDrinkButton",
				"CartHud",
				"BarrierHint",
				"Announcement",
				"RebirthPanel",
				"BiomesPanel",
				"Toasts",
			}
			local found = {}
			local layers: { [string]: ClientContext.ScreenLayer } = {}
			for _, screen in App.screens do
				layers[screen.name] = screen.layer
				if table.find(expected, screen.name) then
					table.insert(found, screen.name)
				end
			end

			expect(found).toEqual(expected)
			for _, name in { "CartHud", "BarrierHint", "Announcement" } do
				expect(layers[name]).toBe("hud")
			end
			expect(layers.BiomesPanel).toBe("panel")
		end
	)
end)

describe("App.screens of the shop and the tutorial", function()
	it("registers the Second Chance and the hint in their place", function()
		local names = {}
		local layers: { [string]: ClientContext.ScreenLayer } = {}
		for _, screen in App.screens do
			table.insert(names, screen.name)
			layers[screen.name] = screen.layer
		end
		local at = assert(table.find(names, "Announcement"), "expected the Announcement")
		local panel = assert(table.find(names, "BiomesPanel"), "expected the BiomesPanel")

		expect(table.move(names, at + 1, at + 14, 1, {})).toEqual({
			"LegendaryScene",
			"DeliveryTag",
			"DeliveryScene",
			"RebirthScene",
			"SecondChanceButton",
			"GuardBehind",
			"DangerEdge",
			"DangerOrder",
			"WonderNotice",
			"ZoneName",
			"TutorialHint",
			"GoalLine",
			"InviteOffer",
			"RebirthMeter",
		})
		expect(layers.DangerEdge).toBe("edge")
		expect(names[panel + 1]).toBe("ShopPanel")
		for _, name in { "SecondChanceButton", "TutorialHint" } do
			expect(layers[name]).toBe("hud")
		end
		expect(layers.ShopPanel).toBe("panel")
	end)
end)

describe("App.screens of the collection and the settings", function()
	it("registers the two panels and the menu in their place", function()
		local names = {}
		local layers: { [string]: ClientContext.ScreenLayer } = {}
		for _, screen in App.screens do
			table.insert(names, screen.name)
			layers[screen.name] = screen.layer
		end
		local shop = assert(table.find(names, "ShopPanel"), "expected the ShopPanel")

		expect(table.move(names, shop + 1, shop + 6, 1, {})).toEqual({
			"CollectionPanel",
			"CodesPanel",
			"SettingsPanel",
			"PeddlerPanel",
			"MorePanel",
			"Toasts",
		})
		expect(layers.MorePanel).toBe("panel")
		expect(layers.CollectionPanel).toBe("panel")
		expect(layers.SettingsPanel).toBe("panel")
	end)
end)
