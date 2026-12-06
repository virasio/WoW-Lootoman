local Loader = require("tests.helpers.loader")

-- Prices, and Auctionator in the four states an integration can be in.
describe("prices", function()
	local ns, Prices, Test, calls

	local CLOTH = { itemID = 2589, link = "item:2589", count = 20 }
	local SWORD = { itemID = 1000, link = "item:1000", count = 1 }
	local JUNK = { itemID = 2000, link = "item:2000", count = 3 }
	local QUEST = { itemID = 3000, link = "item:3000", count = 1, noValue = true }

	-- Auctionator's API v1 as Auctionator 341 has it: prices by link, and the
	-- same checks of its arguments.
	local function installAuctionator(prices)
		calls = {}
		rawset(_G, "Auctionator", { API = { v1 = {
			GetAuctionPriceByItemLink = function(callerID, itemLink)
				if type(callerID) ~= "string" or callerID == "" then
					error("Invalid callerID. Use the name of your add-on.")
				end
				if type(itemLink) ~= "string" then
					error("Usage Auctionator.API.v1.GetAuctionPriceByItemLink(string, string)")
				end
				calls[#calls + 1] = { callerID, itemLink }
				return prices[itemLink]
			end,
		} } })
		Test.state.addons.Auctionator = true
	end

	local function report()
		for _, line in ipairs((ns.SelfTest.Run())) do
			local found = line:match("Auctionator: .*")
			if found then
				return found
			end
		end
	end

	before_each(function()
		rawset(_G, "Auctionator", nil)
		rawset(_G, "TSM_API", nil)
		calls = {}
		ns = Loader.Start(Loader.LoadAddon())
		Prices, Test = ns.Prices, ns.Compat.Test
		Test.SetItems({
			[2589] = { name = "Linen Cloth", sellPrice = 13 },
			[1000] = { name = "Sword", sellPrice = 5000 },
			[2000] = { name = "Broken Tooth", sellPrice = 7 },
			[3000] = { name = "Letter", sellPrice = 0 },
		})
	end)

	after_each(function()
		rawset(_G, "Auctionator", nil)
	end)

	it("from a merchant are the stack's price, and none for an item no merchant buys", function()
		assert.same({ 260, 5000, 21 }, { Prices.Vendor(CLOTH), Prices.Vendor(SWORD), Prices.Vendor(JUNK) })
		assert.is_nil(Prices.Vendor(QUEST))
		assert.is_nil(Prices.Vendor({ itemID = 4000, link = "item:4000", count = 1 }))
	end)

	describe("with Auctionator", function()
		it("not installed come from merchants", function()
			assert.same({ nil, 260 }, { Prices.Auction(CLOTH), Prices.Worth(CLOTH) })
			assert.equals("Auctionator: not installed", report())
		end)

		it("loaded without its API come from merchants", function()
			Test.state.addons.Auctionator = true
			rawset(_G, "Auctionator", { API = {} })
			assert.same({ nil, 260 }, { Prices.Auction(CLOTH), Prices.Worth(CLOTH) })
			assert.matches("without API v1", report())
		end)

		it("working are the better of the merchant's and the auction's after its cut", function()
			installAuctionator({ ["item:2589"] = 100, ["item:1000"] = 4000 })
			assert.same({ 2000, 1900, 5000, 21 }, { Prices.Auction(CLOTH), Prices.Worth(CLOTH), Prices.Worth(SWORD), Prices.Worth(JUNK) })
			assert.same({ "Lootoman", "item:2589" }, calls[1])
			assert.equals("Auctionator: working", report())
		end)

		it("come from another addon that offers Auctionator's API v1, without Auctionator itself", function()
			installAuctionator({ ["item:2589"] = 100 })
			Test.state.addons.Auctionator = nil
			assert.same({ 2000, 1900 }, { Prices.Auction(CLOTH), Prices.Worth(CLOTH) })
			assert.is_true(ns.Integrations.Auctionator.Installed())
			assert.equals("Auctionator: working (API v1 without the Auctionator addon)", report())
		end)

		it("working give a bound item no auction price, as it cannot be sold there", function()
			installAuctionator({ ["item:1000"] = 900000 })
			local bound = { itemID = 1000, link = "item:1000", count = 1, bound = true }
			assert.same({ nil, 5000 }, { Prices.Auction(bound), Prices.Worth(bound) })
			assert.same({}, calls)
		end)

		it("raising an error come from merchants until the next login, and the self-test says why", function()
			installAuctionator({})
			rawget(_G, "Auctionator").API.v1.GetAuctionPriceByItemLink = function()
				error("database is broken")
			end
			assert.same({ nil, 260 }, { Prices.Auction(CLOTH), Prices.Worth(CLOTH) })
			assert.matches("off after an error: .*database is broken", report())
			-- No more calls after the error.
			rawget(_G, "Auctionator").API.v1.GetAuctionPriceByItemLink = function()
				calls[#calls + 1] = "called"
				return 1
			end
			assert.is_nil(Prices.Auction(CLOTH))
			assert.same({}, calls)
			assert.same({}, Test.state.errors)
		end)
	end)

	-- TSM's API as TradeSkillMaster v4.15.9 has it: an item string for a link,
	-- a source's value for an item string, and the same checks of their
	-- arguments.
	local function installTSM(prices)
		calls = calls or {}
		rawset(_G, "TSM_API", {
			ToItemString = function(item)
				if type(item) ~= "string" then
					error("Invalid 'item' argument type (expected string)")
				end
				return "i:" .. item:match("item:(%d+)")
			end,
			GetCustomPriceValue = function(price, itemString)
				if type(price) ~= "string" or type(itemString) ~= "string" then
					error("Invalid argument type")
				end
				calls[#calls + 1] = { price, itemString }
				return (prices[itemString] or {})[price]
			end,
		})
		Test.state.addons.TradeSkillMaster = true
	end

	local function line(name)
		for _, found in ipairs((ns.SelfTest.Run())) do
			if found:match("^" .. name .. ": ") then
				return found
			end
		end
	end

	describe("with TSM", function()
		after_each(function()
			rawset(_G, "TSM_API", nil)
		end)

		it("not installed come from merchants", function()
			assert.same({ nil, 260, false }, { Prices.Auction(CLOTH), Prices.Worth(CLOTH), ns.Integrations.TSM.Installed() })
			assert.equals("TSM: not installed", line("TSM"))
		end)

		it("loaded without its API come from merchants", function()
			Test.state.addons.TradeSkillMaster = true
			rawset(_G, "TSM_API", { ToItemString = function() return "i:1" end })
			assert.same({ nil, 260, false }, { Prices.Auction(CLOTH), Prices.Worth(CLOTH), ns.Integrations.TSM.Installed() })
			assert.matches("without TSM_API", line("TSM"))
		end)

		it("come from another addon that offers TSM_API, without TradeSkillMaster itself", function()
			installTSM({ ["i:2589"] = { DBMarket = 100 } })
			Test.state.addons.TradeSkillMaster = nil
			assert.same({ 2000, "TSM" }, { Prices.Auction(CLOTH) })
			assert.same({ true, "TSM: working (TSM_API without the TradeSkillMaster addon)" }, { ns.Integrations.TSM.Installed(), line("TSM") })
		end)

		it("working are its market value, else its minimum buyout, after the auction's cut", function()
			installTSM({ ["i:2589"] = { DBMarket = 100, DBMinBuyout = 80 }, ["i:1000"] = { DBMinBuyout = 4000 } })
			assert.same({ 2000, "TSM" }, { Prices.Auction(CLOTH) })
			assert.same({ 1900, 5000, 4000 }, { Prices.Worth(CLOTH), Prices.Worth(SWORD), (Prices.Auction(SWORD)) })
			assert.same({ "DBMarket", "i:2589" }, calls[1])
			assert.same({ true, "TSM: working" }, { ns.Integrations.TSM.Installed(), line("TSM") })
		end)

		it("raising an error come from elsewhere until the next login, and the self-test says why", function()
			installTSM({})
			rawget(_G, "TSM_API").GetCustomPriceValue = function()
				error("AuctionDB is broken")
			end
			assert.same({ nil, 260 }, { Prices.Auction(CLOTH), Prices.Worth(CLOTH) })
			assert.matches("off after an error: .*AuctionDB is broken", line("TSM"))
			-- Still installed: the choice of source stays.
			assert.is_true(ns.Integrations.TSM.Installed())
			rawget(_G, "TSM_API").GetCustomPriceValue = function()
				calls[#calls + 1] = "called"
				return 1
			end
			assert.is_nil(Prices.Auction(CLOTH))
			assert.same({}, calls)
			assert.same({}, Test.state.errors)
		end)
	end)

	describe("with Auctionator and TSM", function()
		after_each(function()
			rawset(_G, "TSM_API", nil)
		end)

		it("come first from the source the profile chooses, then the other, then the merchant", function()
			installAuctionator({ ["item:2589"] = 100 })
			installTSM({ ["i:2589"] = { DBMarket = 120 }, ["i:1000"] = { DBMarket = 9000 } })
			-- Auctionator by default.
			assert.same({ 2000, "Auctionator" }, { Prices.Auction(CLOTH) })
			-- Auctionator has no price for the sword: TSM's.
			assert.same({ 9000, "TSM" }, { Prices.Auction(SWORD) })
			ns.Storage:Set("Junk", "priceSource", "tsm")
			assert.same({ 2400, "TSM" }, { Prices.Auction(CLOTH) })
			-- Neither prices the tooth: the merchant's.
			assert.same({ nil, 21 }, { Prices.Auction(JUNK), Prices.Worth(JUNK) })
			-- In a profile text, a source this version knows.
			local junk = ns.Modules:Get("Junk")
			assert.same({ true, false }, { junk:Validate("priceSource", "tsm"), junk:Validate("priceSource", "ebay") })
		end)
	end)

	it("may change after the auction house closes", function()
		local changed = 0
		ns.Bus:On("PricesChanged", "test", function() changed = changed + 1 end)
		Prices.Auction(CLOTH)
		Test.FireEvent("AUCTION_HOUSE_CLOSED")
		assert.equals(1, changed)
	end)
end)
