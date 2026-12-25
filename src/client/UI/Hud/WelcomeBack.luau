--!strict
-- WelcomeBack: the notice of what the pen made while the player was away, shown as a good toast once per
-- session (H30 of spec 010): to who was away for a while, not to who lost the connection for a moment, and
-- with the most the pen makes alone once it got there. It waits until the cover of the start is gone.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FirstCover = require(ReplicatedFirst.First.FirstCover)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Config = require(ReplicatedStorage.Shared.Config.Economy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)

type ClientContext = ClientContext.ClientContext

local NAME = "WelcomeBack"
local TEXTS = Copy.Hud
local MOST = Config.OfflineCapSeconds
local HOUR = 3600

local WelcomeBack = {}

-- What to say of `absence`, or nil when it is not worth a welcome.
local function textOf(absence: Economy.Absence): string?
	-- Less than a whole coin would read "made 0 coins".
	if absence.seconds < Config.WelcomeSeconds or absence.coins < 1 then
		return nil
	end
	local coins = Format.short(math.floor(absence.coins))
	return if absence.seconds >= MOST
		then string.format(TEXTS.WelcomeBackMost, coins, MOST / HOUR)
		else string.format(TEXTS.WelcomeBack, coins)
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function WelcomeBack.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local economy = ctx.EconomyControls
	local isDone = false
	local function check()
		local absence = economy.absence()
		if isDone or absence == nil then
			return
		end
		isDone = true
		local text = textOf(absence)
		if text then
			local forget = FirstCover.whenGone(function()
				Toast.show(text, "good")
			end)
			trove:Add(function()
				forget()
			end)
		end
	end
	trove:Connect(economy.AbsenceChanged, check)
	-- What arrived before the build waits a moment: App mounts the toast stack after this screen.
	trove:Add(task.defer(check))
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return WelcomeBack
