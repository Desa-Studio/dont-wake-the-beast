--!strict
-- Main: the only LocalScript of ReplicatedFirst. It covers the screen as soon as the client has anything of the game,
-- and only then takes Roblox's own loading screen away.
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

-- This may run before what is beside it has come.
local PIECES = { "CoverLook", "FirstCover", "MoonBall", "Shapes", "SleepingBeast", "Tips" }
for _, name in PIECES do
	script.Parent:WaitForChild(name)
end
local CoverLook = require(script.Parent.CoverLook)
local FirstCover = require(script.Parent.FirstCover)
local Tips = require(script.Parent.Tips)

-- Over every layer of UI/App.
local ORDER = 50

local gui = Instance.new("ScreenGui")
gui.Name = "FirstCover"
gui.DisplayOrder = ORDER
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ClipToDeviceSafeArea = false
-- Before the drawing: its time starts when it can be seen.
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- Two ways to wait for the font of the words, and the first one to end counts: in a busy start either may take
-- seconds.
local hasFont = false
local function await(load: () -> ())
	task.spawn(function()
		pcall(load)
		hasFont = true
	end)
end
await(function()
	local look, text = CoverLook.Cover, Instance.new("GetTextBoundsParams")
	text.Text, text.Font, text.Size = look.Hush, look.Font, look.Text
	TextService:GetTextBoundsAsync(text)
end)
await(function()
	local text = Instance.new("TextLabel")
	text.Text, text.FontFace = CoverLook.Cover.Hush, CoverLook.Cover.Font
	ContentProvider:PreloadAsync({ text })
end)

FirstCover.show(gui, {
	clock = os.clock,
	frame = RunService.PreRender,
	isStill = function()
		return GuiService.ReducedMotionEnabled
	end,
	isLoaded = function()
		return game:IsLoaded()
	end,
	hasFont = function()
		return hasFont
	end,
	tip = function()
		return Tips.of(Players.LocalPlayer.LocaleId, math.random())
	end,
	onGone = function()
		gui:Destroy()
	end,
})
ReplicatedFirst:RemoveDefaultLoadingScreen()
