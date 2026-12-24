--!strict
-- DevTools: where the development shortcuts exist and what they show. They are for trials of
-- the game in Studio and in the test universe; a published server of any other universe has none.

-- The times of a trial purchase, in seconds.
export type Purchases = {
	-- From the request until it is paid, when its receipt comes, and until its prompt closes. Paid
	-- comes first, as in Roblox: the prompt closes when the player presses OK.
	read PaySeconds: number,
	read CloseSeconds: number,
	-- From the close until the receipt of a late one: longer than the escape window can last.
	read LateSeconds: number,
	-- From the receipt of the next Speed step until that of the step bought.
	read AheadSeconds: number,
}

export type DevToolsConfig = {
	-- The universe of docs/entorno.md where a published server keeps the shortcuts.
	read TestUniverseId: number,
	-- The species of the beast the shortcut adds to a profile.
	read TrialSpecies: string,
	read PromptText: string,
	read PromptObjectText: string,
	-- A prompt in range takes its key before the game's own actions see it, so this stays clear of
	-- the keys of Config/Input. It has no gamepad button: DPadUp is the menu's (decision D103) and no
	-- other one is free.
	read PromptKey: Enum.KeyCode,
	-- The second prompt adds TrialCoins to the coins on the tester's pen (conflict C14 of
	-- plan-s3.md), for the trials that need thousands of them. Its keys stay clear of Config/Input
	-- and of the first prompt.
	read CoinsPromptText: string,
	read TrialCoins: number,
	read CoinsPromptKey: Enum.KeyCode,
	read CoinsPromptGamepadKey: Enum.KeyCode,
	-- The third prompt adds TrialSpeed to the tester's Speed (conflict C7 of plan-s4.md), for the
	-- trials of the rebirths. Its keys stay clear of Config/Input and of the other two prompts.
	read SpeedPromptText: string,
	read TrialSpeed: number,
	read SpeedPromptKey: Enum.KeyCode,
	read SpeedPromptGamepadKey: Enum.KeyCode,
	-- Three more prompts for the trials of sprint 5 (conflict C1 of plan-s5.md): a rebirth for
	-- free, to have a cart; every biome open; and a Legendary now. Their keys stay clear of
	-- Config/Input and of the other prompts.
	read RebirthPromptText: string,
	read RebirthPromptKey: Enum.KeyCode,
	read RebirthPromptGamepadKey: Enum.KeyCode,
	read BiomesPromptText: string,
	read BiomesPromptKey: Enum.KeyCode,
	read BiomesPromptGamepadKey: Enum.KeyCode,
	read LegendaryPromptText: string,
	read LegendaryPromptKey: Enum.KeyCode,
	read LegendaryPromptGamepadKey: Enum.KeyCode,
	-- Delivers the beasts that the reward of the next biome asks for (decision D95), for the trials of
	-- the collection. Its keys stay clear of Config/Input and of the other prompts.
	read DeliverPromptText: string,
	read DeliverPromptKey: Enum.KeyCode,
	read DeliverPromptGamepadKey: Enum.KeyCode,
	-- Moves the clock of the night to a little before the next one (spec 007, J1): the prompt says this and
	-- which kind of night comes with the next use. Its key stays clear of Config/Input and of the other
	-- prompts; no button of the gamepad is left.
	read NightPromptText: string,
	read NightPromptKey: Enum.KeyCode,
	-- Wakes up the giant after the last one it woke (spec 007, G1), to see all six without waiting.
	read GiantPromptText: string,
	read GiantPromptKey: Enum.KeyCode,
	-- What the next trial purchase does (decision D93): the prompt says this and the mode. Its keys
	-- stay clear of Config/Input and of the other prompts.
	read PurchasesPromptText: string,
	read PurchasesPromptKey: Enum.KeyCode,
	read PurchasesPromptGamepadKey: Enum.KeyCode,
	read Purchases: Purchases,
	-- Two more for the trials of the mutations (spec 007, J4): a sleeping beast with the next mutation, in the
	-- biome the tester stands in or, outside every biome, in `WonderBiome`, to see it from afar; and a star
	-- now. They have no gamepad button: no other one is free.
	read WonderPromptText: string,
	read WonderPromptKey: Enum.KeyCode,
	read WonderBiome: string,
	read StarPromptText: string,
	read StarPromptKey: Enum.KeyCode,
}

local DevTools: DevToolsConfig = table.freeze({
	TestUniverseId = 10785900567,
	TrialSpecies = "meadow_common",
	PromptText = "Add a beast",
	PromptObjectText = "Dev trial",
	PromptKey = Enum.KeyCode.B,
	CoinsPromptText = "Add 10,000 coins",
	TrialCoins = 10000,
	CoinsPromptKey = Enum.KeyCode.N,
	CoinsPromptGamepadKey = Enum.KeyCode.DPadDown,
	SpeedPromptText = "Add 5,000 Speed",
	TrialSpeed = 5000,
	SpeedPromptKey = Enum.KeyCode.M,
	SpeedPromptGamepadKey = Enum.KeyCode.DPadRight,
	RebirthPromptText = "Add a rebirth",
	RebirthPromptKey = Enum.KeyCode.J,
	RebirthPromptGamepadKey = Enum.KeyCode.ButtonR3,
	BiomesPromptText = "Open every biome",
	BiomesPromptKey = Enum.KeyCode.K,
	BiomesPromptGamepadKey = Enum.KeyCode.ButtonL1,
	LegendaryPromptText = "Spawn a Legendary",
	LegendaryPromptKey = Enum.KeyCode.L,
	LegendaryPromptGamepadKey = Enum.KeyCode.DPadLeft,
	DeliverPromptText = "Deliver the next biome's four",
	DeliverPromptKey = Enum.KeyCode.U,
	DeliverPromptGamepadKey = Enum.KeyCode.ButtonL3,
	NightPromptText = "Next night",
	NightPromptKey = Enum.KeyCode.Y,
	GiantPromptText = "Wake the next giant",
	GiantPromptKey = Enum.KeyCode.O,
	PurchasesPromptText = "Purchases",
	PurchasesPromptKey = Enum.KeyCode.T,
	PurchasesPromptGamepadKey = Enum.KeyCode.ButtonR2,
	Purchases = table.freeze({
		PaySeconds = 0.5,
		CloseSeconds = 1.5,
		LateSeconds = 40,
		AheadSeconds = 5,
	}),
	WonderPromptText = "Spawn a mutated beast",
	WonderPromptKey = Enum.KeyCode.P,
	WonderBiome = "Swamp",
	StarPromptText = "Call a star",
	StarPromptKey = Enum.KeyCode.H,
})

return DevTools
