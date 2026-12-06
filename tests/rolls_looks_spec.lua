local Loader = require("tests.helpers.loader")
local UI = require("tests.mocks.UI")

-- The loot rolls' looks (Modules/Rolls/Looks.lua): named, shared, the Loot
-- Rolls window and the Roll Panel each drawing with the one its profile names.

local HELM = "|cff1eff00|Hitem:100::::::::40|h[Mail Helm]|h|r"

describe("the loot rolls' looks", function()
	local ns, Test, Rolls, Looks, frames

	local function start(saved)
		ns = Loader.LoadAddon({ gameType = "camelot" })
		Test = ns.Compat.Test
		frames = {}
		for index = 1, 4 do
			local frame = UI.NewFake(Loader.ui.UIParent)
			frame.name = "GroupLootFrame" .. index
			frame:Hide()
			frames[index] = frame
		end
		Test.state.gameRollFrames = frames
		Test.SetGlobalStrings({ NEED = "Need", GREED = "Greed", PASS = "Pass", TRANSMOGRIFICATION = "Transmogrification" })
		Loader.Start(ns, saved)
		Rolls, Looks = ns.Rolls.Module, ns.Rolls.Looks
	end

	local function player(name, class, state, number)
		return { name = name, guid = "g-" .. name, class = class, state = state, roll = number }
	end

	local function open(rollID, frame, players)
		Test.StartRoll(rollID, { name = "Mail Helm", link = HELM, quality = 2 })
		frame.rollID = rollID
		frame:Show()
		if players then
			Test.SetLootDrop({ encounterID = 1, listID = rollID, link = HELM, rolls = players })
		end
		return Rolls.PanelOf(frame)
	end

	before_each(function()
		start()
	end)

	it("draw the loot rolls as 0.7 did by default", function()
		local look = Looks.Get("Default")
		assert.same({ fill = "game", color = "000000", opacity = 100, border = "game", borderColor = "ffffff", borderWidth = 1, borderOpacity = 50 },
			look.window.box)
		assert.same({ "auto", 4, 100 }, { look.panel.side, look.panel.offset, look.panel.frameScale })
		assert.same({ 12, 10, true, true, 6 }, { look.texts.item.size, look.texts.names.size, look.lines.advice, look.lines.squares,
			look.lines.raidFrom })
		local panel = open(7, frames[1])
		-- The dark panel with the gold edge.
		assert.same({ 0, 0, 0, 0.75 }, panel.frame.plain.colorTexture)
		assert.same({ 0.6, 128 / 255, 64 / 255, 0.8 }, panel.frame.lines[1].colorTexture)
		assert.equals(1, panel.frame.lines[3].width)
	end)

	it("keep only the values that differ, bring numbers into range, refuse what a path cannot hold", function()
		local store = Looks.store
		store:Create("Raid")
		assert.equals(200, Looks.Set("Raid", "window.place", "scale", 400))
		assert.equals("left", Looks.Set("Raid", "panel", "side", "left"))
		assert.same({ nil, "value" }, { Looks.Set("Raid", "panel.box", "border", "soft") })
		assert.same({ nil, "value" }, { Looks.Set("Raid", "lines", "raidFrom", "six") })
		assert.same({ nil, "missing" }, { Looks.Set("Nothing", "lines", "squares", false) })
		Looks.Set("Raid", "texts.names", "colorMode", "own")
		assert.same({ window = { place = { scale = 200 } }, panel = { side = "left" }, texts = { names = { colorMode = "own" } } }, store:Get("Raid"))
		Looks.Set("Raid", "window.place", "scale", 100)
		assert.is_nil(store:Get("Raid").window)
		assert.equals("left", Looks.Value("Raid", "panel", "side"))
		-- A look from a profile text keeps only what it may hold.
		assert.same({ panel = { box = { opacity = 50 } }, lines = { squares = false } },
			Looks.Clean({ panel = { box = { opacity = 50, border = "soft" }, side = "middle" }, lines = { squares = false, extra = 1 }, other = {} }))
	end)

	it("draw the Roll Panel with the look its profile names, the window with its own", function()
		Looks.store:Create("Panels")
		Looks.Set("Panels", "panel.box", "fill", "none")
		Looks.Set("Panels", "panel.box", "border", "game")
		Looks.store:Use("Panels", "panelLook")
		local panel = open(7, frames[1])
		assert.same({ false, "TooltipDefaultLayout", false }, { panel.frame.plain.shown, panel.frame.edge.layoutName, panel.frame.lines[1].shown })
		-- The window keeps the Default look.
		assert.equals("game", ns.Rolls.LiveWindow.Frame().look.window.box.border)
		assert.equals(Looks.Get("Default"), ns.Rolls.LiveWindow.Frame().look)
	end)

	it("place the Roll Panel on the look's side, its offset away", function()
		frames[2].GetRight = function() return 1800 end
		Loader.ui.UIParent.GetRight = function() return 1920 end
		-- Where there is room: the left, near the screen's right edge.
		assert.same({ "RIGHT", frames[2], "LEFT", -4, 0 }, open(8, frames[2]).frame.points[1])
		Looks.Set("Default", "panel", "side", "right")
		Looks.Set("Default", "panel", "offset", 10)
		frames[2]:Hide()
		assert.same({ "LEFT", frames[2], "RIGHT", 10, 0 }, open(9, frames[2]).frame.points[1])
		Looks.Set("Default", "panel", "side", "left")
		assert.same({ "RIGHT", frames[1], "LEFT", -10, 0 }, open(10, frames[1]).frame.points[1])
	end)

	it("draw a raid's short lines from the look's number of players, the squares only while asked", function()
		local players = {}
		for index = 1, 4 do
			players[index] = player("P" .. index, "MAGE", 2, 10 + index)
		end
		local panel = open(7, frames[1], players)
		assert.equals("P1", panel.lines[1].text:GetText():match("P1"))
		Looks.Set("Default", "lines", "raidFrom", 4)
		assert.matches("^Need: 0", panel.lines[2].text:GetText())
		Looks.Set("Default", "lines", "raidFrom", 6)
		assert.matches("P1", panel.lines[1].text:GetText())
	end)

	it("show the names in a colour of their own, without the class colours", function()
		local panel = open(7, frames[1], { player("Brina", "MAGE", 2, 40) })
		assert.matches("|c", panel.lines[1].text:GetText(), 1, true)
		Looks.Set("Default", "texts.names", "colorMode", "own")
		Looks.Set("Default", "texts.names", "color", "00ff00")
		assert.same({ "Brina", { 0, 1, 0 } }, { panel.lines[1].text:GetText(), panel.lines[1].text.color })
		Looks.Set("Default", "texts.names", "size", 14)
		assert.equals(14, panel.lines[1].text.font[2])
	end)

	it("turn 0.7's window opacity and border into a look, profiles with the same ones sharing it", function()
		local db = ns.Migrations.Run(ns.Migrations.account, dofile("tests/fixtures/saved_0_7.lua")().LootomanDB)
		-- Party, then Solo by name: both had 40 % without the border.
		assert.same({ Party = { window = { box = { opacity = 40, border = "none" } } } }, db.sections.rollLooks)
		assert.same({ "Party", "Party" }, { db.profiles.Party.modules.Rolls.windowLook, db.profiles.Solo.modules.Rolls.windowLook })
		assert.is_nil(db.profiles.Party.modules.Rolls.windowOpacity)
		assert.is_nil(db.profiles.Raid.modules.Rolls.windowLook)
		-- And drawn as they were.
		start({ LootomanDB = db })
		ns.Profiles.Switch("Solo")
		local frame = ns.Rolls.LiveWindow.Frame()
		assert.same({ 0.4, false }, { frame.Bg:GetAlpha(), frame.NineSlice:IsShown() })
	end)
end)

