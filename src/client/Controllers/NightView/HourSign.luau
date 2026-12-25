--!strict
-- HourSign: the sign in the plaza that counts down to the Golden Hour from the day before, and to its end once it is on
-- (spec 012, AS). It is there with the fewest effects too: it is how a player knows when. Who still learns the game has
-- none: there is enough to read.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.GoldenHour)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Board = require(script.Parent.Parent.Parent.UI.World.StandBoard)

type ClientContext = ClientContext.ClientContext

local TEXTS = Copy.GoldenHour
local LOOK = table.freeze({ title = TEXTS.Name, icon = "Sparkles", theme = "yellow" })
-- It looks at the plots, towards the larger z.
local PLACE = CFrame.new(Config.Sign.X, 0, Config.Sign.Y) * CFrame.Angles(0, math.pi, 0)
-- From here on it is told in hours and minutes.
local LONG = 3600

local HourSign = {}

-- What goes with the sign, and the sign while it is there.
local trove: Packages.Trove = Trove.new()
local board: Board.Handle? = nil
local written = ""

local function build(parent: Instance): Board.Handle
	local model: Model = trove:Add(Instance.new("Model"))
	model.Name = "GoldenHourSign"
	local made = Board.new(model, PLACE, LOOK, trove)
	made.call(true)
	model.Parent = parent
	return made
end

-- Takes the sign away.
function HourSign.clear()
	trove:Clean()
	board, written = nil, ""
end

-- Has the sign in `parent` say what is left, or takes it away while there is nothing to wait for.
function HourSign.show(ctx: ClientContext, parent: Instance)
	local phase = ctx.NightControls.hourPhase()
	if phase == nil or ctx.TutorialView.view() ~= nil then
		if board then
			HourSign.clear()
		end
		return
	end
	local shown = board or build(parent)
	board = shown
	local left = ctx.NightControls.toHour()
	local name = if phase == "On" then TEXTS.Ends else TEXTS.Starts
	local change = if left >= LONG then Format.wait(left) else Format.clock(left)
	if name .. change ~= written then
		written = name .. change
		shown.write({ name = name, change = change, costs = {} })
	end
end

return HourSign
