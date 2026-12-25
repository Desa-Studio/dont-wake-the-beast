--!strict
-- Flash: the soft white flash of a rebirth over the world and under the interface. Some players are
-- sensitive to light: it never gets near a full white, it rises and falls, and two of them never
-- come closer than Config/EffectLooks.Flash.GapSeconds.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

local LOOK = EffectLooks.Flash
local SECONDS = LOOK.RiseSeconds + LOOK.FallSeconds
local NAME = "EffectsFlash"
-- Under the HUD, so that nothing the player reads is washed out.
local ORDER = 1

local Flash = {}

local frame: Frame? = nil
-- Seconds since the last one started, and whether it plays.
local since = math.huge
local isOn = false
-- How much of the whole flash this one is.
local power = 1

-- Makes the flash, hidden, under `guiRoot`; `trove` owns it.
function Flash.mount(guiRoot: Instance, trove: Packages.Trove)
	local gui: ScreenGui = trove:Add(Instance.new("ScreenGui"))
	gui.Name = NAME
	gui.DisplayOrder = ORDER
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None
	local cover = Instance.new("Frame")
	cover.Name = "Cover"
	cover.Size = UDim2.fromScale(1, 1)
	cover.BorderSizePixel = 0
	cover.BackgroundColor3 = LOOK.Color
	cover.BackgroundTransparency = 1
	cover.Visible = false
	cover.Active = false
	cover.Parent = gui
	gui.Parent = guiRoot
	frame = cover
end

-- Flashes, unless the last one is too recent: `share` of the whole, or all of it.
function Flash.play(share: number?)
	if since >= LOOK.GapSeconds then
		since, isOn, power = 0, true, share or 1
	end
end

-- Hides the flash at once. When the next one may come does not change.
function Flash.stop()
	isOn = false
	if frame then
		frame.Visible = false
		frame.BackgroundTransparency = 1
	end
end

-- Moves the flash on by `seconds`.
function Flash.step(seconds: number)
	since += seconds
	local cover = frame
	if cover == nil or not isOn then
		return
	elseif since >= SECONDS then
		Flash.stop()
		return
	end
	local rise, fall = since / LOOK.RiseSeconds, (SECONDS - since) / LOOK.FallSeconds
	cover.BackgroundTransparency = 1 - LOOK.Opacity * power * math.min(rise, fall, 1)
	cover.Visible = true
end

return Flash
