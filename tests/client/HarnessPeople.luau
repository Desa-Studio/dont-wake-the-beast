--!strict
-- HarnessPeople: the players of the server for ClientHarness: who there is and where their characters are.

-- The fields of ClientHarness.Harness it reads.
type People = {
	roots: { [number]: BasePart },
	lookups: number,
	players: { [number]: Instance },
}

local HarnessPeople = {}

-- The root of each player, counting how often it is asked for.
function HarnessPeople.rootsOf(people: People): (userId: number) -> BasePart?
	return function(userId: number): BasePart?
		people.lookups += 1
		return people.roots[userId]
	end
end

-- Every player there is now.
function HarnessPeople.playersOf(people: People): () -> { [number]: Instance }
	return function(): { [number]: Instance }
		return people.players
	end
end

return HarnessPeople
