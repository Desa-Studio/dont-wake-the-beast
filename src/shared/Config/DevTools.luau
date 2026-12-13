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
}

local DevTools: DevToolsConfig = table.freeze({
	TestUniverseId = 10785900567,
	TrialSpecies = "meadow_common",
	PromptText = "Add a beast",
	PromptObjectText = "Dev trial",
	PromptKey = Enum.KeyCode.B,
	PromptGamepadKey = Enum.KeyCode.DPadUp,
})

return DevTools
