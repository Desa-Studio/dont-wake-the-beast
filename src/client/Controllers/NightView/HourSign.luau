--!strict
-- HourSign: the sign in the plaza that counts down to the Golden Hour from the day before, and to its end once it is on
-- (spec 012, AS). It is there with the fewest effects too: it is how a player knows when. Who still learns the game has
-- none: there is enough to read.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.GoldenHour)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Looks = require(ReplicatedStorage.Shared.Config.GoldenHourLooks)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local HourWhen = require(script.Parent.Parent.Parent.UI.HourWhen)
local Board = require(script.Parent.Parent.Parent.UI.World.StandBoard)
local Veil = require(script.Parent.Parent.Parent.UI.World.Veil)

type ClientContext = ClientContext.ClientContext

local TEXTS = Copy.GoldenHour
local LOOK = table.freeze({ title = TEXTS.Name, icon = "Sparkles", theme = "yellow" })
-- It looks at the plots, towards the larger z.
local PLACE = CFrame.new(Config.Sign.X, 0, Config.Sign.Y) * CFrame.Angles(0, math.pi, 0)
-- What it brings, on a chip.
local BRINGS: { Board.Cost } = {
	table.freeze({
		icon = "Sparkles",
		text = string.format(TEXTS.Brings, Config.Factor),
		met = true,
		isWide = true,
	}),
}
table.freeze(BRINGS)
-- From here on it is told in hours and minutes, under the day and the hour it begins at.
local LONG = 3600

local HourSign = {}

-- What goes with the sign, and the sign while it is there.
local trove: Packages.Trove = Trove.new()
local board: Board.Handle? = nil
local unveil: ((eye: Vector3?, camera: Vector3?, seconds: number) -> ())? = nil
local written = ""

-- Makes the sign `model` `scale` times as large, from its foot. The engine does the same with what is written on it
-- and with its icon, but not with how far away the first is drawn.
local function enlarge(model: Model, scale: number)
	model.WorldPivot = PLACE
	model:ScaleTo(scale)
	for _, item in model:GetDescendants() do
		if item:IsA("SurfaceGui") then
			item.MaxDistance *= scale
		end
	end
end

local function build(parent: Instance): Board.Handle
	local model: Model = trove:Add(Instance.new("Model"))
	model.Name = "GoldenHourSign"
	local made = Board.new(model, PLACE, LOOK, trove)
	made.call(true)
	enlarge(model, Looks.SignScale)
	model.Parent = parent
	unveil = Veil.ofBoard(made, PLACE, Looks.SignScale)
	return made
end

-- Takes the sign away.
function HourSign.clear()
	trove:Clean()
	board, unveil, written = nil, nil, ""
end

-- Lets the player be seen through the sign, if it is there.
function HourSign.step(ctx: ClientContext, seconds: number)
	if unveil then
		local eye, camera = Veil.sight(ctx)
		unveil(eye, camera, seconds)
	end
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
	if phase == "Soon" and left >= LONG then
		name = HourWhen.sign((GoldenHourRules.spanOf(ctx.NightControls.now())))
	end
	local change = if left >= LONG then Format.wait(left) else Format.clock(left)
	if name .. change ~= written then
		written = name .. change
		shown.write({ name = name, change = change, costs = BRINGS })
	end
end

return HourSign
