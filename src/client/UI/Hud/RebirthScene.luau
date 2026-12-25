--!strict
-- RebirthScene: what the player wins with a rebirth, told in five seconds (J3-T3 of spec 007): the coins it
-- took count down to 0 and fly off, and then its number and a card for each thing it gave
-- (UI/Hud/RebirthCards). Behind them the camera shows the new treadmill (TreadmillView/RewardCamera), which
-- this film leaves alone; at the end it takes the camera to the pen, which is built again (PlotView), and that
-- of the first one goes on to the player in their new pajamas (UI/Hud/PajamasShot). A tap, or walking away, ends it. For who asked Roblox for less motion nothing flies nor grows, and the camera stays with them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local Film = require(script.Parent.Film)
local PajamasShot = require(script.Parent.PajamasShot)
local RebirthCards = require(script.Parent.RebirthCards)

type ClientContext = ClientContext.ClientContext
type Trove = Packages.Trove

local NAME = "RebirthScene"
local LOOK = Theme.Hud.Reborn
local TEXTS = Copy.Home.Reborn
local MIDDLE = Vector2.new(0.5, 0.5)
-- What the first card flies to: the icon of UI/Hud/SpeedCounter.
local TARGET = "SpeedIcon"
local SPILL = TweenInfo.new(LOOK.Spill, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- What plays: the rebirth, the coins it took, since when, whether things may move, its cards and how far
-- it went.
type Show = {
	read rebirths: number,
	read lost: number,
	read since: number,
	read moves: boolean,
	-- Where the player was when it began.
	read stood: WorldLayout.Point?,
	read cards: RebirthCards.Handle,
	hasTitle: boolean,
	hasLeft: boolean,
	-- Whether the pen was told to be built again.
	hasPen: boolean,
	-- Whether it ends with the shot of the pajamas, that shot once the pen is built, and whether it is told.
	read hasPajamas: boolean,
	pajamas: PajamasShot.Shot?,
	hasTold: boolean,
}

local RebirthScene = {}

-- Coins that fly out of the middle of `parent`, where the title is, owned by `trove`.
local function spill(parent: Frame, trove: Trove)
	local holder: Frame = trove:Add(Layers.frame("Spill", parent))
	holder.Position = UDim2.fromScale(0.5, Theme.Hud.Scene.Title)
	holder.ZIndex = Layers.Z.Icon
	for index = 1, LOOK.Coins do
		local coin = Icon.new(holder, { name = "Coin", size = LOOK.Coin })
		Layers.own(trove, coin)
		coin.instance.AnchorPoint = MIDDLE
		local angle = 2 * math.pi * index / LOOK.Coins
		-- Every other one stops nearer, so they do not fly as a ring.
		local reach = LOOK.Reach * (if index % 2 == 0 then 1 else 0.6)
		local goal = {
			Position = UDim2.fromOffset(math.cos(angle) * reach.X, math.sin(angle) * reach.Y),
			Size = UDim2.fromOffset(0, 0),
			Rotation = 180,
		}
		trove:Add(TweenService:Create(coin.instance, SPILL, goal)):Play()
	end
end

-- Where the cards go, across the screen.
local function buildRow(root: Frame, trove: Trove): Frame
	local row: Frame = trove:Add(Layers.frame("Cards", root))
	row.AnchorPoint = MIDDLE
	row.Position = UDim2.fromScale(0.5, LOOK.At)
	row.Size = UDim2.new(1, 0, 0, LOOK.Card.Y)
	row.ZIndex = Layers.Z.Icon
	return row
end

-- The whole screen, for a tap anywhere to call `onTap`.
local function buildTap(root: Frame, onTap: (Enum.UserInputType?) -> (), trove: Trove)
	local button: ImageButton = trove:Add(Instance.new("ImageButton"))
	button.Name = "Tap"
	button.BackgroundTransparency = 1
	button.AutoButtonColor = false
	button.Selectable = false
	button.Size = UDim2.fromScale(1, 1)
	local function nothing() end
	Layers.wire(button, trove, {
		hover = nothing,
		press = nothing,
		release = nothing,
		activate = onTap,
	})
	button.Parent = root
end

-- The functions that open the film of a rebirth, move it on and end it.
type Acts = {
	read open: (rebirths: number, lost: number) -> boolean,
	read step: (show: Show) -> (),
	read stop: () -> (),
	read current: () -> Show?,
}

-- Shows what `show` has to, `passed` seconds after it began.
local function draw(film: Film.Handle, hud: Instance, show: Show, passed: number)
	local told = passed - (if show.lost > 0 then LOOK.Spill else 0)
	if told < 0 then
		local left = (1 - passed / LOOK.Spill) ^ 2
		film.name.update(Format.thousands(math.floor(show.lost * left)))
		return
	end
	if not show.hasTitle then
		show.hasTitle = true
		film.name.say(string.format(TEXTS.Title, show.rebirths))
	end
	for index = 1, show.cards.count do
		if told >= (index - 1) * LOOK.Stagger then
			show.cards.show(index, show.moves)
		end
	end
	if show.moves and not show.hasLeft and passed >= LOOK.Pen - LOOK.Fly then
		show.hasLeft = true
		local target = hud:FindFirstChild(TARGET, true)
		show.cards.leave(if target and target:IsA("GuiObject") then target else nil)
	end
end

-- Takes the camera to the pen and, once the cards left, has it built again: for who has less motion, as soon
-- as the cards tell, and without the camera.
local function showPen(ctx: ClientContext, film: Film.Handle, show: Show, passed: number)
	local layout = OwnPlot.layout(ctx)
	if layout and show.moves and passed >= LOOK.Take then
		local share = math.min((passed - LOOK.Take) / (LOOK.Seconds - LOOK.Take), 1)
		local at = Film.cameraAt(Vector3.new(layout.pen.x, 0, layout.pen.z), share, LOOK)
		if film.take(at) then
			film.shoot(at)
		end
	end
	if not show.hasPen and passed >= (if show.moves then LOOK.Pen else LOOK.Spill) then
		show.hasPen = true
		if show.moves then
			-- What rises behind the pen is as tall as the title.
			film.name.say(nil)
			show.cards.hide()
			film.rays.Visible = false
		end
		ctx.PlotView.grow()
	end
end

-- The last shot of the first rebirth, `passed` seconds after it began.
local function showPajamas(ctx: ClientContext, film: Film.Handle, show: Show, passed: number)
	if not show.hasTold then
		show.hasTold = true
		show.cards.hide()
		PajamasShot.say(film)
	end
	if show.pajamas then
		PajamasShot.step(ctx, film, show.pajamas, passed)
	end
end

-- Whether the player walked away, or died, since the film of `show` began: then they want their own camera.
local function hasWalked(ctx: ClientContext, show: Show): boolean
	local stood, here = show.stood, OwnPlot.standing(ctx)
	return stood ~= nil
		and (
			here == nil
			or math.sqrt((here.x - stood.x) ^ 2 + (here.z - stood.z) ^ 2) > LOOK.Walked
		)
end

-- What plays from `news.at` on, with its first picture: the coins that go.
local function begin(
	ctx: ClientContext,
	film: Film.Handle,
	drawn: Trove,
	news: { read rebirths: number, read lost: number, read at: number }
): Show
	local moves = not Film.isStill()
	film.rays.Visible = true
	if news.lost > 0 then
		film.name.say(Format.thousands(news.lost))
		if moves then
			spill(film.root, drawn)
		end
	end
	return {
		rebirths = news.rebirths,
		lost = news.lost,
		since = news.at,
		moves = moves,
		stood = OwnPlot.standing(ctx),
		cards = RebirthCards.new(buildRow(film.root, drawn), ctx, news.rebirths, drawn),
		hasTitle = false,
		hasLeft = false,
		hasPen = false,
		hasPajamas = PajamasShot.belongsTo(ctx, news.rebirths),
		pajamas = nil,
		hasTold = false,
	}
end

local function actsOf(ctx: ClientContext, film: Film.Handle, hud: Instance, trove: Trove): Acts
	local clock = ctx.deps.clock or os.clock
	local drawn = trove:Extend()
	local show: Show? = nil
	local function stop()
		if show and not show.hasPen then
			ctx.PlotView.grow()
		end
		show = nil
		film.close()
		drawn:Clean()
	end
	trove:Add(stop)
	return {
		open = function(rebirths: number, lost: number): boolean
			if not film.open(nil, true) then
				return false
			end
			local opened =
				begin(ctx, film, drawn, { rebirths = rebirths, lost = lost, at = clock() })
			show = opened
			draw(film, hud, opened, 0)
			return true
		end,
		step = function(current: Show)
			local passed = clock() - current.since
			local dressing = passed - LOOK.Seconds
			local isOver = dressing >= (if current.hasPajamas then LOOK.Dress.Seconds else 0)
			if isOver or hasWalked(ctx, current) or not Film.isClear(ctx, film) then
				stop()
			elseif dressing >= 0 then
				showPajamas(ctx, film, current, dressing)
			else
				draw(film, hud, current, passed)
				local hadPen = current.hasPen
				showPen(ctx, film, current, passed)
				if current.hasPajamas and current.hasPen and not hadPen then
					current.pajamas = PajamasShot.new(ctx, drawn)
				elseif current.pajamas then
					PajamasShot.turn(current.pajamas)
				end
			end
		end,
		stop = stop,
		current = function(): Show?
			return show
		end,
	}
end

-- Has a tap end the film of `acts`, but for its first moments, and so does whatever a gamepad sends: it has
-- no finger to tap with, and the HUD is away.
local function followTaps(ctx: ClientContext, film: Film.Handle, acts: Acts, trove: Trove)
	local clock = ctx.deps.clock or os.clock
	local function skip(_inputType: Enum.UserInputType?)
		local current = acts.current()
		if current and clock() - current.since >= LOOK.Deaf then
			acts.stop()
		end
	end
	buildTap(film.root, skip, trove)
	local onInputTaken, preferredInput = ctx.deps.onInputTaken, ctx.deps.preferredInput
	if onInputTaken and preferredInput then
		local stopListening = onInputTaken(function()
			if preferredInput() == Enum.PreferredInput.Gamepad then
				skip(nil)
			end
		end)
		trove:Add(function()
			stopListening()
		end)
	end
end

-- Takes the focus of a gamepad from the button of the menu that the window has just given it back to: the
-- player asked for this rebirth, and with it there the film would not start.
local function letFocusGo(ctx: ClientContext)
	local moveTo = ctx.deps.select
	if moveTo and ctx.PanelControls.current() == nil then
		moveTo(nil)
	end
end

-- Has the film follow the rebirths and the time.
local function follow(ctx: ClientContext, film: Film.Handle, hud: Instance, trove: Trove)
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock == nil or frame == nil then
		return
	end
	local acts = actsOf(ctx, film, hud, trove)
	-- A rebirth to tell, asked for at `askedAt`: its window is about to close. And the balance, with what
	-- the last change of it took and when: it comes in the same message as the rebirth, before or after.
	local waiting: number?, askedAt = nil, 0
	local coins, lost, lostAt = ctx.EconomyControls.coins(), 0, -math.huge
	trove:Connect(ctx.EconomyControls.CoinsChanged, function(balance: number)
		if balance < coins then
			lost, lostAt = coins - balance, clock()
		end
		coins = balance
	end)
	trove:Connect(ctx.Moments.Rebirthed, function(rebirths: number)
		waiting, askedAt = rebirths, clock()
	end)
	followTaps(ctx, film, acts, trove)
	trove:Connect(ctx.ProgressControls.TrainingChanged, function()
		if ctx.ProgressControls.training() then
			acts.stop()
		end
	end)
	trove:Connect(frame, function()
		local current = acts.current()
		if current == nil and waiting == nil then
			return
		end
		debug.profilebegin(NAME)
		if current then
			acts.step(current)
		elseif waiting then
			letFocusGo(ctx)
			local took = if lostAt >= askedAt - LOOK.Wait then lost else 0
			local isOpen = Film.isClear(ctx, film) and acts.open(waiting, took)
			if isOpen then
				waiting = nil
			elseif clock() - askedAt > LOOK.Wait then
				waiting = nil
				ctx.PlotView.grow()
			end
		end
		debug.profileend()
	end)
end

-- Builds the scene under `parent`, the root of the layer that covers the whole screen, for the time it
-- hides `hud`, the root of the HUD; returns its handle.
function RebirthScene.build(
	parent: Instance,
	hud: Instance,
	ctx: ClientContext
): ClientContext.ScreenHandle
	local trove = Trove.new()
	local film = Film.new(parent, ctx, { name = NAME, hud = hud, raysAt = LOOK.At }, trove)
	follow(ctx, film, hud, trove)
	return table.freeze({
		instance = film.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return RebirthScene
