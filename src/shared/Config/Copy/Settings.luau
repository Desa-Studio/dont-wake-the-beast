--!strict
-- Settings: the texts of the settings panel (decision D98; the pajamas, spec 012, AL).

return table.freeze({
	Sound = "Sound",
	Music = "Music",
	Effects = "Beast effects",
	Pajamas = "Pajamas",
	Vibration = "Vibration",
	-- Beside the lock of the pajamas, until the first rebirth.
	Locked = "Rebirth to earn them!",
	-- What a switch says of itself.
	On = "On",
	Off = "Off",
	-- Each choice of effects, by its name in Types/Settings, and the line under them while it is chosen.
	Choices = table.freeze({ Auto = "Auto", High = "High", Low = "Low" }),
	Hints = table.freeze({
		Auto = "Auto picks the best for your device.",
		High = "All the sparkles!",
		Low = "Fewer effects, smoother game.",
	}),
	-- The line of Auto while it means Low: a phone starts there, and a slow device goes down to it.
	AutoLow = "Auto picked Low to keep it smooth.",
})
