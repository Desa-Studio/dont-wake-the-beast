--!strict
-- SettingsButton: opens the settings from the HUD: an icon alone, under the shop button. On a phone it
-- does not show: the settings are inside More (decision D103).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Button = require(script.Parent.Parent.Primitives.Button)
local KeyHint = require(script.Parent.Parent.Primitives.KeyHint)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local ChatRoom = require(script.Parent.ChatRoom)
local HudLayout = require(script.Parent.HudLayout)
local ShopButton = require(script.Parent.ShopButton)

local NAME = "SettingsButton"
local PANEL: ClientContext.PanelName = "Settings"
local PLACE = Theme.More

local SettingsButton = {}

-- Builds the screen under `parent`, the root of the HUD layer, and returns its handle.
function SettingsButton.build(
	parent: Instance,
	ctx: ClientContext.ClientContext
): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local button = Button.new(root, {
		text = "",
		theme = "green",
		style = "Stud",
		icon = "Settings",
		onActivated = function()
			ctx.PanelControls.open(PANEL)
		end,
	})
	Layers.own(trove, button)
	button.instance.Name = "OpenSettings"
	button.setTile(true, PLACE.Settings)
	Layers.own(trove, KeyHint.new(button.instance, ctx, PANEL))
	HudLayout.follow(parent, trove, function(compact: boolean)
		root.Visible = not compact
		ShopButton.under(root, parent, PLACE.SettingsRow, PLACE.Settings.Size)
	end)
	root.Parent = ChatRoom.holder(parent, trove)
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return SettingsButton
