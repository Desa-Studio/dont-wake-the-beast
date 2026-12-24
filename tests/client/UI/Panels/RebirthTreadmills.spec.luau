--!strict
-- Tests for the treadmills of RebirthPanel: the one of now and the next one, drawn or as an icon.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local TreadmillModel = require(ReplicatedStorage.Shared.Types.TreadmillModel)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = require(UI.Panels.RebirthPanel).build(stage, ctx)
	ctx.PanelControls.open("Rebirth")
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function pushState(values: { [string]: unknown })
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = {} })
end

local MESH = table.freeze({
	MeshId = "rbxassetid://1",
	TextureId = "rbxassetid://2",
	Size = Vector3.new(4, 4, 8),
	Offset = Vector3.new(0, 2, 0),
})
local MODEL: TreadmillModel.TreadmillModel = table.freeze({
	Name = "Test",
	Body = { MESH },
	Glow = { MESH },
	Moving = {},
	Belt = table.freeze({
		TextureId = "",
		Tile = 2,
		Size = Vector3.new(3, 0.4, 7),
		Center = Vector3.new(0, 1, 0),
	}),
	Accent = Color3.new(1, 1, 1),
	Head = Vector3.new(0, 4, -4),
})

-- The texts of `card`, one of the two of the window.
local function textsOf(card: string): { string }
	return Probe.texts(assert(screen.instance:FindFirstChild(card, true), `expected {card}`))
end

-- What draws the treadmill of `card`: whether its model shows, and whether its icon does.
local function drawn(card: string): (boolean, boolean)
	local face = screen.instance:FindFirstChild(card, true)
	local port = face and face:FindFirstChild("Drawing", true)
	assert(port and port.Parent, `expected the drawing of {card}`)
	local icon = port.Parent:FindFirstChild("Icon")
	assert(icon and icon:IsA("Frame"), `expected the icon of {card}`)
	return port:FindFirstChild("Treadmill") ~= nil, icon.Visible
end

-- Lets a model that has just come settle under its icon.
local function settle()
	harness.frame:Fire(require(UI.ThemeWindows).Rebirth.SettleSeconds + 0.1)
end

-- Builds the window again with `MODEL` for level 2, whose meshes `make` makes and whose pictures
-- `preload` brings.
local function rebuild(make: () -> BasePart, preload: ((ids: { string }) -> boolean)?)
	screen.destroy()
	-- Reason: the context is frozen; the spec gives it the models as Main does.
	local given = table.clone(ctx) :: any
	given.deps = table.clone(given.deps)
	given.deps.treadmillModels = { [2] = MODEL }
	given.deps.createMeshPart = make
	given.deps.preload = preload
	screen = require(UI.Panels.RebirthPanel).build(stage, given)
end

describe("RebirthPanel treadmills", function()
	it("shows the one of now and the next one, with how much faster it trains", function()
		pushState({ speed = 100, coins = 100, rebirths = 1 })

		expect(textsOf("Now")).toEqual({ "Lv 1" })
		expect(table.find(textsOf("Upcoming"), "Lv 2")).never.toBeNil()
		expect(table.find(textsOf("Upcoming"), "x1.5 faster")).never.toBeNil()
	end)

	it("draws the model of a level that has one, and an icon for the rest", function()
		rebuild(function(): BasePart
			return Instance.new("Part")
		end)
		pushState({ speed = 100, coins = 100, rebirths = 1 })
		local early = { drawn("Upcoming") }
		settle()

		-- Its meshes show a moment after it: until then the icon covers it.
		expect(early).toEqual({ true, true })
		expect({ drawn("Now") }).toEqual({ false, true })
		expect({ drawn("Upcoming") }).toEqual({ true, false })
	end)
end)

describe("RebirthPanel treadmills that are not there yet", function()
	it(
		"keeps the icon until the pictures of the treadmill come: without them it is gray",
		function()
			local asked, hasCome = {} :: { string }, false
			rebuild(function(): BasePart
				return Instance.new("Part")
			end, function(ids: { string }): boolean
				asked = ids
				while not hasCome do
					task.wait()
				end
				return true
			end)
			pushState({ speed = 100, coins = 100, rebirths = 1 })
			local before = { drawn("Upcoming") }
			hasCome = true
			task.wait()
			task.wait()
			settle()

			expect(asked).toEqual({ "rbxassetid://2" })
			expect(before).toEqual({ false, true })
			expect({ drawn("Upcoming") }).toEqual({ true, false })
		end
	)
end)

describe("RebirthPanel treadmills and their meshes", function()
	it("asks for all its meshes at once, and draws it when the last one comes", function()
		local asked, hasCome = 0, false
		rebuild(function(): BasePart
			asked += 1
			while not hasCome do
				task.wait()
			end
			return Instance.new("Part")
		end)
		pushState({ speed = 100, coins = 100, rebirths = 1 })
		local together, before = asked, { drawn("Upcoming") }
		hasCome = true
		task.wait()
		task.wait()
		settle()

		expect(together).toBe(2)
		expect(before).toEqual({ false, true })
		expect({ drawn("Upcoming") }).toEqual({ true, false })
	end)

	it("keeps the icon when a mesh does not come", function()
		Probe.muteLog()
		rebuild(function(): BasePart
			error("no such mesh")
		end)
		pushState({ speed = 100, coins = 100, rebirths = 1 })

		expect({ drawn("Upcoming") }).toEqual({ false, true })
	end)
end)
