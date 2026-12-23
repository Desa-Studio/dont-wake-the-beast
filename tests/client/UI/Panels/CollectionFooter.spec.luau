--!strict
-- Tests for CollectionFooter: its bar.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Trove = require(ReplicatedStorage.Packages.Trove)

local expect = JestGlobals.expect
local it = JestGlobals.it

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local CollectionFooter = require(UI.Panels.CollectionFooter)

it("has an empty bar for a biome without species", function()
	local trove = Trove.new()
	local parent = Instance.new("Frame")
	local footer = CollectionFooter.new(parent, function() end, trove)
	local fill = parent:FindFirstChild("Fill", true)
	assert(fill and fill:IsA("GuiObject"), "expected the fill of the bar")

	footer.update({ caption = "", have = 2, total = 4 })
	local half = fill.Size.X.Scale
	footer.update({ caption = "", have = 0, total = 0 })
	local none = fill.Size.X.Scale
	trove:Destroy()
	parent:Destroy()

	expect({ half = half, none = none }).toEqual({ half = 0.5, none = 0 })
end)
