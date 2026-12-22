--!strict
-- Analytics: the name of the currency in the economy events and how long collects are added up
-- before one event carries them all (decision D91).

export type AnalyticsConfig = { read Currency: string, read BatchSeconds: number }

local Analytics: AnalyticsConfig = table.freeze({ Currency = "Coins", BatchSeconds = 60 })

return Analytics
