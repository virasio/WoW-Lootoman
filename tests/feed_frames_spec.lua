local Loader = require("tests.helpers.loader")

describe("loot feed frames", function()
	local ns, Frames, Model, tooltip

	local ALL = { item = true, currency = true, money = true, reputation = true, xp = true }
	local LINK = "|cffffffff|Hitem:2589::|h[Linen Cloth]|h|r"

	local function newModel(options)
		local merged = { maxRows = 3, duration = 6, fade = 1, minQuality = 0, kinds = ALL }
		for key, value in pairs(options or {}) do
			merged[key] = value
		end
		return Model.New(merged, 0)
	end

	before_each(function()
		ns = Loader.LoadAddon()
		Frames, Model = ns.Feed.Frames, ns.Feed.Model
		tooltip = Loader.ui.tooltip
	end)

	-- The Large design with its owned count shown, counting bags and bank.
	local function withOwned()
		local Design = ns.Feed.Design
		return Design.Layout(Design.Current({ schema = Design.SCHEMA, base = "large", changes = { owned = { shown = true, count = "all" } } }), 13)
	end

	-- Feed options with the "Large" design at the default size: rows 35 high
	-- with a gap of 7, so 42 apart.
	-- A design with the background behind the rows on: black at half opacity,
	-- fading out past them; background, other values of it.
	local function backed(background)
		local Design = ns.Feed.Design
		local changes = { fill = "color" }
		for key, value in pairs(background or {}) do
			changes[key] = value
		end
		return Design.Layout(Design.Current({ schema = Design.SCHEMA, base = "large", changes = { background = changes } }), 13)
	end

	local function options(extra)
		local merged = { direction = "up", maxRows = 3, layout = backed() }
		for key, value in pairs(extra or {}) do
			merged[key] = value
		end
		return merged
	end

	describe("row look", function()
		it("shows an item with its quality colour, the loot roll's quality border and its count", function()
			local look = Frames.Describe({ kind = "item", name = "Blade", icon = 1, quality = 4, amount = 3 })
			assert.same({ icon = 1, label = "Blade", labelColor = { 0.64, 0.21, 0.93 }, amount = "×3",
				amountColor = { 1, 1, 1 }, border = "loottoast-itemborder-4" }, look)
			assert.is_nil(Frames.Describe({ kind = "item", name = "Blade", quality = 4, amount = 1 }).amount)
			assert.equals("loottoast-itemborder-white", Frames.Describe({ kind = "item", name = "Rag", quality = 0 }).border)
		end)

		it("shows all junk as one row: the sell-junk icon, its name gray, the items' count, a line for each in its tooltip", function()
			local row = { kind = "item", name = "Junk", quality = 0, amount = 4,
				parts = { { key = 700, link = "[Rag]", amount = 3 }, { key = 701, link = "[Bone]", amount = 1 } } }
			local look = Frames.Describe(row)
			assert.same({ "SpellIcon-256x256-SellJunk", nil, "Junk", "×4", "loottoast-itemborder-white" },
				{ look.iconAtlas, look.icon, look.label, look.amount, look.border })
			assert.same(Frames.Describe({ kind = "item", name = "Rag", quality = 0 }).labelColor, look.labelColor)
		end)

		it("gives rare and better items a glow in their quality colour, when asked", function()
			assert.equals("bags-glow-3", Frames.Describe({ kind = "item", name = "Ring", quality = 3 }, { showGlow = true }).glow)
			assert.is_nil(Frames.Describe({ kind = "item", name = "Cloth", quality = 2 }, { showGlow = true }).glow)
			assert.is_nil(Frames.Describe({ kind = "item", name = "Ring", quality = 3 }).glow)
		end)

		it("shows how many of an item the player owns, or a currency's total, when asked", function()
			ns.Compat.Test.SetItems({ [2589] = { name = "Linen Cloth", owned = 42 } })
			local owned = { showOwned = true }
			assert.equals(42, Frames.Describe({ kind = "item", id = 2589, link = LINK, name = "Linen Cloth" }, owned).owned)
			assert.equals(120, Frames.Describe({ kind = "currency", name = "Valorstones", total = 120 }, owned).owned)
			assert.is_nil(Frames.Describe({ kind = "item", id = 7, name = "Gone" }, owned).owned)
			-- In the bags only, when the layout's owned count says so.
			ns.Compat.Test.SetItems({ [2589] = { name = "Linen Cloth", owned = 42, inBags = 12 } })
			local Design = ns.Feed.Design
			local all = Design.Current({ schema = Design.SCHEMA, changes = { owned = { count = "all" } } })
			assert.equals(12, Frames.Describe({ kind = "item", id = 2589, link = LINK, name = "Linen Cloth" },
				{ showOwned = true, layout = Design.Layout(Design.LARGE, 13) }).owned)
			assert.equals(42, Frames.Describe({ kind = "item", id = 2589, link = LINK, name = "Linen Cloth" },
				{ showOwned = true, layout = Design.Layout(all, 13) }).owned)
			-- An item the client is not told of (a sample) has no count, and no error.
			assert.is_nil(Frames.Describe({ kind = "item", name = "Sample" }, owned).owned)
			assert.is_nil(Frames.Describe({ kind = "money", amount = 5 }, owned).owned)
			assert.is_nil(Frames.Describe({ kind = "item", id = 2589, link = LINK, name = "Linen Cloth" }).owned)
		end)

		it("shows a currency with its count and no border", function()
			local look = Frames.Describe({ kind = "currency", name = "Valorstones", quality = 4, amount = 5 })
			assert.same({ "×5", nil }, { look.amount, look.border })
		end)

		it("shows money with the game's coin text", function()
			local look = Frames.Describe({ kind = "money", amount = 12345 })
			assert.equals("12345 copper", look.label)
			assert.matches("coin", look.icon)
		end)

		it("shows experience and reputation changes with their sign and colour", function()
			assert.same({ "Experience", "+150", { 0.1, 1, 0.1 } }, (function(look) return { look.label, look.amount, look.amountColor } end)(
				Frames.Describe({ kind = "xp", amount = 150 })))
			local gain = Frames.Describe({ kind = "reputation", name = "Stormwind", amount = 250 })
			assert.same({ "Reputation with Stormwind", "+250" }, { gain.label, gain.amount })
			local loss = Frames.Describe({ kind = "reputation", name = "Defias Brotherhood", amount = -10 })
			assert.same({ "-10", { 1, 0.13, 0.13 } }, { loss.amount, loss.amountColor })
			assert.is_nil(Frames.Describe({ kind = "reputation", name = "Darnassus" }).amount)
		end)

		it("shortens the amounts on icons: no times sign and no plus, thousands short, money as a number and a coin", function()
			local Design = ns.Feed.Design
			local icons = { layout = Design.Layout(Design.ICONS, 13) }
			assert.same({ "1.23K", { 1, 1, 1 } }, { Frames.Describe({ kind = "item", name = "Cloth", quality = 1, amount = 1234 }, icons).amount,
				Frames.Describe({ kind = "item", name = "Cloth", quality = 1, amount = 1234 }, icons).amountColor })
			assert.equals("5", Frames.Describe({ kind = "currency", name = "Crest", amount = 5 }, icons).amount)
			assert.same({ "12.34K", { 0.1, 1, 0.1 } }, { Frames.Describe({ kind = "xp", amount = 12345 }, icons).amount,
				Frames.Describe({ kind = "xp", amount = 12345 }, icons).amountColor })
			assert.same({ "-250", { 1, 0.13, 0.13 } }, { Frames.Describe({ kind = "reputation", name = "Stormwind", amount = -250 }, icons).amount,
				Frames.Describe({ kind = "reputation", name = "Stormwind", amount = -250 }, icons).amountColor })
			local money = Frames.Describe({ kind = "money", amount = 10245 }, icons)
			assert.same({ "1.02|A:coin-gold:13:13|a", "10245 copper" }, { money.amount, money.label })
			assert.equals("78|A:coin-copper:13:13|a", Frames.Describe({ kind = "money", amount = 78 }, icons).amount)
			-- The client's decimal point.
			ns.Compat.Test.state.globalStrings.DECIMAL_SEPERATOR = ","
			assert.equals("1,23|A:coin-silver:13:13|a", Frames.Describe({ kind = "money", amount = 123 }, icons).amount)
			-- So are the owned count and a currency's total.
			local owned = { layout = icons.layout, showOwned = true }
			assert.equals("1,23M", Frames.Describe({ kind = "currency", name = "Crest", amount = 5, total = 1234567 }, owned).ownedText)
			assert.equals("12,34K", Frames.Describe({ kind = "item", name = "Ore", quality = 1, owned = 12345 }, owned).ownedText)
			-- Rows keep the long form.
			local rows = { layout = Design.Layout(Design.LARGE, 13), showOwned = true }
			assert.equals("+12345", Frames.Describe({ kind = "xp", amount = 12345 }, rows).amount)
			assert.equals("12345", Frames.Describe({ kind = "item", name = "Ore", quality = 1, owned = 12345 }, rows).ownedText)
		end)

		it("uses its own phrase for a faction name the client declined", function()
			assert.equals("Штормграда reputation", Frames.Describe({ kind = "reputation", name = "Штормграда", declined = true, amount = 5 }).label)
		end)
	end)

	describe("feed", function()
		local model, feed

		before_each(function()
			model = newModel()
			feed = Frames.Create(model)
			feed:SetOptions(options())
		end)

		-- The frame showing a label.
		local function frameWith(label)
			for _, rowFrame in pairs(feed.frameOf) do
				if rowFrame.Label.text == label then
					return rowFrame
				end
			end
		end

		-- "label@distance from the anchor edge" for the rows on screen, from the edge.
		local function layout()
			local list = {}
			for _, rowFrame in pairs(feed.frameOf) do
				if rowFrame.shown then
					list[#list + 1] = rowFrame
				end
			end
			table.sort(list, function(a, b) return a.offset < b.offset end)
			for index, rowFrame in ipairs(list) do
				list[index] = rowFrame.Label.text .. "@" .. rowFrame.offset
			end
			return list
		end

		it("keeps the oldest row at the anchor edge and stacks new rows away from it", function()
			model:Add({ kind = "money", amount = 100 }, 0)
			model:Add({ kind = "xp", amount = 50 }, 0)
			feed:Draw(1)
			assert.same({ "100 copper@0", "Experience@42" }, layout())
			assert.same({ "BOTTOMLEFT", feed.frame, "BOTTOMLEFT", 0, 42 }, frameWith("Experience").points[1])
			feed:SetOptions(options({ direction = "down" }))
			assert.same({ "TOPLEFT", feed.frame, "TOPLEFT", 0, -42 }, frameWith("Experience").points[1])
			assert.same({ "TOPLEFT", feed.frame, "TOPLEFT", 0, 0 }, frameWith("100 copper").points[1])
			assert.equals(119, feed.frame.height)
		end)

		it("fills sideways with icons: the oldest at the left or the right edge, the new ones beside it", function()
			local icons = ns.Feed.Design.Layout(ns.Feed.Design.ICONS, 13)
			feed:SetOptions(options({ direction = "right", layout = icons }))
			model:Add({ kind = "money", amount = 100 }, 0)
			model:Add({ kind = "xp", amount = 50 }, 0)
			feed:Draw(1)
			-- Icons 36 wide, 4 apart: three of them make the strip.
			assert.same({ "100 copper@0", "Experience@40" }, layout())
			assert.same({ "BOTTOMLEFT", feed.frame, "BOTTOMLEFT", 40, 0 }, frameWith("Experience").points[1])
			assert.same({ 116, 36 }, { feed.frame.width, feed.frame.height })
			feed:SetOptions(options({ direction = "left", layout = icons }))
			assert.same({ "BOTTOMRIGHT", feed.frame, "BOTTOMRIGHT", -40, 0 }, frameWith("Experience").points[1])
			assert.same({ "BOTTOMRIGHT", feed.frame, "BOTTOMRIGHT", 0, 0 }, frameWith("100 copper").points[1])
		end)

		it("draws the junk row with the sell-junk icon and lists its items in the tooltip; the next item gets its own icon back", function()
			model:Add({ kind = "item", name = "Junk", quality = 0, amount = 4,
				parts = { { key = 700, link = "[Rag]", amount = 3 }, { key = 701, link = "[Bone]", amount = 1 } } }, 0)
			feed:Draw(1)
			local junk = frameWith("Junk")
			assert.equals("SpellIcon-256x256-SellJunk", junk.Icon.atlas)
			junk.scripts.OnEnter(junk)
			assert.same({ "Junk", "[Rag] ×3", "[Bone]" }, tooltip.lines)
		end)

		it("marks a quest item with the bags' gold quest border on its icon; a kept starter keeps its \"!\"; no mark without the icon", function()
			ns.Compat.Test.SetItems({ [800] = { name = "Wolf Meat", icon = 5, quality = 1, classID = 12 },
				[2589] = { name = "Linen Cloth", icon = 1, quality = 1, classID = 7 } })
			model:Add({ kind = "item", id = 800, link = "|Hitem:800::|h[Wolf Meat]|h", name = "Wolf Meat", icon = 5, quality = 1, amount = 1 }, 0)
			model:Add({ kind = "item", id = 2589, name = "Linen Cloth", link = LINK, icon = 1, quality = 1, amount = 1 }, 0)
			feed:Draw(1)
			local meat, cloth = frameWith("Wolf Meat"), frameWith("Linen Cloth")
			assert.same({ true, "Interface\\ContainerFrame\\UI-Icon-QuestBorder", false }, { meat.QuestMark.shown, meat.QuestMark.texture,
				cloth.QuestMark.shown })
			local starter = { kind = "item", id = 800, link = "|Hitem:800::|h[Wolf Meat]|h", name = "Wolf Meat", icon = 5, quality = 1,
				sticky = "quest" }
			Frames.Fill(meat, starter, feed.options)
			assert.same({ true, "Interface\\ContainerFrame\\UI-Icon-QuestBang" }, { meat.QuestMark.shown, meat.QuestMark.texture })
			local noIcon = ns.Feed.Design.Layout(ns.Feed.Design.LARGE, 12)
			noIcon.parts.icon.shown = false
			Frames.Fill(meat, { kind = "item", id = 800, link = "|Hitem:800::|h[Wolf Meat]|h", name = "Wolf Meat", quality = 1 },
				{ layout = noIcon })
			assert.is_false(meat.QuestMark.shown)
		end)

		it("lets a row of gear in the bags take clicks, a right click equipping it; others only while Shift is held, to link", function()
			local SWORD = "|cff1eff00|Hitem:900::|h[Sword]|h|r"
			ns.Compat.Test.SetItems({ [900] = { name = "Sword", icon = 6, quality = 2, equippable = true, owned = 1 },
				[2589] = { name = "Linen Cloth", icon = 1, quality = 1 } })
			ns.Compat.Test.SetBags({ [0] = { size = 4, items = { { itemID = 900, count = 1 } } } })
			model:Add({ kind = "item", id = 900, link = SWORD, name = "Sword", icon = 6, quality = 2, amount = 1 }, 0)
			model:Add({ kind = "item", id = 2589, name = "Linen Cloth", link = LINK, icon = 1, quality = 1, amount = 1 }, 0)
			model:Add({ kind = "money", amount = 100 }, 0)
			feed:Draw(1)
			local sword, cloth, money = frameWith("Sword"), frameWith("Linen Cloth"), frameWith("100 copper")
			assert.same({ true, false, false }, { sword.mouseClicks, cloth.mouseClicks, money.mouseClicks })
			sword.scripts.OnEnter(sword)
			assert.equals("Right-click: equip.", tooltip.lines[#tooltip.lines])
			sword.scripts.OnMouseUp(sword, "RightButton")
			cloth.scripts.OnMouseUp(cloth, "RightButton")
			assert.same({ SWORD }, ns.Compat.Test.state.equipped)
			-- Shift held: every item row takes clicks, and a left click links it; money still lets them through.
			feed:SetLinkModifier(true)
			feed:Draw(2)
			assert.same({ true, true, false }, { sword.mouseClicks, cloth.mouseClicks, money.mouseClicks })
			ns.Compat.Test.SetModifier("CHATLINK", true)
			cloth.scripts.OnMouseUp(cloth, "LeftButton")
			assert.same({ LINK }, ns.Compat.Test.state.linked)
			-- Shift let go outside the game sends no event: pointing at a row reads it again.
			ns.Compat.Test.SetModifier("CHATLINK", nil)
			sword.scripts.OnEnter(sword)
			feed:Draw(3)
			assert.same({ false, true, false }, { feed.linkModifier, sword.mouseClicks, cloth.mouseClicks })
		end)

		local GENERAL = { amount = "|cffffffff3|r", lines = { "General bags: 3 of 16 free" } }
		local REAGENT = { amount = "|cff1eff002|r", lines = { "Reagent bag: 2 of 36 free" } }
		local BOTH = { amount = "|cffffffff3|r+|cff1eff002|r", lines = { "General bags: 3 of 16 free", "Reagent bag: 2 of 36 free" } }

		it("draws the warning as a row of the design: a bag with a red border, the warning as its name, its text as its amount", function()
			feed:SetWarning(BOTH)
			local warning = feed.warningRow
			-- At the Large design's size: the icon as big as any row's.
			assert.same({ true, Frames.WARNING_ICON, 35, 35 }, { warning.shown, warning.Icon.texture, warning.Icon.width, warning.Icon.height })
			assert.same({ true, "loottoast-itemborder-white", { 1, 0.25, 0.25 } }, { warning.IconBorder.shown, warning.IconBorder.atlas,
				warning.IconBorder.vertex })
			assert.same({ "Few free bag slots", { 1, 0.25, 0.25 } }, { warning.Label.text, warning.Label.color })
			assert.same({ true, "|cffffffff3|r+|cff1eff002|r" }, { warning.Amount.shown, warning.Amount.text })
			-- The tooltip lists each kind of bag; not clickable, it says nothing of a click and lets clicks through.
			warning.scripts.OnEnter(warning)
			assert.same({ "Few free bag slots", "General bags: 3 of 16 free", "Reagent bag: 2 of 36 free" }, tooltip.lines)
			assert.is_false(warning.mouseClicks == true)
			feed:SetWarning(REAGENT)
			assert.equals("|cff1eff002|r", warning.Amount.text)
			-- Clickable (the toss window, while junk management is on): its tooltip says so, a left click calls back.
			local clicked = 0
			feed.onWarningClick = function() clicked = clicked + 1 end
			feed:SetWarning({ amount = "1", lines = { "General bags: 1 of 16 free" }, clickable = true })
			assert.is_true(warning.mouseClicks)
			warning.scripts.OnEnter(warning)
			assert.same({ "Few free bag slots", "General bags: 1 of 16 free", "Click: throw away junk." }, tooltip.lines)
			warning.scripts.OnMouseUp(warning, "RightButton")
			warning.scripts.OnMouseUp(warning, "LeftButton")
			assert.equals(1, clicked)
			-- An item's border keeps its own colour.
			model:Add({ kind = "item", id = 2589, name = "Linen Cloth", link = LINK, icon = 1, quality = 1, amount = 1 }, 0)
			feed:Draw(1)
			assert.same({ 1, 1, 1 }, frameWith("Linen Cloth").IconBorder.vertex)
		end)

		it("puts the warning in the first place of icons too, sideways or not, with its amount on the icon", function()
			local Design = ns.Feed.Design
			local icons = Design.Layout(Design.ICONS, 13)
			feed:SetOptions(options({ direction = "right", layout = icons }))
			feed:SetWarning(BOTH)
			model:Add({ kind = "money", amount = 100 }, 0)
			feed:Draw(1)
			local warning = feed.warningRow
			-- Icons 36 wide, 4 apart: the warning first, then the row.
			assert.same({ "100 copper@40" }, layout())
			assert.same({ "BOTTOMLEFT", feed.frame, "BOTTOMLEFT", 0, 0 }, warning.points[1])
			assert.same({ false, true, 36 }, { warning.Label.shown, warning.Amount.shown, warning.Icon.width })
			-- The background spans both, and fades out past them by half an icon.
			local back = feed.frame.Back
			assert.same({ 76, 36, 18, 18 }, { back.width, back.height, back.lookBox.pieces.left.width, back.lookBox.pieces.top.height })
			feed:SetOptions(options({ direction = "left", layout = icons }))
			assert.same({ "BOTTOMRIGHT", feed.frame, "BOTTOMRIGHT", 0, 0 }, warning.points[1])
			-- A stuck icon comes after the warning.
			local quest = model:Add({ kind = "item", id = 1, name = "Letter", link = LINK, icon = 1, amount = 1 }, 1)
			model:SetSticky(quest, "quest", 1)
			model:Add({ kind = "money", amount = 5 }, 7.5)
			feed:Draw(7.5)
			assert.same({ "Letter@40", "5 copper@80" }, layout())
			-- Filling up, the same.
			feed:SetOptions(options({ layout = icons }))
			feed:Draw(7.6)
			assert.same({ "BOTTOMLEFT", feed.frame, "BOTTOMLEFT", 0, 0 }, warning.points[1])
			assert.same({ "Letter@40", "5 copper@80" }, layout())
		end)

		it("puts the stuck row after the warnings, before the other rows, with its marks and its clicks", function()
			feed:SetWarning(GENERAL)
			local quest = model:Add({ kind = "item", id = 1, name = "Letter", link = LINK, icon = 1, amount = 1 }, 0)
			model:SetSticky(quest, "quest", 0)
			local clam = model:Add({ kind = "item", id = 2, name = "Clam", link = LINK, icon = 2, amount = 1 }, 0)
			model:SetSticky(clam, "container", 0)
			model:Add({ kind = "money", amount = 100 }, 6.5)
			feed:Draw(6.5)
			-- The warning at the edge, then the letter, stuck first, then the rest.
			assert.same({ "Letter@42", "100 copper@84" }, layout())
			assert.same({ "BOTTOMLEFT", feed.frame, "BOTTOMLEFT", 0, 0 }, feed.warningRow.points[1])
			local letter = frameWith("Letter")
			assert.same({ true, false, true, "+1", true }, { letter.QuestMark.shown, letter.Pin.shown, letter.Waiting.shown,
				letter.Waiting.text, letter.mouseClicks })
			assert.is_false(frameWith("100 copper").mouseClicks)
			letter.scripts.OnEnter(letter)
			assert.equals("Left-click: dismiss. Right-click: use.", tooltip.lines[#tooltip.lines])
			-- A left click lets it go; the clam takes the place, with a pin.
			local dismissed
			feed.onDismiss = function(row) dismissed = row end
			letter.scripts.OnMouseUp(letter, "LeftButton")
			assert.equals(quest, dismissed)
			feed:Draw(6.6)
			assert.same({ "Clam@42", "100 copper@84" }, layout())
			local clamFrame = frameWith("Clam")
			assert.same({ false, true, false }, { clamFrame.QuestMark.shown, clamFrame.Pin.shown, clamFrame.Waiting.shown })
			-- A right click is not the row's.
			clamFrame.scripts.OnMouseUp(clamFrame, "RightButton")
			assert.equals(quest, dismissed)
			-- With no stuck row, the warning stays at the edge and the rows come after it.
			feed:Dismiss(clam)
			feed:Draw(6.7)
			assert.same({ "BOTTOMLEFT", feed.frame, "BOTTOMLEFT", 0, 0 }, feed.warningRow.points[1])
			-- Without the warning, the stuck row takes the edge.
			local letter2 = model:Add({ kind = "item", id = 3, name = "Note", link = LINK, icon = 3, amount = 1 }, 6.7)
			model:SetSticky(letter2, "quest", 6.7)
			feed:SetWarning(nil)
			feed:Draw(13)
			assert.same({ "Note@0", "100 copper@42" }, layout())
		end)

		it("puts a stuck row's marks at its edges when it has no icon", function()
			local Design = ns.Feed.Design
			feed:SetOptions(options({ layout = Design.Layout(Design.MINIMAL, 13) }))
			local quest = model:Add({ kind = "item", id = 1, name = "Letter", link = LINK, icon = 1, amount = 1 }, 0)
			model:SetSticky(quest, "quest", 0)
			local clam = model:Add({ kind = "item", id = 2, name = "Clam", link = LINK, icon = 2, amount = 1 }, 0)
			model:SetSticky(clam, "container", 0)
			feed:Draw(6.5)
			local letter = frameWith("Letter")
			-- The quest mark just before the row, where the icon would be, as high as the row; how many wait inside its right edge.
			assert.same({ false, true, false, true, "+1" }, { letter.Icon.shown, letter.QuestMark.shown, letter.Pin.shown, letter.Waiting.shown,
				letter.Waiting.text })
			assert.same({ { "RIGHT", letter, "LEFT", -2, 0 }, 16 }, { letter.QuestMark.points[1], letter.QuestMark.height })
			assert.same({ "RIGHT", letter, "RIGHT", -2, 0 }, letter.Waiting.points[1])
			-- The clam's pin, once it takes the place.
			feed:Dismiss(quest)
			feed:Draw(6.6)
			local clamFrame = frameWith("Clam")
			assert.same({ false, true }, { clamFrame.QuestMark.shown, clamFrame.Pin.shown })
			assert.same({ "RIGHT", clamFrame, "LEFT", -2, 0 }, clamFrame.Pin.points[1])
			-- Back on a design with the icon, the marks go back on it.
			feed:SetOptions(options())
			feed:Draw(6.7)
			assert.same({ "CENTER", clamFrame.Icon, "TOPLEFT", 2, -2 }, clamFrame.Pin.points[1])
		end)

		it("keeps the stuck row's place in a fight, the warnings that come meanwhile after it", function()
			local quest = model:Add({ kind = "item", id = 1, name = "Letter", link = LINK, icon = 1, amount = 1 }, 0)
			model:SetSticky(quest, "quest", 0)
			feed:Draw(6.5)
			assert.same({ "Letter@0" }, layout())
			ns.Compat.Test.SetCombat(true)
			feed:SetWarning(GENERAL)
			model:Add({ kind = "money", amount = 100 }, 6.6)
			feed:Draw(6.7)
			assert.same({ "Letter@0", "100 copper@84" }, layout())
			assert.same({ "BOTTOMLEFT", feed.frame, "BOTTOMLEFT", 0, 42 }, feed.warningRow.points[1])
			-- After the fight they swap.
			ns.Compat.Test.SetCombat(false)
			feed:Draw(7)
			assert.same({ "Letter@42", "100 copper@84" }, layout())
			assert.same({ "BOTTOMLEFT", feed.frame, "BOTTOMLEFT", 0, 0 }, feed.warningRow.points[1])
			-- A warning that goes in a fight leaves its place empty until it ends.
			ns.Compat.Test.SetCombat(true)
			feed:SetWarning(nil)
			feed:Draw(7.5)
			assert.same({ "Letter@42", "100 copper@84" }, layout())
			ns.Compat.Test.SetCombat(false)
			feed:Draw(8)
			assert.same({ "Letter@0", "100 copper@42" }, layout())
		end)

		it("puts the warning at the anchor edge, the rows after it, and stays shown for it", function()
			feed:SetWarning(GENERAL)
			assert.is_true(feed.frame.shown)
			local warning = feed.warningRow
			assert.same({ "Few free bag slots", { "BOTTOMLEFT", feed.frame, "BOTTOMLEFT", 0, 0 } }, { warning.Label.text, warning.points[1] })
			model:Add({ kind = "money", amount = 100 }, 0)
			feed:Draw(1)
			assert.same({ "100 copper@42" }, layout())
			feed:SetOptions(options({ direction = "down" }))
			assert.same({ "TOPLEFT", feed.frame, "TOPLEFT", 0, 0 }, warning.points[1])
			-- With the rows gone, the warning keeps the feed shown.
			feed:Draw(100)
			assert.same({ {}, true }, { layout(), feed.frame.shown })
			feed:SetWarning(nil)
			assert.is_false(warning.shown)
			feed:Draw(101)
			assert.is_false(feed.frame.shown)
		end)

		it("slides the rows to their new places when the oldest one leaves", function()
			-- 100 pixels a second, and draws 1/8 s apart, so every step is exact.
			Frames.SLIDE_TIME = 0.42
			model:Add({ kind = "money", amount = 100 }, 0)
			model:Add({ kind = "xp", amount = 50 }, 3)
			feed:Draw(6.875)
			assert.same({ "100 copper@0", "Experience@42" }, layout())
			feed:Draw(7)
			assert.same({ "Experience@29.5" }, layout())
			feed:Draw(7.25)
			assert.same({ "Experience@4.5" }, layout())
			feed:Draw(7.5)
			assert.same({ "Experience@0" }, layout())
		end)

		it("hides itself and frees every row frame when the rows are gone", function()
			model:Add({ kind = "money", amount = 100 }, 0)
			feed:Wake()
			feed:Draw(1)
			assert.is_true(feed.frame.shown)
			feed:Draw(7)
			assert.same({}, layout())
			assert.is_false(feed.frame.shown)
			assert.equals(Frames.POOL, #feed.free)
		end)

		it("fades new rows in", function()
			model:Add({ kind = "money", amount = 100 }, 0)
			feed:Draw(0)
			assert.equals(0, frameWith("100 copper").alpha)
			feed:Draw(Frames.FADE_IN / 2)
			assert.equals(0.5, frameWith("100 copper").alpha)
			feed:Draw(1)
			assert.equals(1, frameWith("100 copper").alpha)
		end)

		it("pauses the model and stays while the pointer is over it", function()
			model:Add({ kind = "money", amount = 100 }, 0)
			feed:Wake()
			feed.frame.mouseOver = true
			feed:Draw(1)
			feed:Draw(50)
			assert.same({ "100 copper@0" }, layout())
			assert.is_true(feed.frame.shown)
		end)

		it("slides rows pushed out of a full feed past the anchor edge", function()
			model = newModel({ maxRows = 2 })
			feed = Frames.Create(model)
			feed:SetOptions(options({ maxRows = 2 }))
			for id = 1, 3 do
				model:Add({ kind = "item", id = id, name = "Item " .. id, amount = 1 }, 0)
			end
			feed:Draw(0.1)
			assert.same({ "Item 1@-42", "Item 2@0", "Item 3@42" }, layout())
		end)

		it("lays rows out by the design, scaled by the size", function()
			model:Add({ kind = "item", id = 2589, link = LINK, name = "Linen Cloth", amount = 2, quality = 1 }, 0)
			feed:SetOptions(options({ layout = ns.Feed.Design.Layout(ns.Feed.Design.LARGE, 16) }))
			feed:Draw(1)
			local row = frameWith("Linen Cloth")
			assert.same({ 369, 43 }, { row.width, row.height })
			assert.same({ 43, 43 }, { row.Icon.width, row.Icon.height })
			assert.same({ 53, 53 }, { row.IconBorder.width, row.IconBorder.height })
			assert.equals(16, row.Label.font[2])
			assert.equals(15, row.Owned.font[2])
			assert.equals(369, feed.frame.width)
		end)

		it("puts the amount right after the name, which takes the width of its text", function()
			model:Add({ kind = "item", id = 2589, link = LINK, name = "Linen Cloth", amount = 2, quality = 1 }, 0)
			feed:Draw(1)
			local row = frameWith("Linen Cloth")
			assert.equals(77, row.Label.width)
			assert.same({ "LEFT", row.Label, "RIGHT", 6, 0 }, row.Amount.points[1])
			assert.equals("×2", row.Amount.text)
		end)

		it("shortens a long name so the amount after it stays inside the row", function()
			local Design = ns.Feed.Design
			local section = {}
			Design.Set(section, "name", "width", 400)
			local long = ("x"):rep(50)
			model:Add({ kind = "item", id = 1, name = long, amount = 3, quality = 1 }, 0)
			feed:SetOptions(options({ layout = Design.Layout(Design.Current(section), 13) }))
			feed:Draw(1)
			-- 300 wide, the name starts at 46, the amount takes 6 + 14.
			assert.equals(234, frameWith(long).Label.width)
		end)

		it("anchors every part to its element's point, and aligns the texts", function()
			model:Add({ kind = "item", id = 2589, link = LINK, name = "Linen Cloth", icon = 1, amount = 1, quality = 1 }, 0)
			feed:Draw(1)
			local row = frameWith("Linen Cloth")
			assert.same({ "LEFT", row, "LEFT", 0, 0 }, row.Icon.points[1])
			assert.same({ "LEFT", row.Icon, "RIGHT", 11, 0 }, row.Label.points[1])
			assert.same({ "BOTTOMRIGHT", row.Icon, "BOTTOMRIGHT", -4, 3 }, row.Owned.points[1])
			assert.same({ "LEFT", "RIGHT" }, { row.Label.justify, row.Owned.justify })

			local Design = ns.Feed.Design
			local section = {}
			Design.Set(section, "name", "anchor", "row")
			Design.Set(section, "name", "align", "RIGHT")
			feed:SetOptions(options({ layout = Design.Layout(Design.Current(section), 13) }))
			feed:Draw(1)
			assert.same({ "RIGHT", row, "RIGHT", 0, 0 }, row.Label.points[1])
			assert.same({ "RIGHT", 77 }, { row.Label.justify, row.Label.width })
		end)

		it("shows the owned count without an icon when it is not on the icon", function()
			ns.Compat.Test.SetItems({ [2589] = { name = "Linen Cloth", owned = 42 } })
			model:Add({ kind = "item", id = 2589, link = LINK, name = "Linen Cloth", amount = 1, quality = 1 }, 0)
			local Design = ns.Feed.Design
			local section = {}
			Design.Set(section, "owned", "shown", true)
			Design.Set(section, "icon", "shown", false)
			feed:SetOptions(options({ showOwned = true, layout = Design.Layout(Design.Current(section), 13) }))
			feed:Draw(1)
			assert.is_false(frameWith("Linen Cloth").Owned.shown)
			Design.Set(section, "owned", "anchor", "row")
			feed:SetOptions(options({ showOwned = true, layout = Design.Layout(Design.Current(section), 13) }))
			feed:Draw(1)
			assert.same({ true, "42" }, { frameWith("Linen Cloth").Owned.shown, frameWith("Linen Cloth").Owned.text })
		end)

		it("draws the icon's quality border, the junk row's and the warning's too, unless the design turns it off", function()
			local Design = ns.Feed.Design
			local rowFrame = Frames.CreateRow(nil)
			local plain = { layout = Design.Layout(Design.LARGE) }
			local bare = { layout = Design.Layout(Design.Current({ schema = Design.SCHEMA, base = "large",
				changes = { icon = { qualityBorder = false } } })) }
			local rows = {
				{ kind = "item", name = "Cloth", icon = 1, quality = 4, amount = 1 },
				{ kind = "warning", amount = "2" },
				{ kind = "item", parts = { { name = "Tooth" } }, amount = 2 },
			}
			for _, row in ipairs(rows) do
				Frames.ApplyLayout(rowFrame, plain.layout)
				Frames.Fill(rowFrame, row, plain)
				assert.is_true(rowFrame.IconBorder.shown, row.kind)
				Frames.ApplyLayout(rowFrame, bare.layout)
				Frames.Fill(rowFrame, row, bare)
				-- The icon stays; only its border goes.
				assert.same({ false, true }, { rowFrame.IconBorder.shown, rowFrame.Icon.shown }, row.kind)
			end
		end)

		it("draws a text wider than its icon smaller until it fits, money's coin with it, and the next row at its own size", function()
			local Design = ns.Feed.Design
			local rowFrame = Frames.CreateRow(nil)
			local icons = { layout = Design.Layout(Design.ICONS, 13), showOwned = true }
			Frames.ApplyLayout(rowFrame, icons.layout)
			-- Six letters of 7 pixels (the coin is one) on an icon of 36: 13 * 36 / 42.
			Frames.Fill(rowFrame, { kind = "money", amount = 12345678 }, icons)
			assert.same({ "1.23K|A:coin-gold:11:11|a", 11 }, { rowFrame.Amount.text, rowFrame.Amount.font[2] })
			-- A warning's long text, a big owned count: each part alone.
			Frames.Fill(rowFrame, { kind = "warning", amount = "12+34+5" }, icons)
			assert.same({ "12+34+5", 9 }, { rowFrame.Amount.text, rowFrame.Amount.font[2] })
			-- Never below the smallest size.
			Frames.Fill(rowFrame, { kind = "warning", amount = "1+2+3+4+5+6+7" }, icons)
			assert.equals(Frames.MIN_FONT_SIZE, rowFrame.Amount.font[2])
			-- What fits keeps the design's size, after a smaller text too.
			Frames.Fill(rowFrame, { kind = "money", amount = 12345 }, icons)
			assert.same({ "1.23|A:coin-gold:13:13|a", 13 }, { rowFrame.Amount.text, rowFrame.Amount.font[2] })
			Frames.Fill(rowFrame, { kind = "item", name = "Cloth", icon = 1, quality = 1, amount = 2, owned = 12345678 }, icons)
			assert.same({ "12.34M", 13, 8 }, { rowFrame.Owned.text, rowFrame.Amount.font[2], rowFrame.Owned.font[2] })
			-- Rows: no fitting, the design's size.
			local rows = { layout = Design.Layout(Design.LARGE) }
			Frames.ApplyLayout(rowFrame, rows.layout)
			Frames.Fill(rowFrame, { kind = "warning", amount = "1+2+3+4+5+6+7" }, rows)
			assert.equals(rows.layout.parts.amount.size, rowFrame.Amount.font[2])
		end)

		it("draws each text's plate when the design asks, with its opacity", function()
			local Design = ns.Feed.Design
			local design = Design.Current({ schema = Design.SCHEMA, base = "icons", changes = { amount = { plate = true, plateOpacity = 30 } } })
			local rowFrame = Frames.CreateRow(nil)
			local withBackground = { layout = Design.Layout(design, 13) }
			Frames.ApplyLayout(rowFrame, withBackground.layout)
			Frames.Fill(rowFrame, { kind = "item", name = "Cloth", quality = 1, amount = 20 }, withBackground)
			assert.same({ true, 0.3 }, { rowFrame.AmountBackground.shown, rowFrame.AmountBackground.colorTexture[4] })
			-- The owned count's own, alike.
			local owned = Design.Current({ schema = Design.SCHEMA, base = "icons", changes = { owned = { shown = true, plate = true, plateOpacity = 40 } } })
			local ownedOptions = { layout = Design.Layout(owned, 13), showOwned = true }
			Frames.ApplyLayout(rowFrame, ownedOptions.layout)
			Frames.Fill(rowFrame, { kind = "item", name = "Cloth", icon = 1, quality = 1, amount = 20, owned = 30 }, ownedOptions)
			assert.same({ true, 0.4, false }, { rowFrame.OwnedBackground.shown, rowFrame.OwnedBackground.colorTexture[4],
				rowFrame.AmountBackground.shown })
			Frames.ApplyLayout(rowFrame, withBackground.layout)
			-- No amount, no background.
			Frames.Fill(rowFrame, { kind = "item", name = "Cloth", quality = 1, amount = 1 }, withBackground)
			assert.is_false(rowFrame.AmountBackground.shown)
			Frames.Fill(rowFrame, { kind = "item", name = "Cloth", quality = 1, amount = 20 }, { layout = Design.Layout(Design.ICONS, 13) })
			assert.is_false(rowFrame.AmountBackground.shown)
			-- The name has its own too.
			local named = { layout = Design.Layout(Design.Current({ schema = Design.SCHEMA, base = "large",
				changes = { name = { plate = true, plateColor = "ff0000", plateOpacity = 50 } } }), 13) }
			Frames.ApplyLayout(rowFrame, named.layout)
			Frames.Fill(rowFrame, { kind = "item", name = "Cloth", quality = 1, amount = 20 }, named)
			assert.same({ true, { 1, 0, 0, 0.5 } }, { rowFrame.LabelBackground.shown, rowFrame.LabelBackground.colorTexture })
		end)

		it("colours a text in its own colour, or as the feed gives it", function()
			local Design = ns.Feed.Design
			local rowFrame = Frames.CreateRow(nil)
			local plain = { layout = Design.Layout(Design.LARGE, 13) }
			Frames.ApplyLayout(rowFrame, plain.layout)
			Frames.Fill(rowFrame, { kind = "item", name = "Cloth", quality = 4, amount = 20 }, plain)
			local epic = rowFrame.Label.color
			local own = { layout = Design.Layout(Design.Current({ schema = Design.SCHEMA, base = "large",
				changes = { name = { colorMode = "own", color = "00ff00" }, amount = { colorMode = "own", color = "0000ff" } } }), 13) }
			Frames.ApplyLayout(rowFrame, own.layout)
			Frames.Fill(rowFrame, { kind = "item", name = "Cloth", quality = 4, amount = 20 }, own)
			assert.same({ { 0, 1, 0 }, { 0, 0, 1 } }, { rowFrame.Label.color, rowFrame.Amount.color })
			Frames.ApplyLayout(rowFrame, plain.layout)
			Frames.Fill(rowFrame, { kind = "item", name = "Cloth", quality = 4, amount = 20 }, plain)
			assert.same(epic, rowFrame.Label.color)
			assert.same({ 1, 1, 1 }, rowFrame.Amount.color)
		end)

		it("draws the row's box on the row itself: its background and a line border, not scaled", function()
			local Design = ns.Feed.Design
			local rowFrame = Frames.CreateRow(nil)
			Frames.ApplyLayout(rowFrame, Design.Layout(Design.LARGE, 13))
			assert.is_nil(rowFrame.lines)
			assert.is_nil(rowFrame.lookBox)
			local design = Design.Current({ schema = Design.SCHEMA, base = "large",
				changes = { row = { fill = "color", color = "336699", opacity = 40, border = "line", borderColor = "ff8000", borderWidth = 2,
					borderOpacity = 40 } } })
			Frames.ApplyLayout(rowFrame, Design.Layout(design, 26))
			local edges = rowFrame.lines
			assert.same({ true, true, true, true }, { edges[1].shown, edges[2].shown, edges[3].shown, edges[4].shown })
			assert.same({ 2, 2, 2, 2 }, { edges[1].height, edges[2].height, edges[3].width, edges[4].width })
			assert.same({ 1, 128 / 255, 0, 0.4 }, edges[3].colorTexture)
			assert.same({ true, { 0.2, 0.4, 0.6, 0.4 } }, { rowFrame.plain.shown, rowFrame.plain.colorTexture })
			-- Behind the row's parts, on the row itself.
			assert.equals(rowFrame, rowFrame.plain.parent)
			-- The game's border: the tooltip's edge.
			design = Design.Current({ schema = Design.SCHEMA, base = "large", changes = { row = { border = "game" } } })
			Frames.ApplyLayout(rowFrame, Design.Layout(design, 13))
			assert.same({ "TooltipDefaultLayout", false }, { rowFrame.edge.layoutName, edges[1].shown })
		end)

		it("shows the owned count and the glow, and hides them when turned off", function()
			ns.Compat.Test.SetItems({ [2589] = { name = "Linen Cloth", owned = 42 } })
			model:Add({ kind = "item", id = 2589, link = LINK, name = "Linen Cloth", icon = 1, amount = 1, quality = 4 }, 0)
			feed:SetOptions(options({ showOwned = true, showGlow = true, layout = withOwned() }))
			feed:Draw(1)
			local row = frameWith("Linen Cloth")
			assert.same({ true, "42", true, "bags-glow-4" }, { row.Owned.shown, row.Owned.text, row.Glow.shown, row.Glow.atlas })
			assert.same({ true, "loottoast-itemborder-4" }, { row.IconBorder.shown, row.IconBorder.atlas })
			feed:SetOptions(options({ showOwned = false, showGlow = false }))
			feed:Draw(1)
			assert.same({ false, false }, { row.Owned.shown, row.Glow.shown })
		end)

		it("reads owned counts again when asked", function()
			ns.Compat.Test.SetItems({ [2589] = { name = "Linen Cloth", owned = 0 } })
			model:Add({ kind = "item", id = 2589, link = LINK, name = "Linen Cloth", icon = 1, amount = 1, quality = 1 }, 0)
			feed:SetOptions(options({ showOwned = true, layout = withOwned() }))
			feed:Draw(1)
			assert.is_false(frameWith("Linen Cloth").Owned.shown)
			ns.Compat.Test.SetItems({ [2589] = { name = "Linen Cloth", owned = 5 } })
			feed:RefreshOwned()
			feed:Draw(1)
			assert.same({ true, "5" }, { frameWith("Linen Cloth").Owned.shown, frameWith("Linen Cloth").Owned.text })
		end)

		it("spans one background over the rows on screen, past them by half a row where it fades, easing to their size", function()
			local rows = feed.options.layout
			local two, three = 2 * rows.height + rows.gap, 3 * rows.height + 2 * rows.gap
			local margin = math.floor(rows.height / 2 + 0.5)
			model:Add({ kind = "money", amount = 100 }, 0)
			model:Add({ kind = "xp", amount = 50 }, 0)
			feed:Draw(1)
			local back, pieces = feed.frame.Back, feed.frame.Back.lookBox.pieces
			assert.same({ true, rows.width, two }, { back.shown, back.width, back.height })
			assert.same({ "BOTTOMLEFT", feed.frame, "BOTTOMLEFT", 0, 0 }, back.points[1])
			-- Nine pieces of the fade texture: corners whole, edges stretched along their length, a solid centre.
			assert.same({ margin, margin, margin, margin }, { pieces.top.height, pieces.left.width, pieces.topLeft.width, pieces.topLeft.height })
			assert.same({ { 0, 0.5, 0, 0.5 }, { 0.49, 0.51, 0, 0.5 }, { 0.49, 0.51, 0.49, 0.51 } },
				{ pieces.topLeft.texCoord, pieces.top.texCoord, pieces.center.texCoord })
			assert.same({ "Interface\\AddOns\\Lootoman\\Art\\Fade", 0.5, { 0, 0, 0 } }, { pieces.center.texture, pieces.center.alpha, pieces.center.vertex })
			-- In the look's colour.
			feed:SetOptions(options({ layout = backed({ color = "ff0000", opacity = 30 }) }))
			assert.same({ 0.3, { 1, 0, 0 } }, { pieces.bottomRight.alpha, pieces.bottomRight.vertex })
			-- A third row: the background eases to it.
			model:Add({ kind = "item", id = 2589, name = "Linen Cloth", link = LINK, icon = 1, quality = 1, amount = 1 }, 1)
			feed:Draw(1)
			assert.equals(two, back.height)
			feed:Draw(1 + Frames.EASE / 2)
			assert.is_true(back.height > two and back.height < three, back.height)
			feed:Draw(1.5)
			assert.equals(three, back.height)
			feed:Draw(9)
			assert.is_false(back.shown)
		end)

		it("ends a sharp background past the rows and their icons' borders, its line on the edge of the fill", function()
			local lined = backed({ border = "line", borderWidth = 2 })
			feed:SetOptions(options({ layout = lined }))
			model:Add({ kind = "money", amount = 100 }, 0)
			feed:Draw(1)
			local box = feed.frame.Back.lookBox
			-- An icon's quality border sticks out of an icon at the row's edge.
			local icon = lined.parts.icon.pixels
			local stickOut = math.ceil(icon * (Frames.BORDER_SCALE - 1) / 2)
			assert.is_true(stickOut > 0)
			local pad = Frames.SOLID_MARGIN + stickOut + 2
			assert.equals(pad, Frames.BackgroundPad(lined))
			assert.same({ "TOPLEFT", box, "TOPLEFT", -pad, pad }, box.plain.points[1])
			assert.same({ "TOPLEFT", box, "TOPLEFT", -pad, pad }, box.lines[1].points[1])
			assert.same({ "BOTTOMRIGHT", box, "BOTTOMRIGHT", pad, -pad }, box.lines[4].points[2])
			-- The game's edge in place of the line; no border; no quality border.
			assert.equals(Frames.SOLID_MARGIN + stickOut + Frames.GAME_EDGE, Frames.BackgroundPad(backed({ border = "game" })))
			assert.equals(Frames.SOLID_MARGIN + stickOut, Frames.BackgroundPad(backed({ border = "none" })))
			local plain = backed({ border = "none" })
			plain.parts.icon.qualityBorder = false
			assert.equals(Frames.SOLID_MARGIN, Frames.BackgroundPad(plain))
		end)

		it("shows sample rows in Edit Mode, also with no loot", function()
			feed:SetPreview(true)
			assert.is_true(feed.frame.shown)
			feed:Draw(0)
			-- The stuck sample in the first place, and the rows that fit after it;
			-- in place, they rest as rows at rest do, not drawn on every frame.
			assert.same({ "Sample quest item@0", "Sample rare item@42", "Sample item@84" }, layout())
			feed:Draw(5)
			assert.same({ false, 5 + Frames.IDLE }, { feed.moving, feed.nextDraw })
			feed:SetOptions(options({ maxRows = 8 }))
			feed:Draw(0)
			assert.equals(7, #layout())
			feed:SetPreview(false)
			assert.is_false(feed.frame.shown)
		end)

		it("shows an item's or currency's tooltip over its row", function()
			model:Add({ kind = "item", id = 2589, link = LINK, name = "Linen Cloth", amount = 1 }, 0)
			model:Add({ kind = "currency", id = 3008, name = "Valorstones", amount = 1 }, 0)
			feed:Draw(1)
			local item = frameWith("Linen Cloth")
			item.scripts.OnEnter(item)
			assert.same({ LINK, true }, { tooltip.link, tooltip.shown })
			item.scripts.OnLeave(item)
			assert.is_false(tooltip.shown)
			local currency = frameWith("Valorstones")
			currency.scripts.OnEnter(currency)
			assert.equals(3008, tooltip.currency)
		end)

		it("shows money, experience and reputation in full in a tooltip, as an icon cannot", function()
			feed:SetOptions(options({ maxRows = 3 }))
			model:Add({ kind = "money", amount = 10245 }, 0)
			model:Add({ kind = "xp", amount = 12345 }, 0)
			model:Add({ kind = "reputation", name = "Stormwind", amount = -250 }, 0)
			feed:Draw(1)
			local function hover(label)
				local rowFrame = frameWith(label)
				rowFrame.scripts.OnEnter(rowFrame)
				return { tooltip.shown, unpack(tooltip.lines) }
			end
			assert.same({ true, "Money", "10245 copper" }, hover("10245 copper"))
			assert.same({ true, "Experience", "+12,345" }, hover("Experience"))
			assert.same({ true, "Reputation with Stormwind", "-250" }, hover("Reputation with Stormwind"))
		end)

		describe("drawing", function()
			local draws
			local FRAME = 1 / 60

			-- Runs the game's frames for this long, 60 a second, while the feed is
			-- shown; returns the times it drew at.
			local function run(seconds)
				local times = {}
				for _ = 1, math.floor(seconds * 60 + 0.5) do
					ns.Compat.Test.Advance(FRAME)
					if feed.frame.shown then
						local before = draws
						feed.frame.scripts.OnUpdate(feed.frame, FRAME)
						if draws > before then
							times[#times + 1] = ns.Compat.GetTime()
						end
					end
				end
				return times
			end

			before_each(function()
				draws = 0
				local draw = feed.Draw
				feed.Draw = function(...)
					draws = draws + 1
					return draw(...)
				end
			end)

			it("rests while it only shows a warning, and wakes for a new row at once", function()
				feed:SetWarning(GENERAL)
				run(1)
				-- Nothing moves: a few draws a second.
				local resting = #run(1)
				assert.is_true(resting >= 4 and resting <= 6, resting)
				-- A new row draws on the next frame, and on every frame while it fades in.
				model:Add({ kind = "money", amount = 100 }, ns.Compat.GetTime())
				feed:Wake()
				assert.equals(12, #run(0.2))
			end)

			it("rests while it only shows a stuck row", function()
				local quest = model:Add({ kind = "item", id = 1, name = "Letter", link = LINK, icon = 1, amount = 1 },
					ns.Compat.GetTime())
				model:SetSticky(quest, "quest", ns.Compat.GetTime())
				feed:Wake()
				run(7)
				assert.equals(1, #model:Stuck())
				local resting = #run(1)
				assert.is_true(resting >= 4 and resting <= 6, resting)
			end)

			it("draws every frame while a row slides to its place", function()
				model:Add({ kind = "money", amount = 100 }, ns.Compat.GetTime())
				feed:Wake()
				run(1)
				-- A warning comes: the row slides after it over 0.15 seconds, nine frames.
				feed:SetWarning(GENERAL)
				assert.equals(9, #run(0.15))
				assert.same({ "100 copper@42" }, layout())
				local resting = #run(1)
				assert.is_true(resting <= 6, resting)
			end)

			it("rests while the pointer holds a row halfway through its fade, and fades on when it leaves", function()
				model:Add({ kind = "money", amount = 100 }, ns.Compat.GetTime())
				feed:Wake()
				run(6.5)
				feed.frame.mouseOver = true
				run(0.25)
				-- Held: nothing changes, a few draws a second.
				local resting = #run(1)
				assert.is_true(resting <= 6, resting)
				assert.is_true(feed.frame.shown)
				feed.frame.mouseOver = false
				run(1)
				assert.is_false(feed.frame.shown)
			end)

			it("starts a row's fade on time, and draws every frame of it", function()
				local start = ns.Compat.GetTime()
				model:Add({ kind = "money", amount = 100 }, start)
				feed:Wake()
				run(1.1)
				-- A wake-up at an odd moment, so the draws at rest fall between frames
				-- that are 0.2 seconds from the fade's start.
				feed:RefreshOwned()
				run(4.8)
				-- The row fades from 6 to 7 seconds.
				local times = run(1.2)
				local fadeStart = start + 6
				local first, during = nil, 0
				for _, at in ipairs(times) do
					if at >= fadeStart - 1e-6 then
						first = first or at
						if at < fadeStart + 1 then
							during = during + 1
						end
					end
				end
				assert.is_true(first - fadeStart < FRAME, first - fadeStart)
				assert.is_true(during >= 59, during)
				assert.is_false(feed.frame.shown)
			end)
		end)
	end)
end)
