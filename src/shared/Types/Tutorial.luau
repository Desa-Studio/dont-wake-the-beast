--!strict
-- Tutorial: the shared types of the seven steps of the first session (decision D90): the facts the
-- server sees, the goal it shows and what the module offers its peers on each side.
local Beast = require(script.Parent.Beast)
local Goal = require(script.Parent.Goal)
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

-- What moves the tutorial, one per step.
export type Fact =
	"captured"
	| "delivered"
	| "collected"
	| "uncommon"
	| "trained"
	| "rare"
	| "upgraded"

-- `golden` is no step: it comes after the last one, for who has just done it (TutorialRules.awaitsGolden).
export type Goal =
	"capture"
	| "deliver"
	| "collect"
	| "uncommon"
	| "train"
	| "rare"
	| "bring"
	| "upgrade"
	| "golden"

-- State key `tutorial`: the step in course, 1 to 7, or the last one while a golden beast waits, and where to go;
-- `at` is nil while no beast of the species it asks for sleeps.
export type TutorialView = {
	read step: number,
	read goal: Goal,
	read at: { read x: number, read z: number }?,
}

-- What the tutorial offers its peers. The session type comes as `S`, as in Types/Economy.
export type TutorialApi<S> = {
	-- The steps done, 0 to 7.
	read stepOf: (session: S) -> number,
	-- Whether they still do its steps, with the golden beast that comes right after them, or did them another day and
	-- only that beast waits; nil for nothing.
	read follows: (session: S) -> "steps" | "golden" | nil,
	-- Lays a beast near for that player alone and returns its id, which who asks for it keeps to take it away; nil
	-- without a plot or without room.
	read layNear: (session: S, lay: Goal.Lay) -> string?,
	-- Fires with 0 once the player of a new profile sees the game, then with each step done.
	read StepDone: Signal<S, number>,
}

-- Which beasts will do for who is led to one: of `biome`, or of any open one, and only an Epic; or, of those
-- that are Easy for them now, only one of `species`, of `rarity` or better or with a mutation. A
-- Legendary is Easy for nobody: with its `species`, any that is not too heavy will do.
export type Wanted = {
	read biome: string?,
	read isEpic: boolean?,
	read species: string?,
	-- The place of the one beast that will do, whatever it is: nothing else of this counts then.
	read spot: { read x: number, read z: number }?,
	-- Where the one of `species` sleeps, when the server says so.
	read at: { read x: number, read z: number }?,
	read rarity: Beast.Rarity?,
	read isMutant: boolean?,
	-- The size of the one of `species`, when only that will do.
	read size: Beast.Size?,
	-- Which giant, for who is led to one.
	read giant: string?,
}

-- Where the player is sent by what the line of goals asks for, and what will do there. `isGuided`: the arrow leads there;
-- it does not where it is done in a window or something else guides. `goal`: the Id of the goal in course then.
export type Sending = {
	read place: Goal.Place,
	read wanted: Wanted,
	read isGuided: boolean,
	read goal: string?,
}

-- What a client's tutorial controller reads; ClientContext wraps it.
export type TutorialViewApi = {
	-- The step in course, or nil while there is no tutorial.
	read view: () -> TutorialView?,
	-- Whether, before another Rare, the player has to go home to refill their Calm: the arrow leads
	-- there and the hint says so. Only the client's: the step in course is still the server's.
	read isRefilling: () -> boolean,
	-- Whether the arrow in the world is taken: by the step in course, by a player who asked for the way or by what
	-- calls them by itself: their goal, a giant or the first visit of the night peddler.
	read isLeading: () -> boolean,
	-- Whether it leads where the player asked to go.
	read isAsked: () -> boolean,
	-- Whether it leads anywhere but to the giant that wakes up: the bar of that one has an arrow of its own.
	read isElsewhere: () -> boolean,
	-- Points the arrow at the nearest sleeping beast for a while, for a player who asks where to go once
	-- the tutorial is over; in the tutorial the arrow already leads somewhere.
	read leadToBeast: () -> (),
	-- The same for any place where a goal is done (spec 006): the nearest sleeping beast of those that are
	-- wanted, the player's own treadmill, the circle of one of their stands or a giant. It ends when they get what
	-- they came for: a beast in their arms, the treadmill or a window, by the beast they were led to, or once
	-- `isDone` says that there is nothing left to do there.
	read leadTo: (place: Goal.Place, wanted: Wanted?, isDone: (() -> boolean)?) -> (),
	-- Whether one of the beasts that are wanted sleeps in sight, which is where `leadTo` would lead.
	read sees: (wanted: Wanted) -> boolean,
	-- Fires when either of the first two changed.
	read Changed: Signal<TutorialView?>,
	-- Fires when the beast of a kind that the player was led to is lost, with whether another player took it.
	read Lost: Signal<boolean>,
}

return {}
