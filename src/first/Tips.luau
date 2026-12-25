--!strict
-- Tips: the useful lines of what covers the screen while the game comes (S of spec 010): one of them goes under its
-- hush. They are here in the three languages of the game, and not in Config/Copy and its table of translations,
-- because neither has come yet.
local frozen = table.freeze

export type Tip = { read en: string, read es: string, read pt: string }

-- What is said is true in the game: Sprint doubles a bump, the night of Config/Night, the coins of a pen while its
-- owner is away, the sizes and what a friend may calm.
local LIST: { Tip } = {
	frozen({ en = "Walk, don't run!", es = "¡Camina, no corras!", pt = "Ande, não corra!" }),
	frozen({
		en = "Carts carry more beasts!",
		es = "¡Un carrito lleva más bestias!",
		pt = "Um carrinho leva mais feras!",
	}),
	frozen({
		en = "Your beasts earn while you're away!",
		es = "¡Tus bestias ganan mientras no estás!",
		pt = "Suas feras rendem enquanto você está fora!",
	}),
	frozen({
		en = "Night falls every 5 minutes!",
		es = "¡Cada 5 minutos cae la noche!",
		pt = "A noite cai a cada 5 minutos!",
	}),
	frozen({
		en = "BIG beasts make more coins!",
		es = "¡Las bestias GRANDES dan más monedas!",
		pt = "Feras GRANDES rendem mais moedas!",
	}),
	frozen({
		en = "Friends can calm your beast!",
		es = "¡Un amigo puede calmar a tu bestia!",
		pt = "Um amigo pode acalmar sua fera!",
	}),
}
table.freeze(LIST)

local Tips = {}

Tips.List = LIST

-- The tip that `chance`, from 0 to 1, picks, for a player of `locale`, such as "es-mx": in English for those who
-- speak something else.
function Tips.of(locale: string, chance: number): string
	local tip = LIST[math.min(math.floor(chance * #LIST) + 1, #LIST)]
	local language = string.match(string.lower(locale), "^%a+")
	return if language == "es" then tip.es elseif language == "pt" then tip.pt else tip.en
end

return Tips
