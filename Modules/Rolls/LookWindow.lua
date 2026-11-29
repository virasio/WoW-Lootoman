local _, ns = ...
local L, LookControls, LookDraw = ns.L, ns.LookControls, ns.LookDraw

-- The roll look window: a look window (Modules/Shared/LookWindow.lua) for
-- the loot rolls' looks (Looks.lua), opened for the Loot Rolls window's look
-- or the Roll Panel's (its Apply makes the profile use it there). Its tabs:
-- Window (its background and border, its place and scale, its rows, its
-- timer), Panel (its box, its side, offset and the game frame's scale while
-- moved), Texts (the item, the names, the rolls, how the roll stands, whether
-- to need) and Lines (what is shown). Its samples, drawn by the loot rolls'
-- own code in the look: the Loot Rolls window with a made-up roll to choose
-- on and a chosen one, and a look-alike of the game's roll frame with its
-- Roll Panel.
ns.Rolls = ns.Rolls or {}
local RollLookWindow = {}
ns.Rolls.LookWindow = RollLookWindow
local RollLooks, DropRow, Panel = ns.Rolls.Looks, ns.Rolls.DropRow, ns.Rolls.Panel

RollLookWindow.NAME = "LootomanRollLookWindow"

local shell

-- The menus of the roll looks, one for each setting naming a look.
local function newMenu(key)
	return ns.LookMenu.New({
		store = RollLooks.store,
		key = key,
		collection = "rollLooks",
		edit = function(name)
			RollLookWindow.Open(name, key)
		end,
		editTooltip = L["Opens the window of this look, to change how the loot rolls look."],
		resetText = L["Return look “%s” to the defaults?"],
		resetTooltip = L["Returns every option of this look to its default."],
	})
end
RollLookWindow.windowMenu = newMenu("windowLook")
RollLookWindow.panelMenu = newMenu("panelLook")

-- Each tab's parts, with their headings.
local TABS = {
	{ title = L["Window"], parts = { { "window.box", L["Background and Border"] }, { "window.place", L["Place and Size"] },
		{ "window.list", L["Rows"] }, { "window.timer", L["Timer"] } } },
	{ title = L["Panel"], parts = { { "panel.box", L["Background and Border"] }, { "panel", L["Beside the Game's Roll Frame"] } } },
	{ title = L["Texts"], parts = { { "texts.item", L["Item"] }, { "texts.names", L["Names"] }, { "texts.rolls", L["Rolls"] },
		{ "texts.status", L["How the Roll Stands"] }, { "texts.advice", L["Whether to Need"] } } },
	{ title = L["Lines"], parts = { { "lines", L["What Is Shown"] } } },
}
-- The labels, choices and formats of the loot rolls' own parts.
local OPTIONS = {
	panel = {
		labels = { side = L["Side"], offset = L["Offset"], frameScale = L["Frame Scale"] },
		choiceNames = { side = { auto = L["Where There Is Room"], left = L["Left"], right = L["Right"] } },
		formats = { frameScale = L["%d %%"] },
		steps = { frameScale = 5 },
	},
	lines = {
		labels = { advice = L["Whether to Need"], squares = L["Squares in a Raid"], raidFrom = L["A Raid From"] },
		formats = { raidFrom = L["%d players"] },
	},
}

local window
local controls = {}
local updating = false

local function edited()
	return shell.edited
end

-- A path's values as drawn, for what greys what.
local function partOf(path)
	local look = RollLooks.Get(edited())
	local group, part = path:match("^(%w+)%.(%w+)$")
	if part then
		return look[group][part]
	elseif path == "panel" then
		return look.panel
	end
	return look[path]
end

