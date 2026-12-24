--!strict
-- Probe: how the specs of the panels read what a screen shows and press what it offers, without
-- input. The pieces are driven through the handlers they hand to Layers.wire, as the engine does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)

local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local LayersTypes = require(UI.Primitives.Layers)

export type Handlers = LayersTypes.Handlers

-- Every handler wired since `Probe.watch`, with the button it belongs to.
export type Watch = { calls: { { any } } }

local Probe = {}

-- Starts catching the handlers of every piece wired from now on. Call it after
-- `jest.resetModules()`, before the screen is built.
function Probe.watch(): Watch
	local wire = jest.spyOn(require(UI.Primitives.Layers), "wire")
	return { calls = wire.mock.calls }
end

-- The handlers of the live piece named `name` under `root`; throws when there is none.
function Probe.handlers(watch: Watch, root: Instance, name: string): Handlers
	local found: Handlers? = nil
	for _, call in watch.calls do
		local button: Instance = call[1]
		if button.Name == name and button:IsDescendantOf(root) then
			found = call[3]
		end
	end
	return assert(found, `expected a piece named {name}`)
end

-- Whether `object` and everything between it and `root` is visible.
local function isShown(object: Instance, root: Instance): boolean
	local current: Instance? = object
	while current and current ~= root do
		if current:IsA("GuiObject") and not current.Visible then
			return false
		end
		current = current.Parent
	end
	return true
end

-- The text of every visible label under `root`, without the offset copies.
function Probe.texts(root: Instance): { string }
	local texts = {}
	for _, descendant in root:GetDescendants() do
		if
			descendant:IsA("TextLabel")
			and not string.find(descendant.Name, "Shadow$")
			and isShown(descendant, root)
		then
			table.insert(texts, descendant.Text)
		end
	end
	return texts
end

-- Whether a visible label under `root` shows `text`.
function Probe.shows(root: Instance, text: string): boolean
	return table.find(Probe.texts(root), text) ~= nil
end

-- The label of the button named `name` under `root`.
function Probe.buttonText(root: Instance, name: string): string
	local button = root:FindFirstChild(name, true)
	local text = button and button:FindFirstChild("Text", true)
	assert(text and text:IsA("TextLabel"), `expected a button named {name}`)
	return text.Text
end

-- Whether the button named `name` under `root` can be pressed. One of a list takes the focus even when
-- it is off, so `Selectable` does not tell.
function Probe.isEnabled(root: Instance, name: string): boolean
	local button = root:FindFirstChild(name, true)
	assert(button and button:IsA("GuiButton"), `expected a button named {name}`)
	return not require(UI.Motion.Buttons).isOff(button)
end

-- The visible texts of `column` drawn, whole or in part, above or below it: a text that is there
-- but that no player can read, or a button that no player can press.
function Probe.outside(column: Instance): { string }
	assert(column:IsA("GuiObject"), "expected a piece of the interface")
	local top, bottom = column.AbsolutePosition.Y, column.AbsolutePosition.Y + column.AbsoluteSize.Y
	local found, texts = {}, 0
	for _, piece in column:GetDescendants() do
		if piece:IsA("TextLabel") and piece.Text ~= "" and isShown(piece, column) then
			texts += 1
			local from = piece.AbsolutePosition.Y
			if from < top or from + piece.AbsoluteSize.Y > bottom then
				table.insert(found, piece.Text)
			end
		end
	end
	assert(texts > 0, "expected the column to hold texts")
	return found
end

-- Has the server keep its answer to `action` until the function it returns is called: a refusal with
-- `code`.
function Probe.holdAnswer(harness: ClientHarness.Harness, action: string, code: string): () -> ()
	local released = false
	harness.answers[action] = function()
		while not released do
			task.wait()
		end
		return { ok = false, code = code }
	end
	return function()
		released = true
		-- One frame for the answer, and one for who hears of it.
		task.wait()
		task.wait()
	end
end

-- Returns what says whether `piece` has moved since: one that shakes goes through its own place, so
-- where it is at one moment does not tell.
function Probe.motionOf(piece: GuiObject): () -> boolean
	local hasMoved = false
	piece:GetPropertyChangedSignal("Position"):Connect(function()
		hasMoved = true
	end)
	return function(): boolean
		return hasMoved
	end
end

-- Keeps the warnings about a state of the wrong shape, which the spec sends on purpose, out of the log.
function Probe.muteLog()
	jest.spyOn(require(ReplicatedStorage.Shared.Infra.Log), "warn")
		.mockImplementation(function() end)
end

return Probe
