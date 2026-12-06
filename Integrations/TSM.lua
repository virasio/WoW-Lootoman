local _, ns = ...
local Compat, Prices, SelfTest = ns.Compat, ns.Prices, ns.SelfTest

-- Auction prices from TradeSkillMaster, through its public API, the global
-- TSM_API (checked with TradeSkillMaster v4.15.9): ToItemString(item) gives
-- TSM's item string of an item link, or nil; GetCustomPriceValue(price,
-- itemString) gives the value of a price source for one item in copper, or
-- nil and why not. Both raise an error for an argument of the wrong type. The
-- price is AuctionDB's market value (DBMarket), else its minimum buyout
-- (DBMinBuyout); the auction house's cut comes off later, as with every
-- source (Prices.Worth).
--
-- Used whenever both functions are there, whichever addon put them there:
-- another price database may offer the same API. A call that raises an error
-- turns the integration off until the next login; the self-test shows the
-- error, and prices come from another source or from merchants.
ns.Integrations = ns.Integrations or {}
local Integration = {}
ns.Integrations.TSM = Integration

Integration.ADDON = "TradeSkillMaster"
-- Its key in the choice of where auction prices come from, and its name.
Integration.KEY = "tsm"
Integration.NAME = "TSM"
Integration.SOURCES = { "DBMarket", "DBMinBuyout" }

local failure

local function api()
	local tsm = TSM_API
	if type(tsm) == "table" and type(tsm.ToItemString) == "function" and type(tsm.GetCustomPriceValue) == "function" then
		return tsm
	end
	return nil
end

-- "working" (its API is there, whatever addon offers it), "noApi" (loaded
-- without it), "missing", or "failed" and the error.
function Integration.State()
	if failure then
		return "failed", failure
	elseif api() then
		return "working"
	elseif Compat.IsAddOnLoaded(Integration.ADDON) then
		return "noApi"
	end
	return "missing"
end

-- Whether it is installed as a source of prices: loaded with its API, even
-- if an error turned it off since.
function Integration.Installed()
	local state = Integration.State()
	return state == "working" or state == "failed"
end

local function fail(problem)
	failure = tostring(problem)
	ns.Debug("TSM: its price call failed, its auction prices are off: " .. failure)
end

-- The auction price of one item, in copper, or nil.
function Integration.Price(link)
	local tsm = Integration.State() == "working" and api() or nil
	if not tsm or type(link) ~= "string" then
		return nil
	end
	local ok, itemString = pcall(tsm.ToItemString, link)
	if not ok then
		fail(itemString)
		return nil
	elseif type(itemString) ~= "string" then
		return nil
	end
	for _, source in ipairs(Integration.SOURCES) do
		local fine, price = pcall(tsm.GetCustomPriceValue, source, itemString)
		if not fine then
			fail(price)
			return nil
		end
		if type(price) == "number" and price > 0 then
			return math.floor(price)
		end
	end
	return nil
end

Prices.AddAuctionSource(Integration)

SelfTest.AddReport(function()
	local state, problem = Integration.State()
	local texts = {
		missing = "not installed",
		noApi = "loaded, but without TSM_API: no prices from it",
		working = Compat.IsAddOnLoaded(Integration.ADDON) and "working" or "working (TSM_API without the TradeSkillMaster addon)",
	}
	return "TSM: " .. (texts[state] or ("off after an error: " .. tostring(problem)))
end)
