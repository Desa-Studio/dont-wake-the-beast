--!strict
-- DevTools: where the development shortcuts exist and what they show. They are for trials of
-- the game in Studio and in the test universe; a published server of any other universe has none.

export type DevToolsConfig = {
	-- The universe of docs/entorno.md where a published server keeps the shortcuts.
	read TestUniverseId: number,
	-- The species of the beast the shortcut adds to a profile.
	read TrialSpecies: string,
	read PromptText: string,
	read PromptObjectText: string,
	-- A prompt in range takes its key before the game's own actions see it, so these stay clear
	-- of the keys of Config/Input.
	read PromptKey: Enum.KeyCode,
	read PromptGamepadKey: Enum.KeyCode,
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
}

local DevTools: DevToolsConfig = table.freeze({
	TestUniverseId = 10785900567,
	TrialSpecies = "meadow_common",
	PromptText = "Add a beast",
	PromptObjectText = "Dev trial",
	PromptKey = Enum.KeyCode.B,
	PromptGamepadKey = Enum.KeyCode.DPadUp,
	CoinsPromptText = "Add 10,000 coins",
	TrialCoins = 10000,
	CoinsPromptKey = Enum.KeyCode.N,
	CoinsPromptGamepadKey = Enum.KeyCode.DPadDown,
	SpeedPromptText = "Add 5,000 Speed",
	TrialSpeed = 5000,
	SpeedPromptKey = Enum.KeyCode.M,
	SpeedPromptGamepadKey = Enum.KeyCode.DPadRight,
})

return DevTools
