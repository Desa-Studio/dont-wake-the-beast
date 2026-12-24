--!strict
-- ChatWindow: what the client may do with Roblox's chat window, which is drawn over the interface and
-- takes the touches of what is under it. Infra/ChatWindow does it in the game.

export type ChatWindow = {
	read isOpen: () -> boolean,
	-- Opens or closes it. Returns whether Roblox took it: at the start it may not be ready.
	read setOpen: (open: boolean) -> boolean,
	-- Puts it in the bottom left corner or in the top left one, inside `room` px of a safe area of
	-- `screen`, both in real px.
	read place: (atBottom: boolean, screen: Vector2, room: Vector2) -> (),
}

return {}
