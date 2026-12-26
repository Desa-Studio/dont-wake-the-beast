--!strict
-- PeddlerView: the night peddler in the plaza (spec 009, K): he walks in from the woods as the night falls, stops, sells and
-- walks back before the next one. His post is there as long as he comes at all, and says how long he stays or when he is back. While he
-- sells there is a circle on the ground: the window opens for who stops in it and closes when they leave, as the
-- stands of the plot do (Rules/StandRules), but also with the cart out, and who carries a beast is told to drop it
-- off first; never for who still learns the game. For who wants less motion or few
-- effects he does not walk or sway: he is in his place while he sells. Only this client has all of it, and nothing
-- bumps into it: what of him covers the player is seen through (Veil).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Config = require(ReplicatedStorage.Shared.Config.Peddler)
local Looks = require(ReplicatedStorage.Shared.Config.PeddlerLooks)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Peddler = require(ReplicatedStorage.Shared.Types.Peddler)
local OwnPlot = require(script.Parent.Parent.UI.OwnPlot)
local Toast = require(script.Parent.Parent.UI.Primitives.Toast)
local Refusal = require(script.Parent.Parent.UI.Refusal)
local Theme = require(script.Parent.Parent.UI.Theme)
local Board = require(script.Parent.Parent.UI.World.StandBoard)
local Ring = require(script.Parent.Parent.UI.World.StandRing)
local Veil = require(script.Parent.Parent.UI.World.Veil)
local Figure = require(script.Figure)

type ClientContext = ClientContext.ClientContext

local NAME = "PeddlerView"
local FOLDER_NAME = "PeddlerViews"
local PANEL: ClientContext.PanelName = "Peddler"
local LOOK = table.freeze({ title = Copy.Peddler.Name, icon = "Sleep", theme = "purple" })
-- All of it looks at the plots, towards the larger z.
local FACING = CFrame.Angles(0, math.pi, 0)
-- What the circle turns so that its icon is read by who comes from the plots.
local UPRIGHT = CFrame.Angles(0, math.pi / 2, 0)
-- How long his way is.
local WAY = (Config.At - Config.From).Magnitude

local PeddlerView = {}

PeddlerView.name = NAME

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made; he and his circle, into those of
-- their own, which go with him.
local connections = Trove.new()
local visit: Packages.Trove = connections:Extend()
local open: Packages.Trove = connections:Extend()
local root: Folder? = nil
local post: Board.Handle? = nil
local postModel: Model? = nil
local written = ""
local unveilPost: ((eye: Vector3?, camera: Vector3?, seconds: number) -> ())? = nil
local figure: Figure.Figure? = nil
local unveil: ((at: CFrame, eye: Vector3?, camera: Vector3?, seconds: number) -> ())? = nil
-- The phase he was last put whole in: once he stops, his feet do too.
local placedIn: Peddler.Phase? = nil
local ring: Ring.Handle? = nil
local state = StandRules.away
local seconds = 0

-- `spot`, on the ground of the world.
local function placeOf(spot: Vector2): CFrame
	return CFrame.new(spot.X, 0, spot.Y) * FACING
end

local function buildPost(folder: Folder)
	local model = Instance.new("Model")
	model.Name = "PeddlerPost"
	local made = Board.new(model, placeOf(Config.Post), LOOK, connections)
	post = made
	unveilPost = Veil.ofBoard(made, placeOf(Config.Post), 1)
	postModel = connections:Add(model)
	model.Parent = folder
end

-- Has his post there while he comes: with him switched off, nothing says that he will be back.
local function showPost(folder: Folder)
	local parent = if ctx.PeddlerControls.comes() then folder else nil
	if postModel and postModel.Parent ~= parent then
		postModel.Parent = parent
	end
end

-- What his post says now: two lines.
local function postText(): (string, string)
	local controls, texts = ctx.PeddlerControls, Copy.Peddler
	local phase = controls.moment().phase
	if phase == "Coming" then
		return texts.Coming, ""
	elseif phase == "Leaving" then
		return texts.Leaving, ""
	elseif phase == "Open" then
		return texts.Stays, Format.clock(controls.toClose())
	end
	return texts.Back, Format.clock(controls.toOpen())
end

local function writePost()
	local name, change = postText()
	if post and name .. change ~= written then
		written = name .. change
		post.write({ name = name, change = change, costs = {} })
	end
end

-- Whether he keeps still for this player.
local function isStill(): boolean
	return CameraShot.isStill() or ctx.SettingsControls.detail() == "Low"
end

-- Whether he is so near the camera, at `spot`, that his breath shows.
local function isNear(spot: Vector2): boolean
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	return camera == nil or (camera - Vector3.new(spot.X, 0, spot.Y)).Magnitude <= Looks.MoveReach
end

