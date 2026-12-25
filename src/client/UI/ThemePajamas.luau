--!strict
-- ThemePajamas: the last shot of the first rebirth, on the player in their new pajamas (UI/Hud/PajamasShot; spec
-- 012, AL). It is a part of Theme, which hands it on as Theme.Hud.Reborn.Dress: a screen requires Theme. Studs and
-- seconds. The camera comes from `Far` to `Near`, `Height` over the middle of the body, and looks `Look` over it;
-- `Sign`, `Treadmill` and `Wall` are the room each takes round, and the papers fly `Behind` the player.
return table.freeze({
	Seconds = 3,
	Far = 12,
	Near = 9.2,
	Height = 1.4,
	Look = 1.7,
	Sign = 4,
	Treadmill = 8,
	Wall = 1.5,
	Behind = 3,
	-- The light on their face: so far towards the camera, and up.
	LightAt = Vector2.new(6, 3.5),
	LightRange = 14,
	LightPower = 1.3,
	LightColor = Color3.fromHex("FFF1D8"),
})
