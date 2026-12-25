--!strict
-- Tests for CollectionBurst: its sparks wait small and in the middle. The engine draws what has just been shown once
-- where it was before: made as large as their holder, they flashed as a white square over the film of a delivery.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Trove = require(ReplicatedStorage.Packages.Trove)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local BURST = require(UI.Theme).Collection.Burst
local CollectionBurst = require(UI.Panels.CollectionBurst)

describe("CollectionBurst", function()
	it("keeps its sparks small and in the middle until they fly", function()
		local trove, holder = Trove.new(), Instance.new("Frame")
		trove:Add(holder)
		CollectionBurst.new(holder, trove)

		local sparks = assert(holder:FindFirstChild("Burst"), "expected the sparks"):GetChildren()
		expect(#sparks).toBe(BURST.Count)
		for _, spark in sparks do
			local frame = spark :: Frame
			expect(frame.Size).toEqual(UDim2.fromOffset(BURST.Size, BURST.Size))
			expect(frame.Position).toEqual(UDim2.fromScale(0.5, 0.5))
		end
		trove:Destroy()
	end)
end)
