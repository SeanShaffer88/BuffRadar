-- Loaded only by the shipped Forever TOC, before the shared data and settings.
local _, ns = ...
ns.ForeverInterface = 16001
-- Interfaces this package is verified on. A client interface bump adds one
-- entry here after a field check. Data.lua keeps the addon working with a
-- warning on a newer 1.x interface instead of disabling casting outright.
ns.ForeverInterfaces = { [16001] = true }
