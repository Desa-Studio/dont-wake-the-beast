--!strict
-- Packages: the exported types of the Wally packages, under a name the analyzer can resolve.
-- Wally's link files (Packages/Signal.lua) return the package but drop its exported types, so
-- `Signal.Signal<T>` is unknown through them. The types are read here from each package's own
-- module: this is the one file that names a package version, and the gate fails here when
-- wally.toml moves to another one. The values still come from `ReplicatedStorage.Packages.<Name>`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Index = ReplicatedStorage.Packages._Index
local SignalPackage = require(Index["sleitnick_signal@2.0.3"].signal)
local TrovePackage = require(Index["sleitnick_trove@1.8.0"].trove)

export type Signal<T...> = SignalPackage.Signal<T...>

-- What `Signal:Connect` returns; a screen puts it in its trove.
export type Connection = SignalPackage.Connection

export type Trove = TrovePackage.Trove

return {}
