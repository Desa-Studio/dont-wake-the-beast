--!strict
-- Stage: what the shortcuts of DevTools look like: a pedestal on the plaza that World builds, with
-- a prompt per shortcut, and a board above it. It knows nothing of what each shortcut does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.DevTools)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Result = require(ReplicatedStorage.Shared.Types.Result)

-- One prompt of the stage: what it says, the key and the gamepad button it answers to, if it has one,
-- and what it does for whoever holds it.
export type Prompt = {
	read text: string,
	read keyboard: Enum.KeyCode,
	read gamepad: Enum.KeyCode?,
	read use: (player: Player) -> Result.Result<unknown>,
}

export type Stage = {
	-- Adds a prompt to the pedestal and returns what changes its text.
	read addPrompt: (prompt: Prompt) -> (text: string) -> (),
	read setBoard: (text: string) -> (),
}

local SCOPE = "DevTools"
local STAGE_NAME = "DevTrial"
local PEDESTAL_SIZE = Vector3.new(3, 4, 3)
local PEDESTAL_POSITION = Vector3.new(0, 2.5, -10)
local PEDESTAL_COLOR = Color3.fromRGB(255, 196, 61)
local BOARD_SIZE = UDim2.fromScale(14, 5)
local BOARD_OFFSET = Vector3.new(0, 6, 0)
local BOARD_COLOR = Color3.fromRGB(24, 26, 32)
local BOARD_TRANSPARENCY = 0.25
local BOARD_TEXT_COLOR = Color3.fromRGB(255, 255, 255)
-- Long enough that walking past the pedestal adds nothing, short enough for a thumb.
local PROMPT_HOLD_SECONDS = 0.5
local PROMPT_DISTANCE = 14

local Stage = {}

-- The board above `pedestal`, readable from anywhere on the stage.
local function buildBoard(pedestal: Part): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Board"
	gui.Size = BOARD_SIZE
	gui.StudsOffset = BOARD_OFFSET
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = BOARD_COLOR
	label.BackgroundTransparency = BOARD_TRANSPARENCY
	label.TextColor3 = BOARD_TEXT_COLOR
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = pedestal
	return label
end

-- A prompt on `pedestal` that answers to the keys of `spec` and calls `spec.use` with whoever
-- holds it.
local function buildPrompt(
	pedestal: Part,
	spec: Prompt,
	connections: Packages.Trove
): (text: string) -> ()
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = spec.text
	prompt.ObjectText = Config.PromptObjectText
	prompt.KeyboardKeyCode = spec.keyboard
	-- Without one it says so: a prompt left alone answers to ButtonX, which captures.
	prompt.GamepadKeyCode = spec.gamepad or Enum.KeyCode.None
	prompt.HoldDuration = PROMPT_HOLD_SECONDS
	prompt.MaxActivationDistance = PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.Parent = pedestal
	connections:Add(prompt.Triggered:Connect(function(player: Player)
		local text = prompt.ActionText
		local result = spec.use(player)
		Log.info(SCOPE, `{player.Name} used "{text}": {if result.ok then "done" else result.code}`)
	end))
	return function(text: string)
		prompt.ActionText = text
	end
end

local function buildPedestal(): Part
	local pedestal = Instance.new("Part")
	pedestal.Name = "Pedestal"
	pedestal.Anchored = true
	pedestal.Size = PEDESTAL_SIZE
	pedestal.Position = PEDESTAL_POSITION
	pedestal.Material = Enum.Material.Neon
	pedestal.Color = PEDESTAL_COLOR
	return pedestal
end

-- Builds the stage under `parent`, with no prompt and an empty board. `connections` owns the stage
-- and every connection of its prompts.
function Stage.build(parent: Instance, connections: Packages.Trove): Stage
	local model = Instance.new("Model")
	model.Name = STAGE_NAME
	local pedestal = buildPedestal()
	local board = buildBoard(pedestal)
	pedestal.Parent = model
	model.Parent = parent
	connections:Add(model)
	return {
		addPrompt = function(prompt: Prompt): (text: string) -> ()
			return buildPrompt(pedestal, prompt, connections)
		end,
		setBoard = function(text: string)
			board.Text = text
		end,
	}
end

return Stage
