--!strict
-- WelcomeBack: the notice of what the pen made while the player was away, shown as a good toast
-- once per session, the first time the server says the pen made a whole coin or more.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)

type ClientContext = ClientContext.ClientContext

local NAME = "WelcomeBack"

local WelcomeBack = {}

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function WelcomeBack.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local economy = ctx.EconomyControls
	local shown = false
	local function check(earned: number)
		-- Less than a whole coin would read "made 0 coins": not worth a welcome.
		if shown or earned < 1 then
			return
		end
		shown = true
		Toast.show(string.format(Copy.Hud.WelcomeBack, Format.thousands(earned)), "good")
	end
	trove:Connect(economy.OfflineEarnedChanged, check)
	-- What arrived before the build waits a moment: App mounts the toast stack after this screen.
	trove:Add(task.defer(function()
		check(economy.offlineEarned())
	end))
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return WelcomeBack