describe("the Loot Rolls window's rows in a look", function()
	local ns, Test, LiveWindow, Looks

	before_each(function()
		ns = Loader.LoadAddon({ gameType = "camelot" })
		Test = ns.Compat.Test
		Test.SetGlobalStrings({ NEED = "Need", GREED = "Greed", PASS = "Pass", LOOT_ROLLS = "Loot Rolls" })
		Loader.Start(ns)
		LiveWindow, Looks = ns.Rolls.LiveWindow, ns.Rolls.Looks
		ns.Storage:Set("Rolls", "rollIn", "window")
	end)

	local function roll(rollID)
		Test.state.rollTimes = Test.state.rollTimes or {}
		Test.state.rollTimes[rollID] = 45000
		Test.StartRoll(rollID, { name = "Mail Helm", link = HELM, quality = 2, canNeed = true, canGreed = true })
		return LiveWindow.Frame()
	end

	it("give the item its own colour and the timer its kind and colour", function()
		local frame = roll(7)
		local row = frame.rows[1]
		assert.matches("|c", row.item.name:GetText(), 1, true)
		assert.is_true(row.timer:IsShown())
		Looks.Set("Default", "texts.item", "colorMode", "own")
		assert.equals("Mail Helm", frame.rows[1].item.name:GetText())
		-- From green to red as it runs out.
		Looks.Set("Default", "window.timer", "colorMode", "time")
		ns.Rolls.DropRow.SetTimer(frame.rows[1], 0.25)
		assert.same({ 0.75, 0.25, 0 }, frame.rows[1].timer.statusBarColor)
		-- The seconds left, where the roll's length is known.
		Looks.Set("Default", "window.timer", "kind", "seconds")
		row = frame.rows[1]
		assert.same({ false, true }, { row.timer:IsShown(), row.seconds:IsShown() })
		ns.Rolls.DropRow.SetTimer(row, 0.5)
		assert.equals("30", row.seconds:GetText())
		-- A plate around the seconds comes and goes with them.
		Looks.Set("Default", "texts.status", "plate", true)
		row = frame.rows[1]
		assert.is_true(row.seconds.lookPlate:IsShown())
		Looks.Set("Default", "window.timer", "kind", "bar")
		row = frame.rows[1]
		assert.same({ false, false }, { row.seconds:IsShown(), row.seconds.lookPlate:IsShown() })
	end)

	it("hide whether to need while the look leaves it out, and set the rows' gap and order", function()
		local frame = roll(7)
		roll(8)
		-- Newest at the top: 8, then 7.
		assert.same({ 8, 7 }, { frame.rows[1].entry.rollID, frame.rows[2].entry.rollID })
		Looks.Set("Default", "window.list", "direction", "up")
		assert.same({ 7, 8 }, { frame.rows[1].entry.rollID, frame.rows[2].entry.rollID })
		local first = frame.rows[2].y
		Looks.Set("Default", "window.list", "gap", 12)
		assert.equals(first + 8, frame.rows[2].y)
		Looks.Set("Default", "lines", "advice", false)
		assert.is_false(frame.rows[1].item.advice:IsShown())
	end)
end)
