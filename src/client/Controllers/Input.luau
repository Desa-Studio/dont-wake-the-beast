--!strict
-- Input: turns touch, keyboard and gamepad into game actions.
-- Skeleton: only the lifecycle so far; R001-T014 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type ClientContext = Context.ClientContext

local Input = {}

Input.name = "Input"

-- Stores dependencies and creates state. Must not yield.
function Input.init(_ctx: ClientContext) end

-- Connects events and starts loops.
function Input.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: Context.InputController = Input

return controller
