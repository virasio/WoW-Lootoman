local _, ns = ...
local L, LookDraw = ns.L, ns.LookDraw

-- The roll look window: a look window (Modules/Shared/LookWindow.lua) for
-- the loot rolls' looks (Looks.lua), opened for the Loot Rolls window's look
-- or the Roll Panel's (its Apply makes the profile use it there): one editor
-- for every roll, a group's and a raid's alike. Its tabs:
-- Window (its background and border, its place and scale, its rows, its
-- timer), Panel (its box, its side, offset and the game frame's scale while
-- moved), Texts (the item, the names, the rolls, how the roll stands, whether
-- to need) and Lines (what is shown). Its samples, drawn by the loot rolls'
-- own code in the look: the Loot Rolls window with a group's made-up roll to
-- choose on, a chosen one and a raid's roll, and look-alikes of the game's
-- roll frame, one for a group and one for a raid, each with its Roll Panel.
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

local PARTS = {
	specs = RollLooks.SPECS,
	options = OPTIONS,
	get = function(path, key)
		return RollLooks.Value(edited(), path, key)
	end,
	set = function(path, key, value)
		RollLooks.Set(edited(), path, key, value)
	end,
	updating = function()
		return updating
	end,
	part = partOf,
}

local function buildTab(panel, tab)
	ns.LookWindow.PartsTab(panel, tab.parts, PARTS, controls)
end

-- The samples: a Loot Rolls window with three made-up rows (a group's roll
-- to choose on, over the line a chosen one and a raid's), and two look-alikes
-- of the game's roll frame, a group's and a raid's, each with its panel.
local SAMPLE_ROWS = { "choose", "chosen", "raid" }
-- The rows to choose on, at the window's top.
local SAMPLE_TOP = 1

local function buildSamples(win)
	window = win.frame
	RollLookWindow.window = window
	local stage = window.stage
	local Demo = ns.Rolls.Demo
	local sample = CreateFrame("Frame", nil, stage)
	sample:SetSize(ns.Rolls.LiveWindow.WIDTH, 200)
	sample.title = sample:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	sample.title:SetPoint("TOP", sample, "TOP", 0, -5)
	sample.title:SetText(ns.Compat.GetGlobalString("LOOT_ROLLS") or L["Loot Rolls"])
	-- The line between the rolls to choose on and the chosen ones, as the
	-- window draws it.
	sample.line = sample:CreateTexture(nil, "ARTWORK")
	sample.line:SetSize(DropRow.BELOW_WIDTH, 1)
	sample.line:SetColorTexture(1, 0.82, 0, 0.35)
	window.sampleWindow = sample
	window.sampleRows, window.sampleViews = {}, {}
	for index, kind in ipairs(SAMPLE_ROWS) do
		window.sampleRows[index] = DropRow.New(sample, "below")
		window.sampleViews[index] = Demo.SampleView(kind)
	end
	local items = Demo.Items()
	window.sampleCards, window.samplePanels, window.samplePanelViews = {}, {}, {}
	for index, kind in ipairs({ "choose", "raid" }) do
		local card = ns.RollLookalike.New(stage)
		ns.RollLookalike.Fill(card, items[index])
		window.sampleCards[index] = card
		window.samplePanels[index] = Panel.New(stage)
		window.samplePanelViews[index] = Demo.SampleView(kind)
	end
end

-- The window's rows in the look's order: newest at the top or the bottom,
-- within the rows to choose on and within the chosen ones, as the window
-- orders them.
local function sampleOrder(look)
	local order = {}
	for index = 1, #SAMPLE_ROWS do
		order[index] = index
	end
	if look.window.list.direction == "up" then
		local function reverse(first, last)
			while first < last do
				order[first], order[last] = order[last], order[first]
				first, last = first + 1, last - 1
			end
		end
		reverse(1, SAMPLE_TOP)
		reverse(SAMPLE_TOP + 1, #order)
	end
	return order
end

-- The samples and the controls, in the edited look.
local function refresh()
	local look = RollLooks.Get(edited())
	local margin = ns.LookWindow.STAGE_MARGIN
	local sample = window.sampleWindow
	LookDraw.Box(sample, look.window.box, { where = "window" })
	sample:ClearAllPoints()
	sample:SetPoint("TOPLEFT", window.stage, "TOPLEFT", margin, -margin)
	local LiveWindow = ns.Rolls.LiveWindow
	local y, gap = LiveWindow.TOP, look.window.list.gap
	sample.line:Hide()
	for position, index in ipairs(sampleOrder(look)) do
		if position == SAMPLE_TOP + 1 then
			sample.line:ClearAllPoints()
			sample.line:SetPoint("TOPLEFT", sample, "TOPLEFT", LiveWindow.PAD, -(y + math.floor(LiveWindow.LINE / 2) - gap))
			sample.line:Show()
			y = y + LiveWindow.LINE - gap
		end
		local row = window.sampleRows[index]
		row.look = look
		row.frame:ClearAllPoints()
		row.frame:SetPoint("TOPLEFT", sample, "TOPLEFT", LiveWindow.PAD, -y)
		y = y + DropRow.Draw(row, window.sampleViews[index]) + gap
	end
	sample:SetHeight(y + LiveWindow.PAD)
	-- The look-alikes one over the other, a slot apart as the moved frames
	-- stand, beside the window where the stage has room for them and their
	-- panels, else under it. The panels on the look's side; where there is
	-- room, on the stage, is the right.
	local scale = look.panel.frameScale / 100
	local side = look.panel.side == "left" and "left" or "right"
	local panelRoom = Panel.WIDTH + look.panel.offset
	local lead = side == "left" and panelRoom or 0
	local first = window.sampleCards[1].frame
	first:ClearAllPoints()
	if window.stage:GetWidth() >= sample:GetWidth() + panelRoom + ns.RollLookalike.WIDTH * scale + 4 * margin then
		first:SetPoint("TOPLEFT", sample, "TOPRIGHT", (2 * margin + lead) / scale, 0)
	else
		first:SetPoint("TOPLEFT", sample, "BOTTOMLEFT", lead / scale, -2 * margin / scale)
	end
	for index, card in ipairs(window.sampleCards) do
		card.frame:SetScale(scale)
		if index > 1 then
			card.frame:ClearAllPoints()
			card.frame:SetPoint("TOP", window.sampleCards[index - 1].frame, "TOP", 0, -ns.RollFrames.SLOT)
		end
		card.frame:Show()
		Panel.Show(window.samplePanels[index], card.frame, window.samplePanelViews[index], side, look)
	end
	updating = true
	for _, control in ipairs(controls) do
		control.update()
	end
	updating = false
end

-- Wide enough at first for the look-alikes and their panels to stand beside
-- the Loot Rolls window, at the panel's widest offset and the frames' own
-- size; where the screen is narrower, or the window is made narrower, they
-- go under it.
RollLookWindow.WIDTH = ns.LookWindow.PANEL_WIDTH + 48 + ns.Rolls.LiveWindow.WIDTH + Panel.WIDTH
	+ RollLooks.SPECS["panel"].fields.offset.range[2] + ns.RollLookalike.WIDTH + 4 * ns.LookWindow.STAGE_MARGIN

shell = ns.LookWindow.New({
	name = RollLookWindow.NAME,
	width = RollLookWindow.WIDTH,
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
	return menu:AddRow(page, indent, label, tooltip, enabledWhen)
end
