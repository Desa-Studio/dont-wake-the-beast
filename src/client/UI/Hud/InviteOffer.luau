--!strict
-- InviteOffer: the offer to bring a friend (spec 007, I1), where the game speaks: a button and a line
-- that says what both get. It pops in once in a game, when GiftControls says, asks for nothing and leaves
-- by itself. It also tells when a friend counted.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Invite = require(ReplicatedStorage.Shared.Types.Invite)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local Speech = require(script.Parent.Speech)

type ClientContext = ClientContext.ClientContext

local NAME = "InviteOffer"
local TEXTS = Copy.Rewards
local PLACE = Theme.Gifts.Offer
local TIMING = Theme.Motion
local CENTER = Vector2.new(0.5, 0.5)

local InviteOffer = {}

-- A frame that covers `parent` and grows from its middle, and its scale.
local function scaler(parent: Frame, name: string): (Frame, UIScale)
	local frame = Layers.frame(name, parent)
	frame.AnchorPoint = CENTER
	frame.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Name = "Scale"
	scale.Parent = frame
	return frame, scale
end

-- What `build` moves: what covers the place of the offer, what pulses, and what pops with its tween.
type View = {
	read root: Frame,
	read button: GuiObject,
	read note: GuiObject,
	read pulsing: UIScale,
	read pop: UIScale,
	read popIn: Tween,
}

local function buildView(ctx: ClientContext, trove: Packages.Trove): View
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.Visible = false
	-- The pulse and the pop scale apart, and the button does on its own under a finger.
	local holder, pulsing = scaler(root, "Holder")
	local body, pop = scaler(holder, "Body")
	local button = Button.new(body, {
		text = TEXTS.FriendTitle,
		theme = "purple",
		style = "Small",
		icon = "SecondChance",
		onActivated = function()
			ctx.GiftControls.invite()
		end,
	})
	Layers.own(trove, button)
	button.instance.Name = "InviteOfferButton"
	button.instance.Size = UDim2.new(1, 0, 0, PLACE.Button)
	local note = Label.new(body, { text = TEXTS.FriendNote, size = "small" })
	Layers.own(trove, note)
	note.instance.Name = "Note"
	note.instance.Position = UDim2.fromOffset(0, PLACE.Button)
	note.instance.Size = UDim2.new(1, 0, 0, PLACE.Note)
	local popIn: Tween = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 }))
	return {
		root = root,
		button = button.instance,
		note = note.instance,
		pulsing = pulsing,
		pop = pop,
		popIn = popIn,
	}
end

-- Makes the button and its line as wide as their place or, where the buttons beside it leave less than they
-- want, as wide as that at the top of the pulse.
local function fitPieces(view: View)
	local isTight = view.root.Size.X.Offset < PLACE.Size.X
	local share = if isTight then 1 / (1 + TIMING.Pulse.Scale) else 1
	for _, piece in { view.button, view.note } do
		piece.AnchorPoint = Vector2.new(0.5, 0)
		piece.Position = UDim2.new(0.5, 0, 0, piece.Position.Y.Offset)
		piece.Size = UDim2.new(share, 0, 0, piece.Size.Y.Offset)
	end
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function InviteOffer.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local view = buildView(ctx, trove)
	local root = view.root
	local pulse: Pulse.Holder = {}
	local voice: Speech.Voice
	local function look()
		local wants = ctx.GiftControls.isOffering()
		voice.want(wants)
		local shows = wants and voice.may()
		if shows and not root.Visible then
			view.pop.Scale = TIMING.Toast.InScale
			view.popIn:Play()
		end
		root.Visible = shows
		Pulse.toggle(pulse, view.pulsing, shows, Pulse.Turns.Invite)
	end
	voice = Speech.join(parent, ctx, "Invite", trove, look)
	trove:Add(function()
		Pulse.toggle(pulse, view.pulsing, false)
	end)
	trove:Connect(root:GetPropertyChangedSignal("Size"), function()
		fitPieces(view)
	end)
	HudLayout.followSpeech(root, parent, ctx, PLACE.Size, trove)
	fitPieces(view)
	trove:Connect(ctx.GiftControls.Changed, look)
	trove:Connect(ctx.GiftControls.FriendCounted, function(notice: Invite.InviteNotice)
		Toast.show(if notice.role == "host" then TEXTS.Host else TEXTS.Guest, "good")
	end)
	look()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return InviteOffer
