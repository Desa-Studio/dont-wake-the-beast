--!strict
-- CodesPanel: the gifts (spec 007, I1): a card with the box where a gift code goes and one to bring a
-- friend, with how many came. What the server answers shows in the card of the code and in a toast. The
-- card of the friends is there only for who may invite.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Codes = require(ReplicatedStorage.Shared.Config.Codes)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Invites = require(ReplicatedStorage.Shared.Config.Invites)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Gift = require(ReplicatedStorage.Shared.Types.Gift)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local TextField = require(script.Parent.Parent.Primitives.TextField)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Refusal = require(script.Parent.Parent.Refusal)
local Theme = require(script.Parent.Parent.Theme)
local PanelWindow = require(script.Parent.PanelWindow)

type ClientContext = ClientContext.ClientContext

local NAME = "CodesPanel"
local PANEL: ClientContext.PanelName = "Codes"
local TEXTS = Copy.Rewards
local PLACE = Theme.Gifts
local CARD = PLACE.Card
local SIZES = Theme.Sizes
local COLORS = Theme.Colors

type Card = { read frame: Frame, read pop: () -> () }
-- What the card of the code changes.
type CodeCard = {
	read card: Card,
	-- What holds the box, which itself moves when it shakes.
	read holder: Frame,
	read field: TextField.Handle,
	read button: Button.Handle,
	read note: Label.Handle,
}
type FriendCard = {
	read card: Card,
	read button: Button.Handle,
	read note: Label.Handle,
	read count: Label.Handle,
}

local CodesPanel = {}

-- What a gift is, in words.
local function wordsOf(gift: Gift.Gift): string
	local coins = Format.thousands(gift.coins)
	if gift.coins == 0 then
		return if gift.chances == 1
			then TEXTS.Chance
			else string.format(TEXTS.Chances, gift.chances)
	elseif gift.chances == 0 then
		return string.format(TEXTS.Coins, coins)
	end
	return if gift.chances == 1
		then string.format(TEXTS.CoinsAndChance, coins)
		else string.format(TEXTS.CoinsAndChances, coins, gift.chances)
end

