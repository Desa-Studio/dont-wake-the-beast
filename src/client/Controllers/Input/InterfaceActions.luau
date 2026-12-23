--!strict
-- InterfaceActions: the part of Input that makes the actions of the interface, which are the client's
-- own: the server never hears of them. They hang apart from the Player, where Server Authority would
-- take them for the game's. Back is in a context of its own, over everything else and only while there
-- is something to go back from, so its button does nothing in the game.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Input)
local GameActions = require(ReplicatedStorage.Shared.Infra.GameActions)
local InputTypes = require(ReplicatedStorage.Shared.Types.Input)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

local BACK = "Back"

export type Handle = {
	-- Says whether there is a `reason` to go back.
	read setBack: (reason: InputTypes.BackReason, on: boolean) -> (),
}

local InterfaceActions = {}

local function contextOf(spec: Config.Context, trove: Packages.Trove): InputContext
	local context: InputContext = trove:Add(Instance.new("InputContext"))
	context.Name = spec.Name
	context.Priority = spec.Priority
	context.Sink = spec.Sink
	return context
end

-- Builds the actions under `owner`, owned by `trove`; `onPressed` hears each press.
function InterfaceActions.new(
	owner: Instance,
	trove: Packages.Trove,
	onPressed: (action: InputTypes.InterfaceAction) -> ()
): Handle
	local interface = contextOf(Config.InterfaceContext, trove)
	local back = contextOf(Config.BackContext, trove)
	back.Enabled = false
	for _, entry in Config.Interface do
		local action = GameActions.action(entry.Name, entry.Binding)
		trove:Connect(action.Pressed, function()
			onPressed(entry.Name)
		end)
		action.Parent = if entry.Name == BACK then back else interface
	end
	interface.Parent = owner
	back.Parent = owner

	local reasons: { [InputTypes.BackReason]: boolean } = {}
	return table.freeze({
		setBack = function(reason: InputTypes.BackReason, on: boolean)
			reasons[reason] = if on then true else nil
			back.Enabled = next(reasons) ~= nil
		end,
	})
end

return InterfaceActions
