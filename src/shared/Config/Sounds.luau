--!strict
-- Sounds: how loud each sound plays, in which group and how soon it may play again (decision D102).
-- One row per sound of UI/Assets.Sounds, which holds the asset ids. `Volume` is how much the sound
-- matters in the game; `Gain` evens out how loud its recording is, so that the volumes compare:
-- assets/audio/README.md says how it was measured. Another asset needs another Gain.

export type Group = "Music" | "Effects"

export type Sound = {
	read Volume: number,
	read Gain: number,
	read Group: Group,
	-- It goes on until it is stopped.
	read Loop: boolean?,
	-- The sound plays again only once nobody asked for it during this many seconds.
	read GapSeconds: number,
}

-- Two events of the same frame, such as the two beasts of a cart that arrive together, sound once.
local GAP_SECONDS = 0.08

local function effect(volume: number, gain: number, gapSeconds: number?): Sound
	return table.freeze({
		Volume = volume,
		Gain = gain,
		Group = "Effects" :: Group,
		GapSeconds = gapSeconds or GAP_SECONDS,
	})
end

local function loop(volume: number, gain: number, group: Group): Sound
	return table.freeze({
		Volume = volume,
		Gain = gain,
		Group = group,
		Loop = true,
		GapSeconds = GAP_SECONDS,
	})
end

local Sounds: { [string]: Sound } = {
	-- The nearest sleeping beast, at its loudest: next to the player.
	Snore = loop(0.5, 1.5, "Effects"),
	Restless = effect(0.8, 2),
	Bump = effect(0.8, 1),
	Tantrum = effect(1, 5),
	-- A step of the mother that runs after the player, at its loudest: on their heels.
	GuardStep = effect(0.7, 1),
	Capture = effect(0.7, 1.6),
	Deliver = effect(0.9, 1.4),
	-- A player who stays on the plate collects every Config/Economy.CollectEverySeconds, and one with
	-- Auto Collect every Config/Shop.AutoCollectSeconds: longer than both, it sounds once per visit.
	Coins = effect(0.7, 1.5, 4),
	CartOut = effect(0.6, 2.3),
	CartPark = effect(0.6, 2.4),
	CageLow = effect(0.7, 0.6),
	CartBreak = effect(1, 0.7),
	Treadmill = loop(0.35, 3, "Effects"),
	Upgrade = effect(0.7, 1.2),
	Rebirth = effect(1, 0.8),
	Purchase = effect(0.9, 2.5),
	Rescue = effect(1, 1.4),
	Reward = effect(1, 0.7),
	Legendary = effect(1, 1.1),
	Unlock = effect(1, 0.8),
	Click = effect(0.3, 1),
	Refused = effect(0.5, 1),
	Music = loop(0.2, 2, "Music"),
}
table.freeze(Sounds)

return Sounds
