local Loader = require("tests.helpers.loader")
local EditModeHelper = require("tests.helpers.editmode")

-- The roll look window (Modules/Rolls/LookWindow.lua), the options page's
-- rows of the loot rolls' looks, and the Loot Rolls window in Edit Mode.
describe("the roll look window", function()
	local ns, lib, Window, Looks

	local function start(saved)
		local SettingsAPI = require("tests.mocks.SettingsAPI")
		SettingsAPI.Install()
		lib = EditModeHelper.Install()
		ns = Loader.LoadAddon({ gameType = "camelot", skip = {} })
		ns.Compat.Test.SetGlobalStrings({ NEED = "Need", GREED = "Greed", PASS = "Pass", LOOT_ROLLS = "Loot Rolls" })
		Loader.Start(ns, saved)
		lib.SetLayout("Modern")
		Window, Looks = ns.Rolls.LookWindow, ns.Rolls.Looks
	end

	before_each(function()
		start()
	end)

	after_each(function()
		rawset(_G, "LibStub", nil)
	end)

	local function control(path, key)
		return Window.Control(path, key)
	end

	it("opens on the window's look, with its four tabs and its samples", function()
		assert.is_true(Window.Open())
		local frame = Window.window
		assert.same({ "Loot Rolls Window Look: Default", "Window", "Panel", "Texts", "Lines" },
			{ frame.title, frame.tab1.text, frame.tab2.text, frame.tab3.text, frame.tab4.text })
		-- A group's made-up roll to choose on, with its buttons and its timer; under the line a chosen one and a raid's.
		local rows = frame.sampleRows
		assert.same({ true, true, true }, { rows[1].frame:IsShown(), rows[1].buttons[1]:IsShown(), rows[1].timer:IsShown() })
		assert.same({ true, false, true, false }, { rows[2].frame:IsShown(), rows[2].buttons[1]:IsShown(), rows[3].frame:IsShown(),
			rows[3].buttons[1]:IsShown() })
		assert.is_true(frame.sampleWindow.line.shown)
		assert.matches("^Need: ", rows[3].panel.lines[2].text:GetText())
		-- The game's roll frame's look-alikes, a group's and a raid's, a slot apart, each with its panel beside it.
		local cards, panels = frame.sampleCards, frame.samplePanels
		assert.same({ cards[1].frame, cards[2].frame }, { panels[1].frame.points[1][2], panels[2].frame.points[1][2] })
		assert.same({ "TOP", cards[1].frame, "TOP", 0, -ns.RollFrames.SLOT }, cards[2].frame.points[1])
		-- A line per player in the group's panel; the raid's short lines.
		assert.is_nil(panels[1].lines[1].text:GetText():match("^Need: "))
		assert.matches("^Need: ", panels[2].lines[2].text:GetText())
	end)

	it("changes the look from its controls, the samples and the real window following", function()
		Window.Open()
		local opacity = control("window.box", "opacity")
		opacity.slider.callbacks.OnValueChanged[1](nil, 40)
		assert.equals(40, Looks.Value("Default", "window.box", "opacity"))
		assert.equals(0.4, ns.Rolls.LiveWindow.Frame().Bg:GetAlpha())
		-- The panel's side: its own choices.
		local side = control("panel", "side")
		Loader.ui.OpenMenu(side.choice).entries[2].setSelected("left")
		assert.equals("left", Looks.Value("Default", "panel", "side"))
		assert.same({ "RIGHT", "RIGHT" }, { Window.window.samplePanels[1].frame.points[1][1], Window.window.samplePanels[2].frame.points[1][1] })
		-- What greys what: a line border's colour only with a line.
		local borderColor = control("panel.box", "borderColor")
		assert.is_true(borderColor.swatch.enabled)
		Looks.Set("Default", "panel.box", "border", "none")
		assert.is_false(borderColor.swatch.enabled)
	end)

	it("puts the look-alikes beside the window, the window wide enough for them at first, or under it where the samples lack room, the rows in the look's order", function()
		-- A screen with room: the window opens wide enough, the panels at their widest offset too.
		Loader.ui.UIParent:SetSize(1920, 1080)
		Window.Open()
		local frame = Window.window
		local sample, first = frame.sampleWindow, frame.sampleCards[1].frame
		assert.equals(Window.WIDTH, frame.width)
		assert.same({ "TOPLEFT", sample, "TOPRIGHT", 24, 0 }, first.points[1])
		Looks.Set("Default", "panel", "offset", 30)
		assert.same({ "TOPLEFT", sample, "TOPRIGHT", 24, 0 }, first.points[1])
		Looks.Set("Default", "panel", "offset", 4)
		-- Made narrower: under the window; widened over the tabs: beside it again.
		Window.shell:Resize(900, 640)
		Window.shell:Layout(900, 640)
		assert.same({ "TOPLEFT", sample, "BOTTOMLEFT", 0, -24 }, first.points[1])
		Window.shell:SetWide(true)
		assert.same({ "TOPLEFT", sample, "TOPRIGHT", 24, 0 }, first.points[1])
		-- The panels on the left: the look-alikes stand that far in.
		Looks.Set("Default", "panel", "side", "left")
		assert.same({ "TOPLEFT", sample, "TOPRIGHT", 24 + ns.Rolls.Panel.WIDTH + 4, 0 }, first.points[1])
		-- Newest at the bottom, within the rolls to choose on and within the chosen ones.
		local rows = frame.sampleRows
		local function top(row)
			return -row.frame.points[1][5]
		end
		assert.is_true(top(rows[1]) < top(rows[2]) and top(rows[2]) < top(rows[3]))
		Looks.Set("Default", "window.list", "direction", "up")
		assert.is_true(top(rows[1]) < top(rows[3]) and top(rows[3]) < top(rows[2]))
	end)

	it("applies a look to the window or to the panel, as it was opened for", function()
		Looks.store:Create("Raid")
		Window.Open("Raid", "panelLook")
		local frame = Window.window
		assert.same({ "Roll Panel Look: Raid", true }, { frame.title, frame.apply.shown })
		frame.apply.scripts.OnClick(frame.apply)
		assert.same({ "Raid", "Default" }, { Looks.store:Current("panelLook"), Looks.store:Current("windowLook") })
		Window.Open("Raid", "windowLook")
		assert.same({ "Loot Rolls Window Look: Raid", true }, { frame.title, frame.apply.shown })
	end)

	it("stands on the options page as two looks with Edit, greyed where they do nothing", function()
		local page = ns.SettingsPanel.main
		page:Refresh()
		assert.same({ true, true }, { page.panelLook:IsEnabled(), page.windowLook:IsEnabled() })
		ns.Storage:Set("Rolls", "rollIn", "window")
		page:Refresh()
		-- In the window there is no panel beside the game's frames; the window's look stays.
		assert.same({ false, true }, { page.panelLook:IsEnabled(), page.windowLook:IsEnabled() })
		local found
		for _, item in ipairs(page.items) do
			if item.text == "Loot Rolls Window Look" then
				found = item
			end
		end
		assert.is_table(found)
	end)
end)

