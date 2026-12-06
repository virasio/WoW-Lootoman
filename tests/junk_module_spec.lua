local Loader = require("tests.helpers.loader")
local SettingsAPI = require("tests.mocks.SettingsAPI")

describe("Junk module", function()
	local ns, Junk, log

	-- A part that records its lifecycle and listens through the module.
	local function part(name)
		return {
			Enable = function()
				log[#log + 1] = "enable " .. name
				Junk.ListenEvent("MERCHANT_SHOW", function(event) log[#log + 1] = name .. " " .. event end)
				Junk.Listen("MarksChanged", function(message, itemID) log[#log + 1] = ("%s %s %s"):format(name, message, itemID) end)
			end,
			Disable = function()
				log[#log + 1] = "disable " .. name
			end,
		}
	end

	before_each(function()
		ns = Loader.LoadAddon()
		Junk, log = ns.Modules:Get("Junk"), {}
	end)

	it("starts its parts in order and stops them in reverse", function()
		Junk.AddPart(part("first"))
		Junk.AddPart(part("second"))
		Loader.Start(ns)
		ns.Modules:SetEnabled("Junk", false)
		assert.same({ "enable first", "enable second", "disable second", "disable first" }, log)
	end)

	it("hands events and messages to every part that listens, while it is on", function()
		Junk.AddPart(part("first"))
		Junk.AddPart(part("second"))
		Loader.Start(ns)
		log = {}
		ns.Compat.Test.FireEvent("MERCHANT_SHOW")
		ns.Marks.Set(42, "junk")
		assert.same({ "first MERCHANT_SHOW", "second MERCHANT_SHOW", "first MarksChanged 42", "second MarksChanged 42" }, log)
		ns.Modules:SetEnabled("Junk", false)
		log = {}
		ns.Compat.Test.FireEvent("MERCHANT_SHOW")
		ns.Marks.Set(43, "junk")
		assert.same({}, log)
		assert.same({}, ns.Bus:GetEvents(Junk))
	end)

	it("stops the other parts when one fails to stop, and reports it", function()
		Junk.AddPart(part("first"))
		Junk.AddPart({ Enable = function() end, Disable = function() error("broken part") end })
		Loader.Start(ns)
		ns.Modules:SetEnabled("Junk", false)
		assert.same("disable first", log[#log])
		assert.matches("broken part", ns.Compat.Test.state.errors[1])
	end)

	it("has a switch on the main page after fast autoloot, the junk list's button under it, then its choices", function()
		SettingsAPI.Install()
		ns = Loader.Start(Loader.LoadAddon({ skip = {} }))
		local texts = {}
		for _, entry in ipairs(ns.SettingsPanel.main.items) do
			texts[#texts + 1] = tostring(entry.text)
		end
		assert.is_true(table.concat(texts, "|"):find("Enable Junk Management|Suggestions about quests are better with QuestieDB, which knows every quest an item is for.|Auction prices come with Auctionator, which is not installed.|Edit the Junk List|Loot Window Button|Style|Bag Window Button|At Merchants|Auction Prices|Suggestions|Quest Done|Leftovers from Quests", 1, true) ~= nil)
		-- Fast autoloot's last item is the box of the game's Auto Loot settings;
		-- a divider between the two.
		assert.is_true(table.concat(texts, "|"):find("Confirm Bind%-on%-Pickup Items when Alone||nil|Enable Junk Management") ~= nil)
		local junk = ns.Modules:Get("Junk")
		assert.same({ "full", "large", "window", true }, { junk:Get("tossButton"), junk:Get("tossStyle"), junk:Get("selling"), junk:IsActive() })
		-- Turned off, everything under it is greyed out.
		local page = ns.SettingsPanel.main
		local function item(text)
			for _, entry in ipairs(page.items) do
				if entry.text == text then
					return entry.region
				end
			end
		end
		ns.Modules:SetEnabled("Junk", false)
		page:Refresh()
		assert.same({ false, false }, { item("Edit the Junk List").enabled, ns.Modules:Get("Junk"):IsActive() })
	end)

	describe("the QuestieDB suggestion", function()
		local function page(withQuestieDB)
			SettingsAPI.Install()
			ns = Loader.LoadAddon({ skip = {} })
			if withQuestieDB then
				rawset(_G, "LibQuestieDB", { RequireContract = function() return true end, Item = { relatedQuests = function() end } })
				ns.Compat.Test.state.addons.QuestieDB = true
			end
			Loader.Start(ns)
			local found = {}
			for _, entry in ipairs(ns.SettingsPanel.main.items) do
				if entry.text then
					found[entry.text] = entry
				end
			end
			return found
		end

		after_each(function()
			rawset(_G, "LibQuestieDB", nil)
		end)

		local SUGGESTION = "Suggestions about quests are better with QuestieDB, which knows every quest an item is for."

		it("says in a frame under the switch that quests are better with QuestieDB, and copies its address", function()
			local items = page(false)
			assert.is_nil(items["Enable Junk Management"].region.note)
			local box = items[SUGGESTION]
			assert.same({ "suggestion", true, "Copy the QuestieDB Address" }, { box.kind, box.visible(), box.region.button.text })
			local copy = box.region.button
			copy.scripts.OnClick(copy)
			local dialog = rawget(_G, ns.SettingsPanel.COPY_NAME)
			assert.same({ true, "https://www.curseforge.com/wow/addons/questiedb" }, { dialog:IsShown(), dialog.box:GetText() })
			-- Typing changes nothing.
			dialog.box:SetText("x")
			dialog.box.scripts.OnTextChanged(dialog.box, true)
			assert.equals("https://www.curseforge.com/wow/addons/questiedb", dialog.box:GetText())
		end)

		it("is not there while QuestieDB works", function()
			local items = page(true)
			assert.is_false(items[SUGGESTION].visible())
		end)
	end)

	describe("where auction prices come from", function()
		local function page(addons)
			-- Only the addons asked for: a page made before leaves its globals.
			rawset(_G, "Auctionator", nil)
			rawset(_G, "TSM_API", nil)
			SettingsAPI.Install()
			ns = Loader.LoadAddon({ skip = {} })
			if addons.auctionator then
				rawset(_G, "Auctionator", { API = { v1 = { GetAuctionPriceByItemLink = function() end } } })
				ns.Compat.Test.state.addons.Auctionator = true
			end
			if addons.tsm then
				rawset(_G, "TSM_API", { ToItemString = function() end, GetCustomPriceValue = function() end })
				ns.Compat.Test.state.addons.TradeSkillMaster = true
			end
			Loader.Start(ns)
			local found = {}
			for _, entry in ipairs(ns.SettingsPanel.main.items) do
				if entry.text then
					found[entry.text] = entry
				end
			end
			return found
		end

		after_each(function()
			rawset(_G, "Auctionator", nil)
			rawset(_G, "TSM_API", nil)
		end)

		local SUGGESTION = "Auction prices come with Auctionator, which is not installed."

		local function shown(items)
			return { items[SUGGESTION].visible(), items["Auction Prices"].visible() }
		end

		it("suggests Auctionator with neither installed, and copies its address", function()
			local items = page({})
			assert.same({ true, false }, shown(items))
			local copy = items[SUGGESTION].region.button
			copy.scripts.OnClick(copy)
			assert.equals("https://www.curseforge.com/wow/addons/auctionator", rawget(_G, ns.SettingsPanel.COPY_NAME).box:GetText())
		end)

		it("shows nothing with one of them", function()
			assert.same({ false, false }, shown(page({ auctionator = true })))
			assert.same({ false, false }, shown(page({ tsm = true })))
		end)

		it("offers the choice between them with both, Auctionator first by default", function()
			local items = page({ auctionator = true, tsm = true })
			assert.same({ false, true }, shown(items))
			assert.equals("choice", items["Auction Prices"].kind)
			local dropdown
			for _, frame in ipairs(Loader.ui.frames) do
				if frame.parent == items["Auction Prices"].region and frame.dropdown then
					dropdown = frame
				end
			end
			local menu = Loader.ui.OpenMenu(dropdown)
			assert.same({ "Auctionator", "TSM" }, { menu.entries[1].text, menu.entries[2].text })
			menu.entries[2].setSelected("tsm")
			assert.equals("tsm", ns.Storage:Get("Junk", "priceSource"))
		end)
	end)
end)

