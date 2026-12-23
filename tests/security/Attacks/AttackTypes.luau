--!strict
-- AttackTypes: what one attack is, for the lists of Attacks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Scene = require(ReplicatedStorage.Tests.security.Scene)

-- A request the server refuses with `code`, after what `arrange` does. `name` says what it asks for.
export type Attack = Scene.Setup & {
	read name: string,
	read action: string,
	read code: string,
}

return {}
