--!strict
-- KeyHint: a small keycap on the corner of a button with the key or the gamepad button that does the
-- same, for the device the player uses now: the picture Roblox has of it or, without one, its text. It
-- pops when what it says changes and sinks when that key is pressed. It does not show on touch, nor on a
-- button that already says its key: an X on the X of a window read as two buttons to close.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Parent.Theme)
local Layers = require(script.Parent.Layers)

type Action = ClientContext.GameAction | ClientContext.InterfaceAction

local NAME = "KeyHint"
local BADGE = Theme.Guide.Key
local TIMING = Theme.Motion
local WHITE = Theme.Colors.White

export type Handle = {
	-- Born on the top left corner of its parent; the caller may place it elsewhere. It takes no input.
	read instance: Frame,
	read destroy: () -> (),
}

-- The pieces of the badge that change.
type View = {
	badge: Frame,
	cap: Frame,
	text: Layers.Text,
	picture: ImageLabel,
	pop: UIScale,
	popIn: Tween,
	shown: string,
}

local KeyHint = {}

-- The cap over its base: a gradient with a gloss on its upper half.
local function buildCap(body: Frame): Frame
	local cap = Layers.frame("Cap", body)
	cap.Size = UDim2.new(1, 0, 1, -BADGE.Lip)
	Layers.corner(cap, BADGE.Corner)
	Layers.paint(cap, BADGE.Cap)
	Layers.stroke(cap, WHITE, BADGE.Stroke)
	local gloss = Layers.frame("Gloss", cap)
	gloss.BackgroundTransparency = BADGE.Gloss
	gloss.BackgroundColor3 = WHITE
	gloss.Size = UDim2.fromScale(1, 0.45)
	gloss.ZIndex = Layers.Z.Gloss
	Layers.corner(gloss, BADGE.Corner)
	return cap
end

local function build(trove: Packages.Trove): View
	local badge: Frame = trove:Add(Layers.frame(NAME, nil))
	badge.Position = UDim2.fromOffset(-BADGE.Outset, -BADGE.Outset)
	badge.ZIndex = Layers.Z.Sticker
	local body = Layers.frame("Body", badge)
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.BackgroundTransparency = 0
	body.BackgroundColor3 = BADGE.Face
	Layers.corner(body, BADGE.Corner)
	Layers.stroke(body, BADGE.Face, BADGE.Stroke)
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = body
	local cap = buildCap(body)
	local text = Layers.text(cap, {
		name = "Key",
		text = "",
		font = Theme.Fonts.Heavy,
		size = BADGE.Text,
		stroke = BADGE.TextStroke,
		tint = BADGE.Face,
		extruded = false,
	})
	local picture = Instance.new("ImageLabel")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.Size = UDim2.fromScale(1, 1)
	picture.ZIndex = Layers.Z.Text
	picture.Parent = cap
	return {
		badge = badge,
		cap = cap,
		text = text,
		picture = picture,
		pop = pop,
		popIn = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 })),
		shown = "",
	}
end

-- Writes `hint` on the badge, which pops when it says something else, or hides it.
local function show(view: View, hint: { read text: string?, read image: string? }?)
	view.badge.Visible = hint ~= nil
	local image = if hint then hint.image or "" else ""
	local text = if hint then hint.text or "" else ""
	local shown = image .. text
	if shown == view.shown then
		return
	end
	view.shown = shown
	view.picture.Image = image
	view.picture.Visible = image ~= ""
	view.text.box.Visible = image == ""
	Layers.write(view.text, text)
	local letters = if image == "" then math.max(utf8.len(text) or 1, 1) else 1
	view.badge.Size = UDim2.fromOffset(BADGE.Size + (letters - 1) * BADGE.Letter, BADGE.Size)
	if hint then
		view.pop.Scale = TIMING.Toast.InScale
		view.popIn:Play()
	end
end

-- Whether a text of `parent` is `key`, letter by letter.
local function says(parent: GuiObject, key: string?): boolean
	for _, piece in parent:GetDescendants() do
		if piece:IsA("TextLabel") and piece.Text == key and not piece:FindFirstAncestor(NAME) then
			return true
		end
	end
	return false
end

-- Builds the badge of `action` on the corner of `parent` and returns its handle. On a device where it has
-- no key, the badge says the one of `other`, if given.
function KeyHint.new(
	parent: GuiObject,
	ctx: ClientContext.ClientContext,
	action: Action,
	other: Action?
): Handle
	local trove = Trove.new()
	local view = build(trove)
	local down = UDim2.fromOffset(0, BADGE.Lip)
	local info = TweenInfo.new(BADGE.Dip, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)
	local dip: Tween = trove:Add(TweenService:Create(view.cap, info, { Position = down }))
	local function onPress(pressed: Action)
		if view.badge.Visible and (pressed == action or pressed == other) then
			dip:Play()
		end
	end
	trove:Connect(ctx.Input.ActionBegan, onPress)
	trove:Connect(ctx.Input.InterfaceBegan, onPress)
	local function look()
		local hint = ctx.Input.hintFor(action)
		if hint == nil and other then
			hint = ctx.Input.hintFor(other)
		end
		local isSaid = hint ~= nil and hint.image == nil and says(parent, hint.text)
		show(view, if isSaid then nil else hint)
	end
	trove:Connect(ctx.Input.DeviceChanged, look)
	look()
	view.badge.Parent = parent
	return table.freeze({
		instance = view.badge,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return KeyHint
