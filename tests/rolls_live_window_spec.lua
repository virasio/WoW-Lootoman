local Loader = require("tests.helpers.loader")
local RollsHelper = require("tests.helpers.rolls")
local UI = require("tests.mocks.UI")

-- The live window, Loot Rolls, where the game has no loot history window of
-- its own (Modules/Rolls/LiveWindow.lua).

local function link(id, name)
	return ("|cff1eff00|Hitem:%d::::::::40|h[%s]|h|r"):format(id, name)
end

local HELM, RING, BOOTS = link(100, "Mail Helm"), link(200, "Ring"), link(300, "Boots")

describe("the live window", function()
	local ns, Test, LiveWindow, frames

	local function start(saved, before)
		ns = Loader.LoadAddon({ gameType = "camelot" })
		Test = ns.Compat.Test
		frames = {}
		for index = 1, 4 do
			frames[index] = UI.NewFake(Loader.ui.UIParent)
			frames[index]:Hide()
		end
		Test.state.gameRollFrames = frames
		Test.SetGlobalStrings({ NEED = "Need", GREED = "Greed", PASS = "Pass", LOOT_ROLLS = "Loot Rolls" })
		Test.SetGroup(true)
		Test.SetUnits({
			player = { name = "Tester", class = "WARRIOR", level = 30, guid = Test.state.playerGUID },
			party1 = { name = "Brina", class = "MAGE", level = 30, guid = "g-brina" },
		})
		if before then
			before()
		end
		Loader.Start(ns, saved)
		LiveWindow = ns.Rolls.LiveWindow
		ns.Rolls.Groups.Joined(1, "Party-1")
	end

	-- The player's choice, and the moment the window waits for the game's own.
	local function choose(rollID, rollType)
		Test.ChooseRoll(rollID, rollType)
		Test.Advance(LiveWindow.WAIT)
	end

	local function player(name, class, state, number)
		return { name = name, guid = "g-" .. name:lower(), class = class, state = state, roll = number }
	end

	-- The items of the shown rows, top to bottom.
	local function items()
		local list = {}
		local window = LiveWindow.Frame()
		for index = 1, window.count or 0 do
			list[index] = window.rows[index].item.name:GetText()
		end
		return list
	end

	before_each(function()
		start()
	end)

	it("opens at the player's choice, a pass too, with that roll at the top and the group's other rolls going", function()
		local window = LiveWindow.Frame()
		assert.same({ false, "Loot Rolls", "LootomanLootRolls" }, { window:IsShown(), window.title, window.name })
		Test.StartRoll(7, { name = "Mail Helm", link = HELM, quality = 2 })
		Test.SetLootDrop({ encounterID = 1, listID = 1, link = HELM, rolls = { player("Brina", "MAGE", 4), player("Tester", "WARRIOR", 4) } })
		Test.SetLootDrop({ encounterID = 1, listID = 2, link = RING, rolls = { player("Brina", "MAGE", 0, 50) } })
		Test.SetLootDrop({ encounterID = 1, listID = 3, link = BOOTS, rolls = { player("Brina", "MAGE", 5) }, allPassed = true })
		choose(7, 0)
		assert.is_true(window:IsShown())
		-- The finished drop before it opened is not taken in.
		assert.same({ "|cff1eff00Mail Helm|r", "|cff1eff00Ring|r" }, items())
		-- Only the roll that brought it is lit, for a moment.
		assert.same({ true, false }, { window.rows[1].light:IsShown(), window.rows[2].light:IsShown() })
		-- At first on the screen's left, vertically centred: not on the game's
		-- container, which the game lays out nowhere while it is hidden.
		assert.same({ "LEFT", Loader.ui.UIParent, "LEFT", 40, 0 }, window.points[1])
		-- Half as wide as before: each row's panel under its item.
		assert.same({ 248, "below" }, { window:GetWidth(), window.rows[1].layout })
		-- Each row's panel is its own, with the drop's choices.
		assert.equals(window.rows[2].frame, window.rows[2].panel.frame.parent)
		assert.matches("Brina", window.rows[2].panel.lines[1].text:GetText())
	end)

	it("takes in drops new since it opened, newest first, follows their choices, and forgets them when closed", function()
		local window = LiveWindow.Frame()
		Test.StartRoll(7, { name = "Mail Helm", link = HELM, quality = 2 })
		Test.SetLootDrop({ encounterID = 1, listID = 1, link = HELM, rolls = { player("Brina", "MAGE", 4) } })
		choose(7, 3)
		Test.SetLootDrop({ encounterID = 2, listID = 1, link = RING, rolls = { player("Brina", "MAGE", 4) } })
		assert.same({ "|cff1eff00Ring|r", "|cff1eff00Mail Helm|r" }, items())
		-- A drop that comes later is new: lit.
		assert.is_true(window.rows[1].light:IsShown())
		Test.SetLootDrop({ encounterID = 2, listID = 1, link = RING, rolls = { player("Brina", "MAGE", 0, 61) } })
		assert.equals("61", window.rows[1].panel.lines[1].roll:GetText())
		-- A second choice while it is open adds nothing twice.
		choose(7, 3)
		assert.equals(2, window.count)
		Loader.ui.PressEscape()
		assert.is_false(window:IsShown())
		-- The next choice opens it with that roll alone (the others are over).
		Test.SetLootDrop({ encounterID = 2, listID = 1, link = RING, rolls = { player("Brina", "MAGE", 0, 61) }, winner = player("Brina", "MAGE", 0, 61) })
		Test.SetLootDrop({ encounterID = 1, listID = 1, link = HELM, rolls = { player("Brina", "MAGE", 5) }, allPassed = true })
		Test.StartRoll(8, { name = "Boots", link = BOOTS, quality = 2 })
		choose(8, 0)
		assert.same({ "|cff1eff00Boots|r" }, items())
	end)

	it("shows a roll's drop once when the whole loot history is read again, and redraws once for it", function()
		local window = LiveWindow.Frame()
		-- A run's earlier drops, over before the window opened.
		for listID = 1, 30 do
			Test.state.lootDrops[#Test.state.lootDrops + 1] = { encounterID = 1, listID = listID, link = BOOTS,
				rolls = { player("Brina", "MAGE", 5) }, allPassed = true }
		end
		Test.FireEvent("LOOT_HISTORY_UPDATE_ENCOUNTER", 1)
		Test.StartRoll(7, { name = "Mail Helm", link = HELM, quality = 2 })
		choose(7, 0)
		assert.same({ "|cff1eff00Mail Helm|r" }, items())
		-- The roll's drop comes with a refresh of the encounter, not on its own.
		Test.state.lootDrops[#Test.state.lootDrops + 1] = { encounterID = 2, listID = 1, link = HELM,
			rolls = { player("Brina", "MAGE", 4), player("Tester", "WARRIOR", 4) } }
		local redraws, redraw = 0, LiveWindow.Redraw
		LiveWindow.Redraw = function(...)
			redraws = redraws + 1
			return redraw(...)
		end
		Test.FireEvent("LOOT_HISTORY_UPDATE_ENCOUNTER", 2)
		LiveWindow.Redraw = redraw
		assert.equals(1, redraws)
		assert.same({ "|cff1eff00Mail Helm|r" }, items())
		assert.matches("Brina", window.rows[1].panel.lines[1].text:GetText())
	end)

	it("opens with the roll you chose, also when you chose last and the game ended it at once", function()
		local window = LiveWindow.Frame()
		Test.StartRoll(7, { name = "Mail Helm", link = HELM, quality = 2 })
		Test.SetLootDrop({ encounterID = 1, listID = 1, link = HELM, rolls = { player("Brina", "MAGE", 3, 40), player("Tester", "WARRIOR", 4) } })
		Test.ChooseRoll(7, 2)
		-- The game ends the roll for you at once, and, as you were last, for everyone.
		Test.CancelRoll(7)
		Test.SetLootDrop({ encounterID = 1, listID = 1, link = HELM, rolls = { player("Brina", "MAGE", 3, 40), player("Tester", "WARRIOR", 3, 61) },
			winner = player("Tester", "WARRIOR", 3, 61) })
		Test.Advance(LiveWindow.WAIT)
		assert.same({ true, { "|cff1eff00Mail Helm|r" } }, { window:IsShown(), items() })
		assert.matches("Tester", window.rows[1].item.status:GetText())
		-- Every drop after it joins it.
		Test.SetLootDrop({ encounterID = 1, listID = 2, link = RING, rolls = { player("Brina", "MAGE", 4) } })
		assert.same({ "|cff1eff00Ring|r", "|cff1eff00Mail Helm|r" }, items())
	end)

	it("opens with the roll you chose when the game ended it before its drop came, and fills as the drop comes", function()
		local window = LiveWindow.Frame()
		Test.StartRoll(7, { name = "Mail Helm", link = HELM, quality = 2 })
		Test.ChooseRoll(7, 0)
		Test.CancelRoll(7)
		Test.Advance(LiveWindow.WAIT)
		assert.same({ true, { "|cff1eff00Mail Helm|r" } }, { window:IsShown(), items() })
		Test.SetLootDrop({ encounterID = 1, listID = 1, link = HELM, rolls = { player("Brina", "MAGE", 4), player("Tester", "WARRIOR", 5) } })
		assert.same({ "|cff1eff00Mail Helm|r" }, items())
		assert.matches("Brina", window.rows[1].panel.lines[1].text:GetText())
	end)

	it("keeps its rows as they were after the game clears its loot history", function()
		local window = LiveWindow.Frame()
		Test.StartRoll(7, { name = "Mail Helm", link = HELM, quality = 2 })
		Test.SetLootDrop({ encounterID = 1, listID = 1, link = HELM, rolls = { player("Brina", "MAGE", 0, 44) } })
		choose(7, 5)
		Test.SetLootDrop({ encounterID = 1, listID = 1, link = HELM, rolls = { player("Brina", "MAGE", 0, 44) }, winner = player("Brina", "MAGE", 0, 44) })
		Test.FireEvent("LOOT_HISTORY_CLEAR_HISTORY")
		-- The roll is still open, its drop gone: the history draws it.
		assert.matches("Brina|r 44$", window.rows[1].item.status:GetText())
		Test.FireEvent("CANCEL_LOOT_ROLL", 7)
		assert.same({ "|cff1eff00Mail Helm|r" }, items())
		assert.matches("Brina|r 44$", window.rows[1].item.status:GetText())
	end)

	it("follows an exception made on one of its rows' lines", function()
		Test.SetItems({ [100] = { name = "Mail Helm", link = HELM, quality = 2, classID = 4, subclassID = 3, equipLoc = "INVTYPE_HEAD", bindType = 1, stats = {} } })
		ns.Storage:Set("Rolls", "ninja", true)
		local window = LiveWindow.Frame()
		Test.StartRoll(7, { name = "Mail Helm", link = HELM, quality = 2 })
		Test.SetLootDrop({ encounterID = 1, listID = 1, link = HELM, rolls = { player("Brina", "MAGE", 0, 50) } })
		choose(7, 3)
		local line = window.rows[1].panel.lines[1]
		assert.is_truthy(line.text:GetText():find("RaidTargetingIcon", 1, true))
		-- The right click's menu, as on the panels.
		line.scripts.OnClick(line, "RightButton")
		Loader.ui.contextMenu.entries[1].callback()
		assert.is_truthy(window.rows[1].panel.lines[1].text:GetText():find("ReadyCheck-Ready", 1, true))
	end)

	it("keeps where the player put it, for the character, across sessions", function()
		local window = LiveWindow.Frame()
		Test.StartRoll(7, { name = "Mail Helm", link = HELM, quality = 2 })
		choose(7, 0)
		-- Dragged somewhere else.
		window:ClearAllPoints()
		window:SetPoint("TOPLEFT", Loader.ui.UIParent, "TOPLEFT", 500, -300)
		window.scripts.OnDragStop(window)
		local char = Test.state.saved.LootomanCharDB
		assert.same({ point = "TOPLEFT", relativePoint = "TOPLEFT", x = 500, y = -300, height = LiveWindow.HEIGHT }, char.sections.lootRolls)
		-- The next session opens it there.
		start({ LootomanCharDB = char })
		window = LiveWindow.Frame()
		Test.StartRoll(8, { name = "Mail Helm", link = HELM, quality = 2 })
		choose(8, 0)
		assert.same({ "TOPLEFT", Loader.ui.UIParent, "TOPLEFT", 500, -300 }, window.points[#window.points])
	end)

	it("takes its height from its corner, never under a whole row and the next item, and keeps it", function()
		local window = LiveWindow.Frame()
		assert.same({ LiveWindow.WIDTH, LiveWindow.MIN_HEIGHT, LiveWindow.WIDTH }, { unpack(window.resizeBounds, 1, 3) })
		assert.is_true(window.resizable)
		-- A row to choose on at its tallest, and the next item's line.
		local Panel, DropRow = ns.Rolls.Panel, ns.Rolls.DropRow
		assert.equals(LiveWindow.TOP + DropRow.BELOW_ITEM + DropRow.ADVICE + DropRow.BUTTON + DropRow.TIMER + Panel.MAX_HEIGHT + 3 * 2
			+ LiveWindow.GAP + DropRow.BELOW_ITEM + LiveWindow.PAD, LiveWindow.MIN_HEIGHT)
		Test.StartRoll(7, { name = "Mail Helm", link = HELM, quality = 2 })
		choose(7, 0)
		assert.equals(LiveWindow.HEIGHT, window:GetHeight())
		-- From its bottom right corner, from where the mouse is.
		window.grip.scripts.OnMouseDown(window.grip)
		assert.same({ "BOTTOMRIGHT", true }, { window.sizing, window.sizingFromMouse })
		window:SetHeight(320)
		window.grip.scripts.OnMouseUp(window.grip)
		assert.is_nil(window.sizing)
		local char = Test.state.saved.LootomanCharDB
		assert.equals(320, char.sections.lootRolls.height)
		-- The next session opens it so high; a height kept under the least, or
		-- above the screen, comes back within them.
		start({ LootomanCharDB = char })
		window = LiveWindow.Frame()
		Test.StartRoll(8, { name = "Mail Helm", link = HELM, quality = 2 })
		choose(8, 0)
		assert.equals(320, window:GetHeight())
		char.sections.lootRolls.height = 10
		start({ LootomanCharDB = char })
		Test.StartRoll(9, { name = "Mail Helm", link = HELM, quality = 2 })
		choose(9, 0)
		assert.equals(LiveWindow.MIN_HEIGHT, LiveWindow.Frame():GetHeight())
		Loader.ui.UIParent.height = 700
		char.sections.lootRolls.height = 5000
		start({ LootomanCharDB = char })
		Loader.ui.UIParent.height = 700
		Test.StartRoll(10, { name = "Mail Helm", link = HELM, quality = 2 })
		choose(10, 0)
		assert.equals(700, LiveWindow.Frame():GetHeight())
	end)

	it("stays closed with its option off", function()
		ns.Storage:Set("Rolls", "liveWindow", false)
		Test.StartRoll(7, { name = "Mail Helm", link = HELM, quality = 2 })
		choose(7, 0)
		assert.is_false(LiveWindow.Frame():IsShown())
	end)

	it("waits a moment after the choice, and stays closed when the game opens its own loot history window meanwhile", function()
		Test.StartRoll(7, { name = "Mail Helm", link = HELM, quality = 2 })
		Test.ChooseRoll(7, 0)
		assert.is_false(LiveWindow.Frame():IsShown())
		-- As retail opens its Loot Rolls window after a choice.
		Test.state.gameLootHistoryShown = true
		Test.Advance(LiveWindow.WAIT)
		assert.is_false(LiveWindow.Frame():IsShown())
		-- Where the game's frame exists but never shows (WoW Forever), it opens.
		Test.state.gameLootHistoryShown = false
		Test.StartRoll(8, { name = "Mail Helm", link = HELM, quality = 2 })
		choose(8, 0)
		assert.is_true(LiveWindow.Frame():IsShown())
	end)

	it("never exists while the loot rolls are off", function()
		start({ LootomanDB = { schema = 4, profiles = { Default = { modules = { Rolls = { enabled = false } } } } } })
		assert.is_nil(LiveWindow.Frame())
	end)

	it("closes as the loot rolls turn off", function()
		Test.StartRoll(7, { name = "Mail Helm", link = HELM, quality = 2 })
		choose(7, 0)
		RollsHelper.Off(ns)
		assert.is_false(LiveWindow.Frame():IsShown())
	end)
end)

describe("the live window's options", function()
	local ns

	local function page()
		local SettingsAPI = require("tests.mocks.SettingsAPI")
		SettingsAPI.Install()
		ns = Loader.LoadAddon({ gameType = "camelot", skip = {} })
		Loader.Start(ns)
		local found = {}
		for index, item in ipairs(ns.SettingsPanel.main.items) do
			if item.text then
				found[item.text] = { index = index, item = item }
			end
		end
		return found
	end

	it("are on the options page, under the loot rolls' heading: the window after your choice, under Roll In", function()
		local found = page()
		local window, rollIn = found["Open the Loot Rolls Window After Your Choice"], found["Roll In"]
		assert.same({ 48, true }, { window.item.indent, window.index > rollIn.index })
		-- Its background's opacity and its border are its look's now.
		assert.is_nil(found["Background Opacity"])
		assert.is_nil(found["Show the Border"])
	end)

	it("give the window its look at once: the border, and the background's opacity", function()
		page()
		local Looks = ns.Rolls.Looks
		local frame = ns.Rolls.LiveWindow.Frame()
		-- As 0.7 drew it: the game's background and frame.
		assert.same({ true, 1, { "TOPLEFT", 6, -20 } }, { frame.NineSlice:IsShown(), frame.Bg:GetAlpha(), frame.Bg.points[1] })
		Looks.Set("Default", "window.box", "opacity", 40)
		assert.equals(0.4, frame.Bg:GetAlpha())
		Looks.Set("Default", "window.box", "border", "none")
		assert.same({ false, frame, 0.4 }, { frame.NineSlice:IsShown(), frame.Bg.allPoints, frame.Bg:GetAlpha() })
		Looks.Set("Default", "window.box", "border", "game")
		assert.same({ true, { "BOTTOMRIGHT", -2, 2 } }, { frame.NineSlice:IsShown(), frame.Bg.points[2] })
		-- A colour of its own instead of the game's background; a line round it.
		Looks.Set("Default", "window.box", "fill", "color")
		Looks.Set("Default", "window.box", "border", "line")
		assert.same({ false, true, true }, { frame.Bg.shown, frame.lookBox.plain.shown, frame.lookBox.lines[1].shown })
		-- Its scale.
		Looks.Set("Default", "window.place", "scale", 150)
		assert.equals(1.5, frame:GetScale())
		-- Another look for the window: the profile's choice.
		ns.Rolls.Looks.store:Create("Bright")
		ns.Rolls.Looks.store:Use("Bright", "windowLook")
		assert.same({ 1, true, 1 }, { frame.Bg:GetAlpha(), frame.NineSlice:IsShown(), frame:GetScale() })
		-- At the next login too.
		Looks.Set("Bright", "window.box", "opacity", 0)
		local saved = ns.Compat.Test.state.saved.LootomanDB
		ns = Loader.LoadAddon({ gameType = "camelot" })
		Loader.Start(ns, { LootomanDB = saved })
		frame = ns.Rolls.LiveWindow.Frame()
		assert.same({ 0, true }, { frame.Bg:GetAlpha(), frame.NineSlice:IsShown() })
	end)
end)
