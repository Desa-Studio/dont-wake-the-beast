--!strict
-- Tests for BeastFsm: the allowed state transitions of a beast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastFsm = require(ReplicatedStorage.Shared.Rules.BeastFsm)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type State = Beast.State
type Event = Beast.Event

local STATES: { State } = { "Sleeping", "Carried", "Loose", "Penned", "Gone" }
local EVENTS: { Event } = {
	"Captured",
	"Delivered",
	"Escaped",
	"Caught",
	"Expired",
	"Cancelled",
	"Respawned",
	"Vanished",
}

local ALLOWED: { [string]: State } = {
	["Sleeping:Captured"] = "Carried",
	["Sleeping:Vanished"] = "Gone",
	["Carried:Delivered"] = "Penned",
	["Carried:Escaped"] = "Loose",
	["Carried:Cancelled"] = "Gone",
	["Loose:Caught"] = "Carried",
	["Loose:Expired"] = "Gone",
	["Gone:Respawned"] = "Sleeping",
}

describe("BeastFsm", function()
	it("moves a Sleeping beast to Carried when it is Captured", function()
		expect(BeastFsm.next("Sleeping", "Captured")).toBe("Carried")
	end)

	it("moves a Carried beast to Penned when it is Delivered", function()
		expect(BeastFsm.next("Carried", "Delivered")).toBe("Penned")
	end)

	it("moves a Carried beast to Loose when it Escaped", function()
		expect(BeastFsm.next("Carried", "Escaped")).toBe("Loose")
	end)

	it("moves a Carried beast to Gone when the trip is Cancelled", function()
		expect(BeastFsm.next("Carried", "Cancelled")).toBe("Gone")
	end)

	it("moves a Loose beast to Carried when it is Caught", function()
		expect(BeastFsm.next("Loose", "Caught")).toBe("Carried")
	end)

	it("moves a Loose beast to Gone when it Expired", function()
		expect(BeastFsm.next("Loose", "Expired")).toBe("Gone")
	end)

	it("moves a Gone beast to Sleeping when it Respawned", function()
		expect(BeastFsm.next("Gone", "Respawned")).toBe("Sleeping")
	end)

	it("lets a sleeping beast vanish and nothing else", function()
		expect(BeastFsm.next("Sleeping", "Vanished")).toBe("Gone")
		for _, state in STATES do
			if state ~= "Sleeping" then
				expect(BeastFsm.next(state, "Vanished")).toBeNil()
			end
		end
	end)

	it("returns nil for every pair that is not in the table", function()
		for _, state in STATES do
			for _, event in EVENTS do
				local expected = ALLOWED[`{state}:{event}`]
				if expected == nil then
					expect(BeastFsm.next(state, event)).toBeNil()
				end
			end
		end
	end)
end)