-- Has him there or not, and in his place at this moment. With `still` he is there only while he sells.
local function showHim(folder: Folder, still: boolean, passed: number)
	local moment = ctx.PeddlerControls.moment()
	if moment.phase == "Away" or (still and moment.phase ~= "Open") then
		if figure then
			figure, unveil, placedIn = nil, nil, nil
			visit:Clean()
		end
		return
	end
	local isNew = figure == nil
	local him = figure or Figure.new()
	figure = him
	local look = unveil or Veil.new(Looks.Covers, him.fade)
	unveil = look
	local along, turn = PeddlerRules.place(moment)
	local spot = Config.From:Lerp(Config.At, along)
	local isWalking = moment.phase ~= "Open"
	local isWhole = isWalking or placedIn ~= moment.phase
	placedIn = moment.phase
	local at = placeOf(spot) * CFrame.Angles(0, math.rad(turn), 0)
	if isWhole or (not still and isNear(spot)) then
		him.place({
			at = at,
			walked = along * WAY,
			seconds = seconds,
			isWalking = isWalking,
		}, isWhole)
	end
	local eye, camera = Veil.sight(ctx)
	look(at, eye, camera, passed)
	if isNew then
		visit:Add(him.model)
		him.model.Parent = folder
	end
end

-- Whether he sells to this player: a new one learns the game first.
local function isOpen(): boolean
	return ctx.PeddlerControls.stock() ~= nil and ctx.TutorialView.view() == nil
end

-- Puts his circle on the ground while he sells to this player.
local function showRing(folder: Folder)
	if isOpen() == (ring ~= nil) then
		return
	elseif ring then
		ring = nil
		open:Clean()
		return
	end
	local model: Model = open:Add(Instance.new("Model"))
	model.Name = "PeddlerCircle"
	local at = placeOf(Config.At + Config.Circle) * UPRIGHT
	local made = Ring.new(model, at, Config.CircleSize, LOOK, open)
	made.call(true)
	ring = made
	model.Parent = folder
end

-- Whether the player is at something that his window would interrupt. Not so with the cart out: on the plot it goes
-- over the circles to deliver, and here there is nothing to deliver. Who carries a beast, which may wake up behind
-- the window, counts from the moment it opens: until then they are to hear why it does not.
local function isBusy(isLoaded: boolean): boolean
	return (isLoaded and state.isOpen)
		or ctx.EconomyControls.fullPen() ~= nil
		or ctx.ProgressControls.training() ~= nil
end

-- Opens his window for who stops in the circle, and closes it when they leave or he does.
local function followPlayer(now: number, step: number)
	local at = OwnPlot.standing(ctx)
	local isIn = isOpen() and at ~= nil and PeddlerRules.inCircle(at, state.panel ~= nil)
	local panels = ctx.PanelControls
	local isLoaded = #ctx.TripControls.cargo() > 0
	local act: StandRules.Act?
	state, act = StandRules.follow(state, if isIn then PANEL else nil, {
		at = at,
		now = now,
		isBusy = isBusy(isLoaded),
		current = panels.current(),
	})
	if act == "close" then
		panels.close()
	elseif act == "open" and isLoaded then
		Toast.show(Refusal.text(PANEL, "carrying"), "bad")
	elseif act == "open" then
		panels.open(PANEL)
	end
	if ring then
		ring.fill(StandRules.fullness(state, now), step)
	end
end

local function step(passed: number)
	local clock, folder = ctx.deps.clock, root
	if clock == nil or folder == nil then
		return
	end
	debug.profilebegin(NAME)
	local still = isStill()
	if not still then
		seconds += passed
	end
	showPost(folder)
	writePost()
	showHim(folder, still, passed)
	showRing(folder)
	followPlayer(clock(), passed)
	if post then
		local cameraPosition = ctx.deps.cameraPosition
		post.bob(
			Theme.Stands.Icon.BobSpeed * seconds,
			if cameraPosition then cameraPosition() else nil
		)
		post.call(isOpen())
	end
	if unveilPost then
		local eye, camera = Veil.sight(ctx)
		unveilPost(eye, camera, passed)
	end
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function PeddlerView.init(context: ClientContext)
	ctx = context
end

-- Puts his post in the plaza and follows the frames.
function PeddlerView.start()
	local worldRoot, frame = ctx.deps.worldRoot, ctx.deps.frame
	if worldRoot == nil or frame == nil then
		return
	end
	local folder: Folder = connections:Add(Instance.new("Folder"))
	folder.Name = FOLDER_NAME
	root = folder
	buildPost(folder)
	folder.Parent = worldRoot
	connections:Connect(frame, step)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.ClientModule = PeddlerView

return controller
