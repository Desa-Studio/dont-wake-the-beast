--!strict
-- CollectionStage: the collection panel mounted alone over a running harness, for its specs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Probe = require(script.Parent.Probe)
local Stage = require(script.Parent.Parent.Stage)

local Panels = StarterPlayer.StarterPlayerScripts.Client.UI.Panels
local MEADOW = { "meadow_common", "meadow_uncommon", "meadow_rare", "meadow_epic" }
table.freeze(MEADOW)

export type Mounted = {
	read harness: ClientHarness.Harness,
	read ctx: ClientContext.ClientContext,
	read stage: ScreenGui,
	read screen: ClientContext.ScreenHandle,
	read watch: Probe.Watch,
}

local CollectionStage = {}

-- Builds the panel over `harness` and opens it.
function CollectionStage.mount(harness: ClientHarness.Harness): Mounted
	local ctx = ClientHarness.boot(harness)
	local stage = Stage.mount()
	local watch = Probe.watch()
	local screen = require(Panels.CollectionPanel).build(stage, ctx)
	ctx.PanelControls.open("Index")
	task.wait()
	return { harness = harness, ctx = ctx, stage = stage, screen = screen, watch = watch }
end

function CollectionStage.destroy(mounted: Mounted)
	mounted.screen.destroy()
	mounted.stage:Destroy()
	ClientHarness.destroy(mounted.harness)
end

-- Sends a collection with the first `count` species of Meadow, each in `form`, and `claimed` biomes.
function CollectionStage.push(
	mounted: Mounted,
	count: number,
	claimed: { [string]: boolean }?,
	form: string?
)
	local obtained = {}
	for index = 1, count do
		obtained[MEADOW[index]] = { [form or "Normal"] = true }
	end
	local listener = assert(mounted.harness.stateListener, "expected ClientState to be listening")
	local collection = { obtained = obtained, claimed = claimed or {} }
	listener({ values = { collection = collection }, cleared = {} })
end

-- The piece named `name` in `parent`, or in the panel.
function CollectionStage.find(mounted: Mounted, name: string, parent: Instance?): GuiObject
	local found = (parent or mounted.screen.instance):FindFirstChild(name, true)
	assert(found and found:IsA("GuiObject"), `expected a piece named {name}`)
	return found
end

function CollectionStage.drawingOf(mounted: Mounted, species: string): ViewportFrame
	local view =
		CollectionStage.find(mounted, "Drawing", CollectionStage.find(mounted, `{species}Card`))
	assert(view:IsA("ViewportFrame"), "expected a drawing")
	return view
end

-- How many drawings of beasts the panel holds.
function CollectionStage.drawings(mounted: Mounted): number
	local count = 0
	for _, piece in mounted.screen.instance:GetDescendants() do
		count += if piece:IsA("ViewportFrame") and piece.Name == "Drawing" then 1 else 0
	end
	return count
end

function CollectionStage.press(mounted: Mounted, name: string)
	Probe.handlers(mounted.watch, mounted.screen.instance, name).activate(nil)
end

return CollectionStage