local function buildTab(panel, tab)
	local scroll = CreateFrame("ScrollFrame", nil, panel, "ScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 0, 0)
	scroll:SetPoint("BOTTOMRIGHT", -26, 0)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(ns.LookWindow.PANEL_WIDTH - 40, 10)
	scroll:SetScrollChild(content)
	local y = -4
	for _, entry in ipairs(tab.parts) do
		local path, heading = entry[1], entry[2]
		local header = LookControls.Create(content, { kind = "header", label = heading }, y, {})
		controls[#controls + 1] = header
		y = y - header.height
		local settings = LookControls.Settings(RollLooks.SPECS[path], OPTIONS[path])
		local built
		built, y = LookControls.Build(content, settings, y, {
			get = function(setting)
				return RollLooks.Value(edited(), path, setting.key)
			end,
			set = function(setting, value)
				RollLooks.Set(edited(), path, setting.key, value)
			end,
			updating = function()
				return updating
			end,
			part = function()
				return partOf(path)
			end,
		})
		for _, control in ipairs(built) do
			control.path = path
			controls[#controls + 1] = control
		end
		y = y - 8
	end
	content:SetHeight(-y + 10)
end

-- The samples: a Loot Rolls window with two made-up rows, and a look-alike of
-- the game's roll frame with its panel under it.
local function buildSamples(win)
	window = win.frame
	RollLookWindow.window = window
	local stage = window.stage
	local sample = CreateFrame("Frame", nil, stage)
	sample:SetSize(ns.Rolls.LiveWindow.WIDTH, 200)
	sample.title = sample:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	sample.title:SetPoint("TOP", sample, "TOP", 0, -5)
	sample.title:SetText(ns.Compat.GetGlobalString("LOOT_ROLLS") or L["Loot Rolls"])
	window.sampleWindow = sample
	window.sampleRows = { DropRow.New(sample, "below"), DropRow.New(sample, "below") }
	window.sampleViews = { ns.Rolls.Demo.SampleView("choose"), ns.Rolls.Demo.SampleView("chosen") }
	local card = ns.RollLookalike.New(stage)
	window.sampleCard = card
	ns.RollLookalike.Fill(card, ns.Rolls.Demo.Items()[1])
	window.samplePanel = Panel.New(stage)
	window.samplePanelView = ns.Rolls.Demo.SampleView("raid")
end

-- The samples and the controls, in the edited look.
local function refresh()
	local look = RollLooks.Get(edited())
	local margin = ns.LookWindow.STAGE_MARGIN
	local sample = window.sampleWindow
	LookDraw.Box(sample, look.window.box, { where = "window" })
	sample:ClearAllPoints()
	sample:SetPoint("TOPLEFT", window.stage, "TOPLEFT", margin, -margin)
	local y = ns.Rolls.LiveWindow.TOP
	local order = { 1, 2 }
	if look.window.list.direction == "up" then
		order = { 2, 1 }
	end
	for _, index in ipairs(order) do
		local row = window.sampleRows[index]
		row.look = look
		row.frame:ClearAllPoints()
		row.frame:SetPoint("TOPLEFT", sample, "TOPLEFT", ns.Rolls.LiveWindow.PAD, -y)
		y = y + DropRow.Draw(row, window.sampleViews[index]) + look.window.list.gap
	end
	sample:SetHeight(y + ns.Rolls.LiveWindow.PAD)
	local card = window.sampleCard
	card.frame:ClearAllPoints()
	card.frame:SetPoint("TOPLEFT", sample, "BOTTOMLEFT", 0, -2 * margin)
	card.frame:SetScale(look.panel.frameScale / 100)
	card.frame:Show()
	Panel.Show(window.samplePanel, card.frame, window.samplePanelView, nil, look)
	updating = true
	for _, control in ipairs(controls) do
		control.update()
	end
	updating = false
end

shell = ns.LookWindow.New({
	name = RollLookWindow.NAME,
	store = RollLooks.store,
	key = "windowLook",
	title = function(display, key)
		return (key == "panelLook" and L["Roll Panel Look: %s"] or L["Loot Rolls Window Look: %s"]):format(display)
	end,
	-- The window's dropdown is the menu of the setting it applies to.
	menu = function(callbacks)
		return function(owner, root)
			local menu = shell.key == "panelLook" and RollLookWindow.panelMenu or RollLookWindow.windowMenu
			menu:Generator(callbacks)(owner, root)
		end
	end,
	use = function(name, key)
		RollLooks.store:Use(name, key)
	end,
	-- The Loot Rolls window's place, at the far end of the top row.
	resetPosition = {
		enabled = function()
			local frame = ns.Rolls.LiveWindow.Frame()
			return frame ~= nil and frame.editMode == true and ns.EditMode.LayoutName() ~= nil
		end,
		click = function()
			local frame = ns.Rolls.LiveWindow.Frame()
			if frame then
				ns.EditMode.ResetPosition(frame)
			end
		end,
		tooltip = L["Puts the Loot Rolls window back at its default place in the current Edit Mode layout."],
	},
	tabs = {
		{ title = TABS[1].title, build = function(panel)
			buildTab(panel, TABS[1])
		end },
		{ title = TABS[2].title, build = function(panel)
			buildTab(panel, TABS[2])
		end },
		{ title = TABS[3].title, build = function(panel)
			buildTab(panel, TABS[3])
		end },
		{ title = TABS[4].title, build = function(panel)
			buildTab(panel, TABS[4])
		end },
	},
	buildSamples = buildSamples,
	refresh = refresh,
})
RollLookWindow.shell = shell

-- Opens the window on a look (the profile's, without one), for the setting
-- it applies to: "windowLook" (the default) or "panelLook".
function RollLookWindow.Open(name, key)
	shell.key = key or "windowLook"
	return shell:Open(name)
end

function RollLookWindow.OpenFromEditMode(key)
	shell.key = key or "windowLook"
	shell:OpenFromEditMode()
end

function RollLookWindow.CloseFromEditMode()
	shell:CloseFromEditMode()
end

function RollLookWindow.IsShown()
	return shell:IsShown()
end

-- A control of the window, by its part's path and its key (for tests).
function RollLookWindow.Control(path, key)
	for _, control in ipairs(controls) do
		if control.path == path and control.setting.key == key then
			return control
		end
	end
end

-- A row of the options page: a look's dropdown with Edit beside it, for the
-- window's look or the panel's.
function RollLookWindow.AddRow(page, indent, key, label, tooltip, enabledWhen)
	local menu = key == "panelLook" and RollLookWindow.panelMenu or RollLookWindow.windowMenu
	local row = page:NewRow()
	local dropdown = page:NewDropdown(row)
	dropdown:SetupMenu(menu:Build())
	page:AddRow(label, dropdown, { indent = indent, height = 30, tooltip = tooltip })
	local edit = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
	edit:SetSize(90, 22)
	edit:SetPoint("LEFT", dropdown, "RIGHT", 8, 0)
	edit:SetText(L["Edit"])
	edit:SetScript("OnClick", function()
		RollLookWindow.Open(nil, key)
	end)
	edit:SetScript("OnEnter", function(owner)
		GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
		GameTooltip_SetTitle(GameTooltip, L["Edit"])
		GameTooltip_AddNormalLine(GameTooltip, L["Opens the window of the look this profile uses here."])
		GameTooltip:Show()
	end)
	edit:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	page:OnRefresh(function()
		dropdown:GenerateMenu()
		local enabled = enabledWhen == nil or enabledWhen()
		dropdown:SetEnabled(enabled)
		edit:SetEnabled(enabled)
	end)
	return dropdown, edit
end