-- A card of `list` at `order`, `height` px tall, with its sticker, `icon`, which pops when told.
local function buildCard(
	list: Instance,
	order: number,
	look: { read name: string, read icon: string, read height: number },
	trove: Packages.Trove
): Card
	local frame = Layers.frame(look.name, nil)
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, 0, 0, look.height)
	frame.BackgroundTransparency = SIZES.Slot.Fade
	frame.BackgroundColor3 = COLORS.Slot
	Layers.corner(frame, SIZES.Window.Corner)
	Layers.stroke(frame, COLORS.SlotStroke, SIZES.Outline)
	Layers.studs(frame, true)
	Layers.line(frame, SIZES.Outline, COLORS.SlotLine, SIZES.Slot.LineFade)
	local icon = Icon.new(frame, { name = look.icon, size = CARD.Icon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.instance.Position = UDim2.new(0, CARD.Column / 2, 0.5, 0)
	icon.instance.Rotation = SIZES.WindowIcon.Tilt
	icon.instance.ZIndex = Layers.Z.Icon
	local scale = Instance.new("UIScale")
	scale.Parent = icon.instance
	local settle: Tween = trove:Add(TweenService:Create(scale, PLACE.Pop, { Scale = 1 }))
	frame.Parent = list
	return {
		frame = frame,
		pop = function()
			scale.Scale = PLACE.IconPop
			settle:Play()
		end,
	}
end

-- A line of text of `card`, `top` px from its top, that leaves `right` px free at its right.
local function buildLine(
	card: Card,
	props: Label.Props,
	place: {
		read name: string,
		read top: number,
		read height: number,
		read right: number,
	},
	trove: Packages.Trove
): Label.Handle
	local label = Label.new(card.frame, props)
	Layers.own(trove, label)
	label.instance.Name = place.name
	label.instance.Position = UDim2.fromOffset(CARD.Column, place.top)
	label.instance.Size = UDim2.new(1, -(CARD.Column + place.right), 0, place.height)
	label.instance.ZIndex = Layers.Z.Text
	return label
end

-- A button at the right of `card`, with its middle `middle` px from its top.
local function buildButton(
	card: Card,
	name: string,
	props: Button.Props,
	middle: number,
	trove: Packages.Trove
): Button.Handle
	local button = Button.new(card.frame, props)
	Layers.own(trove, button)
	button.instance.Name = name
	button.instance.AnchorPoint = Vector2.new(1, 0.5)
	button.instance.Position = UDim2.new(1, -CARD.Padding, 0, middle)
	button.instance.Size = UDim2.fromOffset(CARD.Side, CARD.Button)
	button.instance.ZIndex = Layers.Z.Text
	return button
end

-- The card where a code goes: the box and its button in a row, and a line under them that answers.
local function buildCodeCard(list: Instance, ctx: ClientContext, trove: Packages.Trove): CodeCard
	local card = buildCard(list, 1, { name = "CodeCard", icon = "Gift", height = CARD.Code }, trove)
	buildLine(card, { text = TEXTS.CodeTitle, size = "body", align = "left" }, {
		name = "Title",
		top = CARD.Padding / 2,
		height = CARD.Title,
		right = CARD.Padding,
	}, trove)
	local row = CARD.Padding / 2 + CARD.Title
	local field: TextField.Handle
	local function submit()
		ctx.GiftControls.redeem(field.text())
	end
	local holder = Layers.frame("FieldHolder", card.frame)
	holder.Position = UDim2.fromOffset(CARD.Column, row)
	holder.Size = UDim2.new(1, -(CARD.Column + CARD.Side + 2 * CARD.Padding), 0, CARD.Button)
	holder.ZIndex = Layers.Z.Text
	field = TextField.new(holder, {
		placeholder = TEXTS.CodePlaceholder,
		maxLength = Codes.MaxLength,
		onSubmit = submit,
	})
	Layers.own(trove, field)
	local button = buildButton(card, "RedeemButton", {
		text = TEXTS.Redeem,
		theme = "green",
		style = "Stud",
		onActivated = submit,
	}, row + CARD.Button / 2, trove)
	local note = buildLine(card, { text = TEXTS.CodeNote, size = "small", align = "left" }, {
		name = "Note",
		top = row + CARD.Button + SIZES.Outline,
		height = CARD.Note,
		right = CARD.Padding,
	}, trove)
	return { card = card, holder = holder, field = field, button = button, note = note }
end

-- The card to bring a friend, with how many counted beside its title.
local function buildFriendCard(
	list: Instance,
	ctx: ClientContext,
	trove: Packages.Trove
): FriendCard
	local look = { name = "FriendCard", icon = "SecondChance", height = CARD.Friend }
	local card = buildCard(list, 2, look, trove)
	local right = CARD.Side + 2 * CARD.Padding
	local top = (CARD.Friend - CARD.Title - CARD.Note) / 2
	buildLine(card, { text = TEXTS.FriendTitle, size = "body", align = "left" }, {
		name = "Title",
		top = top,
		height = CARD.Title,
		right = right,
	}, trove)
	local count = buildLine(card, { text = "", size = "body", align = "right" }, {
		name = "Count",
		top = top,
		height = CARD.Title,
		right = right,
	}, trove)
	local note = buildLine(card, { text = TEXTS.FriendNote, size = "small", align = "left" }, {
		name = "Note",
		top = top + CARD.Title,
		height = CARD.Note,
		right = right,
	}, trove)
	local button = buildButton(card, "InviteButton", {
		text = TEXTS.Invite,
		theme = "purple",
		style = "Stud",
		onActivated = function()
			ctx.GiftControls.invite()
		end,
	}, CARD.Friend / 2, trove)
	return { card = card, button = button, note = note, count = count }
end

-- Has `root` rise as much as the keyboard on the screen would cover of `holder`, and come back once it is
-- gone.
local function riseOver(root: Frame, holder: Frame, ctx: ClientContext, trove: Packages.Trove)
	local onScreenKeyboard = ctx.deps.onScreenKeyboard
	if onScreenKeyboard == nil then
		return
	end
	local rise: Tween? = nil
	local risen = 0
	local stop = onScreenKeyboard(function(top: number?)
		-- The window has a scale: what is measured is in real pixels and what is written is not.
		local scale = holder.AbsoluteSize.Y / CARD.Button
		-- Where it is without what it has risen so far: Roblox tells again while the window still moves.
		local rest = holder.AbsolutePosition.Y - root.Position.Y.Offset * scale
		local bottom = rest + holder.AbsoluteSize.Y
		local covered = if top and scale > 0 then bottom + PLACE.KeyboardGap - top else 0
		local wanted = if covered > 0 then covered / scale else 0
		if wanted == risen then
			return
		end
		risen = wanted
		if rise then
			trove:Remove(rise)
		end
		local moving: Tween = trove:Add(
			TweenService:Create(root, PLACE.Rise, { Position = UDim2.fromOffset(0, -risen) })
		)
		rise = moving
		moving:Play()
	end)
	trove:Add(function()
		stop()
	end)
end

-- Shows what the controller says on both cards.
local function refresh(ctx: ClientContext, code: CodeCard, friend: FriendCard)
	local gifts = ctx.GiftControls
	local isWaiting, friends = gifts.isRedeeming(), gifts.friends()
	code.button.setWaiting(isWaiting)
	code.button.setText(if isWaiting then TEXTS.Checking else TEXTS.Redeem)
	code.field.setEnabled(not isWaiting)
	friend.card.frame.Visible = gifts.canInvite()
	friend.count.setText(string.format(TEXTS.Friends, friends, Invites.MaxFriends))
	friend.note.setText(
		if friends >= Invites.MaxFriends then TEXTS.FriendsFull else TEXTS.FriendNote
	)
end

-- Says on the card of the code what came of it, and forgets it when the panel opens again.
local function followCodes(code: CodeCard, ctx: ClientContext, trove: Packages.Trove)
	local gifts = ctx.GiftControls
	trove:Connect(gifts.Redeemed, function(gift: Gift.Gift)
		local words = wordsOf(gift)
		code.field.clear()
		code.field.pop()
		code.card.pop()
		code.note.setText(words)
		code.note.setFill(COLORS.Notes.good)
		Toast.show(words, "good")
	end)
	trove:Connect(gifts.Refused, function(reason: string)
		code.field.shake()
		code.note.setText(Refusal.text("Codes", reason))
		code.note.setFill(COLORS.Notes.bad)
	end)
	trove:Connect(ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		if current == PANEL then
			code.note.setText(TEXTS.CodeNote)
			code.note.setFill(nil)
		end
	end)
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function CodesPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local window = PanelWindow.new(root, ctx, {
		title = TEXTS.Title,
		header = "pink",
		icon = "Gift",
		panel = PANEL,
		size = PLACE.Window,
	}, trove)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, PLACE.Gap)
	local list = PanelWindow.scroller(PanelWindow.glass(window.body), "Cards", layout, PLACE.Gap)
	list.ZIndex = Layers.Z.Text
	local code = buildCodeCard(list, ctx, trove)
	local friend = buildFriendCard(list, ctx, trove)
	local gifts = ctx.GiftControls
	trove:Connect(gifts.Changed, function()
		refresh(ctx, code, friend)
	end)
	trove:Connect(gifts.FriendCounted, friend.card.pop)
	followCodes(code, ctx, trove)
	riseOver(root, code.holder, ctx, trove)
	refresh(ctx, code, friend)
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return CodesPanel
