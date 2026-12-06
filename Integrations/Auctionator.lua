local _, ns = ...
local Compat, Prices, SelfTest = ns.Compat, ns.Prices, ns.SelfTest

-- Auction prices from Auctionator, through its API v1 (checked with
-- Auctionator 341): GetAuctionPriceByItemLink(callerID, itemLink) returns the
-- last scanned price of one item in copper, or nil; it raises an error for a
-- caller ID that is not a string or a link that is not a string, and returns
-- nil before its database has loaded. Auctionator has no callback for new
-- prices.
--
-- Used whenever the function is there, whichever addon put it there: another
-- price database may offer the same calls under Auctionator's name. A call
-- that raises an error turns the integration off until the next login; the
-- self-test shows the error, and prices come from another source or from
-- merchants.
ns.Integrations = ns.Integrations or {}
local Integration = {}
ns.Integrations.Auctionator = Integration

local ADDON = "Auctionator"
local CALLER = "Lootoman"
-- Its key in the choice of where auction prices come from, and its name.
Integration.KEY = "auctionator"
Integration.NAME = "Auctionator"
-- Where to get it: the game cannot open it, so the options page copies it.
Integration.ADDRESS = "https://www.curseforge.com/wow/addons/auctionator"

local failure

local function api()
	local addon = Auctionator
	local v1 = type(addon) == "table" and type(addon.API) == "table" and addon.API.v1
	if type(v1) == "table" and type(v1.GetAuctionPriceByItemLink) == "function" then
		return v1
	end
	return nil
end

-- "working" (API v1 is there, whatever addon offers it), "noApi" (Auctionator
-- loaded without it), "missing", or "failed" and the error.
function Integration.State()
	if failure then
		return "failed", failure
	elseif api() then
		return "working"
	elseif Compat.IsAddOnLoaded(ADDON) then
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

-- The auction price of one item, in copper, or nil.
function Integration.Price(link)
	if Integration.State() ~= "working" or type(link) ~= "string" then
		return nil
	end
	local ok, price = pcall(api().GetAuctionPriceByItemLink, CALLER, link)
	if not ok then
		failure = tostring(price)
		ns.Debug("Auctionator: its price call failed, auction prices are off: " .. failure)
		return nil
	end
	if type(price) == "number" and price >= 0 then
		return math.floor(price)
	end
	return nil
end

Prices.AddAuctionSource(Integration)

SelfTest.AddReport(function()
	local state, problem = Integration.State()
	local texts = {
		missing = "not installed",
		noApi = "loaded, but without API v1: prices come from merchants",
		working = Compat.IsAddOnLoaded(ADDON) and "working" or "working (API v1 without the Auctionator addon)",
	}
	return "Auctionator: " .. (texts[state] or ("off after an error: " .. tostring(problem)))
end)
