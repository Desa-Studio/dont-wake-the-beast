--!strict
-- PanelControls: which panel of the pen is open, at most one at a time. While one is open the
-- engine's touch controls hide, so the jump button never sits over a panel. A beast waiting for
-- room in a full pen opens the full pen prompt, and the prompt closes when it no longer waits. The
-- number of a panel opens it and closes it, and Back closes whichever is open (decision D103).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext
type PanelName = ClientContext.PanelName
type Signal<T...> = Packages.Signal<T...>

local changed: Signal<PanelName?> = Signal.new()

local PanelControls = {}

PanelControls.name = "PanelControls"

-- Fires with the panel that is open now, or nil when none is.
PanelControls.Changed = changed

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local current: PanelName? = nil
-- The actions of the interface that name no panel.
local NOT_PANELS: { [ClientContext.InterfaceAction]: boolean } =
	{ Back = true, Menu = true, Cart = true, Drink = true }
table.freeze(NOT_PANELS)

local function setTouchControls(on: boolean)
	local set = ctx.deps.setTouchControls
	if set then
		set(on)
	end
end

local function onFullPen(entry: Economy.PenEntry?)
	if entry then
		PanelControls.open("FullPen")
	elseif current == "FullPen" then
		PanelControls.close()
	end
end

-- The panel that `name` opens now. The pen opens as the full pen prompt while a beast waits for room,
-- so the player who closed the prompt can always get back to it.
local function targetOf(name: PanelName): PanelName
	return if name == "Pen" and ctx.EconomyControls.fullPen() then "FullPen" else name
end

-- Answers a key: Back closes the open panel, and a number opens its own or closes it.
local function onKey(action: ClientContext.InterfaceAction)
	if NOT_PANELS[action] then
		if action == "Back" then
			PanelControls.close()
		end
		return
	end
	-- Reason: every other action of the interface is the name of a panel.
	local name = action :: PanelName
	if targetOf(name) == current then
		PanelControls.close()
	else
		PanelControls.open(name)
	end
end

-- Stores dependencies and creates state. Must not yield.
function PanelControls.init(context: ClientContext)
	ctx = context
end

-- Follows the beast that waits for room in a full pen, starting from what already arrived.
function PanelControls.start()
	local economy = ctx.EconomyControls
	connections:Connect(economy.FullPenChanged, onFullPen)
	connections:Connect(ctx.Input.InterfaceBegan, onKey)
	onFullPen(economy.fullPen())
end

-- Opens panel `name`, closing the one that was open.
function PanelControls.open(name: PanelName)
	local target = targetOf(name)
	if target == current then
		return
	end
	if current == nil then
		setTouchControls(false)
		ctx.Input.setBack("Panel", true)
	end
	current = target
	changed:Fire(target)
end

-- Closes the panel that is open, if any, and shows the touch controls again.
function PanelControls.close()
	if current == nil then
		return
	end
	current = nil
	setTouchControls(true)
	ctx.Input.setBack("Panel", false)
	changed:Fire(nil)
end

-- The panel that is open, or nil when none is.
function PanelControls.current(): PanelName?
	return current
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.PanelControlsController = PanelControls

return controller