describe("the Loot Rolls window in Edit Mode", function()
	local ns, lib, LiveWindow

	local function start(saved)
		lib = EditModeHelper.Install()
		ns = Loader.LoadAddon({ gameType = "camelot" })
		ns.Compat.Test.SetGlobalStrings({ NEED = "Need", GREED = "Greed", PASS = "Pass", LOOT_ROLLS = "Loot Rolls" })
		Loader.Start(ns, saved)
		LiveWindow = ns.Rolls.LiveWindow
	end

	after_each(function()
		rawset(_G, "LibStub", nil)
	end)

	it("is a frame of Edit Mode with made-up rolls while it is open, gone after", function()
		start()
		lib.SetLayout("Modern")
		local frame = LiveWindow.Frame()
		assert.equals("Loot Rolls", lib.frames[frame].name)
		assert.is_false(frame:IsShown())
		lib.Fire("enter")
		assert.same({ true, 2 }, { frame:IsShown(), frame.count })
		lib.Fire("exit")
		assert.is_false(frame:IsShown())
	end)

	it("goes under Edit Mode's selection while Edit Mode is open, so it can be picked and dragged", function()
		start()
		lib.SetLayout("Modern")
		local frame = LiveWindow.Frame()
		local selection = lib.frameSelections[frame]
		assert.equals("HIGH", frame:GetFrameStrata())
		lib.Fire("enter")
		-- The selection keeps the game template's strata and level.
		assert.same({ "MEDIUM", 100, "MEDIUM", 1000 },
			{ frame:GetFrameStrata(), frame:GetFrameLevel(), selection:GetFrameStrata(), selection:GetFrameLevel() })
		-- Its size grip over the selection, to change its height there too.
		assert.equals(1001, frame.grip:GetFrameLevel())
		lib.Fire("exit")
		assert.same({ "HIGH", 101 }, { frame:GetFrameStrata(), frame.grip:GetFrameLevel() })
	end)

	it("stays after Edit Mode for a real roll that came in while it was open", function()
		start()
		lib.SetLayout("Modern")
		ns.Storage:Set("Rolls", "rollIn", "window")
		local frame = LiveWindow.Frame()
		lib.Fire("enter")
		ns.Compat.Test.StartRoll(7, { name = "Mail Helm", link = "|cff1eff00|Hitem:100::::::::40|h[Mail Helm]|h|r", quality = 2,
			canNeed = true, canGreed = true })
		assert.equals(3, frame.count)
		lib.Fire("exit")
		-- Only the real roll is left, still to choose on.
		assert.same({ true, 1, 7 }, { frame:IsShown(), frame.count, frame.rows[1].entry.rollID })
	end)

	it("keeps its place per Edit Mode layout, dragged in Edit Mode or with the mouse", function()
		start()
		lib.SetLayout("Modern")
		local frame = LiveWindow.Frame()
		lib.Drag(frame, "TOPLEFT", 100, -200)
		assert.same({ point = "TOPLEFT", x = 100, y = -200 }, ns.Storage:GetSection("positions").LootRolls.Modern)
		-- With the mouse: by its centre.
		_G.UIParent:SetSize(1600, 900)
		frame.scripts.OnDragStart(frame)
		frame.center = { 900, 500 }
		frame.scripts.OnDragStop(frame)
		assert.same({ point = "CENTER", x = 100, y = 50 }, ns.Storage:GetSection("positions").LootRolls.Modern)
		-- Its look may keep it in Edit Mode only.
		ns.Rolls.Looks.Set("Default", "window.place", "drag", false)
		frame.moving = nil
		frame.scripts.OnDragStart(frame)
		assert.is_nil(frame.moving)
	end)

	it("takes the place 0.7 kept for the character as its place in the layout in use, once", function()
		local saved = dofile("tests/fixtures/saved_0_7.lua")()
		start(saved)
		lib.SetLayout("Modern")
		ns.Storage:Set("Rolls", "rollIn", "window")
		ns.Compat.Test.StartRoll(7, { name = "Mail Helm", link = "|cff1eff00|Hitem:100::::::::40|h[Mail Helm]|h|r", quality = 2,
			canNeed = true, canGreed = true })
		local frame = LiveWindow.Frame()
		assert.is_true(frame:IsShown())
		assert.same({ point = "TOPLEFT", x = 120, y = -300 }, ns.Storage:GetSection("positions").LootRolls.Modern)
		local kept = ns.Storage:GetCharacterSection("lootRolls")
		assert.same({ nil, 420 }, { kept.point, kept.height })
	end)

	it("opens its look's window instead of Edit Mode's dialog when picked", function()
		start()
		lib.SetLayout("Modern")
		lib.Fire("enter")
		local selection = lib.frameSelections[LiveWindow.Frame()]
		for _, hook in ipairs(selection.hooks.OnMouseDown) do
			hook(selection)
		end
		assert.is_true(ns.Rolls.LookWindow.IsShown())
		lib.Fire("exit")
	end)
end)
