--!strict
-- NetClient: what the client's end of the network offers its peers; ClientContext wraps it.
local Context = require(script.Parent.Context)
local Invite = require(script.Parent.Invite)
local Packages = require(script.Parent.Packages)
local Shop = require(script.Parent.Shop)
local Trip = require(script.Parent.Trip)

type Signal<T...> = Packages.Signal<T...>

export type NetClientApi = {
	read request: (name: string, args: Context.ActionArgs?) -> Context.ActionResult,
	-- The same under an `opId` of the caller, who may repeat it; also returns whether the server answered.
	read send: (
		name: string,
		args: Context.ActionArgs?,
		opId: string
	) -> (Context.ActionResult, boolean),
	-- Fires with each notice the server sent about the local player's trip, once checked.
	read Noticed: Signal<Trip.Notice>,
	-- Fires with each notice about something the player bought, once checked.
	read PurchaseNoticed: Signal<Shop.PurchaseNotice>,
	-- Fires with each notice that a friend counted, once checked.
	read InviteNoticed: Signal<Invite.InviteNotice>,
}

return {}
