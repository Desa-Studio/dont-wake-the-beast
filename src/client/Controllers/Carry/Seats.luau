--!strict
-- Seats: where a carried beast sits when the server put it in a slot of its carrier's cart. Only Follow
-- uses it.
local CollectionService = game:GetService("CollectionService")

local CART_TAG = "Cart"

local Seats = {}

-- The slot of a cart the server shows for `model`, or nil for one in the arms.
function Seats.slotOf(model: Model): number?
	local value = model:GetAttribute("CartSlot")
	return if type(value) == "number" then value else nil
end

-- The attachment of `slot` on the body of the cart of `carrier`, or nil without a slot, while the beast is
-- in the arms, or while the cart has not reached this client.
function Seats.find(carrier: number, slot: number?): Attachment?
	if slot == nil then
		return nil
	end
	for _, cart in CollectionService:GetTagged(CART_TAG) do
		local body = if cart:GetAttribute("OwnerUserId") == carrier
			then cart:FindFirstChild("Body")
			else nil
		local seat = if body then body:FindFirstChild(`Slot{slot}`) else nil
		if seat and seat:IsA("Attachment") then
			return seat
		end
	end
	return nil
end

-- The body `seat` is on, while that body is still in the world.
function Seats.bodyOf(seat: Attachment?): BasePart?
	local body = if seat then seat.Parent else nil
	return if body and body:IsA("BasePart") and body.Parent then body else nil
end

return Seats
