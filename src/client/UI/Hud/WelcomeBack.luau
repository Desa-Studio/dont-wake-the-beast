--!strict
-- WelcomeBack: the notice of what the pen made while the player was away, shown as a good toast once per
-- session (H30 of spec 010): to who was away for a while, not to who lost the connection for a moment, and
-- saying so when it is the most the pen makes alone. Before it goes who woke up bigger in the Dream Bed, which is
-- also said while the player is here (P of spec 010). They wait until the cover of the start is gone,
-- and the coins a few seconds more for the passes that Roblox has not said yet whether the player has.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FirstCover = require(ReplicatedFirst.First.FirstCover)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Config = require(ReplicatedStorage.Shared.Config.Economy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local DreamRules = require(ReplicatedStorage.Shared.Rules.DreamRules)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)

type ClientContext = ClientContext.ClientContext

local NAME = "WelcomeBack"
local TEXTS = Copy.Hud

local WelcomeBack = {}

-- What to say of `absence`, or nil when it is not worth a welcome.
local function textOf(absence: Economy.Absence): string?
	-- Less than a whole coin would read "made 0 coins".
	if absence.seconds < Config.WelcomeSeconds or absence.coins < 1 then
		return nil
	end
	local coins = Format.short(math.floor(absence.coins))
	-- With passes still to read there may be more.
	local isMost = absence.isMost and not absence.isPartial
	return string.format(if isMost then TEXTS.WelcomeBackMost else TEXTS.WelcomeBack, coins)
end

-- What to say of `woke`: that it grew is what the player came to see, and what they get with it.
local function wokeText(woke: Economy.Woke): string
	local text = if woke.size == "Large" then Copy.Dreams.WokeBig else Copy.Dreams.Woke
	local now = { species = woke.species, mutation = woke.mutation, size = woke.size }
	local before = EconomyRules.beastRate(DreamRules.before(now))
	return string.format(
		text,
		BeastRegistry.get(woke.species).name,
		Format.perSecond(before),
		Format.perSecond(EconomyRules.beastRate(now))
	)
end

-- Calls `act` once, `seconds` from now, unless `trove` is destroyed before.
local function after(ctx: ClientContext, trove: Packages.Trove, seconds: number, act: () -> ())
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock == nil or frame == nil then
		act()
		return
	end
	local at, waiting = clock() + seconds, trove:Extend()
	waiting:Connect(frame, function()
		if clock() >= at then
			waiting:Clean()
			act()
		end
	end)
end

-- Shows what `write` says once the cover is gone, unless `trove` is destroyed before. It is asked then, as more
-- may be known; nil shows nothing.
local function say(trove: Packages.Trove, write: () -> string?, isWhole: boolean)
	local forget = FirstCover.whenGone(function()
		local text = write()
		if text then
			Toast.show(text, "good", isWhole)
		end
	end)
	trove:Add(function()
		forget()
	end)
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function WelcomeBack.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local economy = ctx.EconomyControls
	-- Whether the player was welcomed, and the last dream they were told of; whether the welcome waits for the
	-- passes that may add to it, and whether it waited enough.
	local isDone, told, isWaiting, isLate = false, 0, false, false
	local function check()
		local woke = economy.woke()
		if woke and woke.number ~= told then
			told = woke.number
			-- The coins that come after it do not push it out.
			say(trove, function()
				return wokeText(woke)
			end, true)
		end
		local absence = economy.absence()
		if isDone or absence == nil then
			return
		elseif absence.isPartial and not isLate then
			if not isWaiting then
				isWaiting = true
				after(ctx, trove, Config.WelcomeWaitSeconds, function()
					isLate = true
					check()
				end)
			end
			return
		end
		isDone = true
		say(trove, function()
			return textOf(economy.absence() or absence)
		end, false)
	end
	-- Both come in one message: each waits for the other to be read.
	local function checkSoon()
		trove:Add(task.defer(check))
	end
	trove:Connect(economy.AbsenceChanged, checkSoon)
	trove:Connect(economy.WokeChanged, checkSoon)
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
