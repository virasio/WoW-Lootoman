local _, ns = ...
local Bus, Compat, L, NameMenu, Storage, Text = ns.Bus, ns.Compat, ns.L, ns.NameMenu, ns.Storage, ns.Text
local Feed = ns.Feed

-- The feed look window: everything about one feed look (Looks.lua) in one
-- window, opened from Edit in a look's menu (LookMenu.lua), or with
-- /ltm feed for the profile's look. At its top, a dropdown of the
-- looks showing the look the window edits, with the look menu; choosing a
-- look there edits it, and Apply beside it, shown while the profile uses
-- another look, makes the profile use it. On the right, sample rows of every
-- kind, drawn by the feed's own code in the look's design. On the left, four
-- tabs:
-- - Content, Appearance and Timings: the look's settings (Looks.Settings,
--   each with its tab), scrolled; the look's view, rows or icons, before the
--   fill direction on Appearance.
-- - Layout: the chosen part, in the spirit of Platynator's nameplate
--   designer: whether it is shown, what it is anchored to and where, its size,
--   alignment and offsets. Numbers have a slider and a field to type them in;
--   both only go as far as the row's box allows (Design.Range). An Icons look
--   lists only what it lets the player change: the icon's size and the gap
--   between icons (as the row), the amount and the owned count; its samples
--   stand side by side.
-- Click a part in the samples to choose it, which brings up the Layout tab; drag it to move it on the grid. A gold frame marks the chosen part (for
-- a text, the most room it may take), or the row when no part is chosen.
-- Every change is saved in the look, and the feed follows at once when the
-- profile uses it.
--
-- The window edits the look it was opened for, whichever look the profile
-- uses. Resetting and sharing a look are in its menu.
--
-- The window is the player's own frame, built the first time it opens, never
-- in combat; Escape and its close button hide it. While it is open, the feed
-- itself shows its sample rows where it stands, as in Edit Mode.
local LootFeed = ns.Modules:Get("LootFeed")
local Design, Frames, Looks, LookMenu = Feed.Design, Feed.Frames, Feed.Looks, Feed.LookMenu

local LookWindow = {}
Feed.LookWindow = LookWindow
LootFeed.LookWindow = LookWindow

-- Its smallest size; it is resized from its bottom right corner, for the
-- session, and the samples' area grows with it.
LookWindow.WIDTH = 900
LookWindow.HEIGHT = 640
LookWindow.PREVIEW_WIDTH = 440
-- The tabs' panel on the left, and where the panels start under the top row.
LookWindow.PANEL_WIDTH = LookWindow.WIDTH - LookWindow.PREVIEW_WIDTH - 48
LookWindow.PANEL_TOP = -100
LookWindow.PREVIEW_HEIGHT = LookWindow.HEIGHT + LookWindow.PANEL_TOP - 36
-- The samples' zoom, and the wide samples over the tabs: the window's own
-- state, for the session.
LookWindow.ZOOMS = { 1, 1.5, 2 }
-- Room beside a tab's text, past the game's own.
LookWindow.TAB_PADDING = 8
-- The parts' hit areas over their row, in the order they are drawn (the
-- texts over the icon), and the gold frame over them all, a pixel wide.
LookWindow.HIT_LEVELS = { icon = 5, name = 6, amount = 7, owned = 8 }
LookWindow.MARK_LEVEL = 10
LookWindow.MARK_WIDTH = 1
-- The window's global name, for UISpecialFrames.
LookWindow.NAME = "LootomanLookWindow"
-- The tabs: three of the look's settings (their tab in Looks.Settings), then
-- the parts' designer.
LookWindow.CONTENT, LookWindow.APPEARANCE, LookWindow.TIMINGS, LookWindow.DESIGN = 1, 2, 3, 4
local SETTING_TABS = { "content", "appearance", "timings" }

local TITLES = { row = L["Row"], icon = L["Icon"], name = L["Name"], amount = L["Amount"], owned = L["Owned Count"] }
local PART_ORDER = { "row", "icon", "name", "amount", "owned" }
local POINT_NAMES = {
	TOPLEFT = L["Top left"],
	TOP = L["Top"],
	TOPRIGHT = L["Top right"],
	LEFT = L["Left"],
	CENTER = L["Center"],
	RIGHT = L["Right"],
	BOTTOMLEFT = L["Bottom left"],
	BOTTOM = L["Bottom"],
	BOTTOMRIGHT = L["Bottom right"],
}
local ALIGN_NAMES = { LEFT = L["Left"], RIGHT = L["Right"] }
local COUNT_NAMES = { all = L["Bags and bank"], bags = L["Bags only"] }
local STYLE_NAMES = { none = L["None"], shadow = L["Shadow"], outline = L["Outline"], thick = L["Thick outline"] }

-- Whether a part is shown is the checkbox beside the part's name, above these.
local TEXT_CONTROLS = {
	{ key = "anchor", label = L["Anchor To"] },
	{ key = "point", label = L["Anchor Point"] },
	{ key = "align", label = L["Text Alignment"] },
	{ key = "fontSize", label = L["Text Size"] },
	{ key = "style", label = L["Text Style"] },
	{ key = "width", label = L["Maximum Width"] },
	{ key = "x", label = L["Horizontal Offset"] },
	{ key = "y", label = L["Vertical Offset"] },
}

-- What the inspector shows for each part, in order.
local CONTROLS = {
	row = {
		{ key = "height", label = L["Row Height"] },
		{ key = "width", label = L["Width"] },
	},
	icon = {
		{ key = "anchor", label = L["Anchor To"] },
		{ key = "point", label = L["Anchor Point"] },
		{ key = "size", label = L["Size, Percent of the Row Height"] },
		{ key = "x", label = L["Horizontal Offset"] },
		{ key = "y", label = L["Vertical Offset"] },
		{ key = "qualityBorder", label = L["Quality Border"] },
	},
	name = TEXT_CONTROLS,
	amount = {},
	owned = {},
}
-- The row, the amount and the owned count also have a background of their
-- own: a checkbox with the color's swatch beside it, and under it the
-- opacity, which can be changed only while the background is on. The owned
-- count also says what it counts.
local BACKGROUND = {
	{ key = "background", label = L["With Background"] },
	{ key = "opacity", label = L["Opacity"], parent = "background" },
}
-- The row's border, under its background: a checkbox with its colour's
-- swatch, and under it the width and the opacity.
local BORDER = {
	{ key = "border", label = L["With Border"], colorKey = "borderColor" },
	{ key = "borderWidth", label = L["Border Width"], parent = "border" },
	{ key = "borderOpacity", label = L["Opacity"], parent = "border" },
}
local COUNTS = { key = "count", label = L["Counts"] }
for _, part in ipairs({ "amount", "owned" }) do
	for index, control in ipairs(TEXT_CONTROLS) do
		CONTROLS[part][index] = control
	end
end
for _, part in ipairs({ "row", "amount", "owned" }) do
	for _, control in ipairs(BACKGROUND) do
		table.insert(CONTROLS[part], control)
	end
end
for _, control in ipairs(BORDER) do
	table.insert(CONTROLS.row, control)
end
table.insert(CONTROLS.owned, 1, COUNTS)
-- An Icons layout's parts and controls: the rest of it is fixed (Design.lua).
-- The amount and the owned count sit on the icon, each set alike. The row is
-- the icon, so it also offers the icon's border (a control may name the part
-- whose value it sets).
local ICON_PARTS = { "row", "amount", "owned" }
local ON_THE_ICON = {
	{ key = "point", label = L["Anchor Point"] },
	{ key = "align", label = L["Text Alignment"] },
	{ key = "fontSize", label = L["Text Size"] },
	{ key = "style", label = L["Text Style"] },
	{ key = "x", label = L["Horizontal Offset"] },
	{ key = "y", label = L["Vertical Offset"] },
	BACKGROUND[1],
	BACKGROUND[2],
}
local ICON_CONTROLS = {
	row = {
		{ key = "height", label = L["Icon Size"] },
		{ key = "qualityBorder", label = L["Quality Border"], part = "icon" },
	},
	amount = ON_THE_ICON,
	owned = { COUNTS },
}
for _, control in ipairs(ON_THE_ICON) do
	table.insert(ICON_CONTROLS.owned, control)
end
-- A checkbox for a switch (with a color swatch for a background), a dropdown
-- for a choice, else a slider with a field.
local KINDS = { shown = "check", qualityBorder = "check", background = "background", border = "background", anchor = "choice",
	point = "choice", align = "choice", count = "choice", style = "choice" }
local CONTROL_COUNT = 0
for _, list in pairs(CONTROLS) do
	CONTROL_COUNT = math.max(CONTROL_COUNT, #list)
end

local function isIcons(design)
	return Design.View(design) == "icons"
end

-- The parts a design lists, in order, and their controls.
local function partsOf(design)
	return isIcons(design) and ICON_PARTS or PART_ORDER
end

local function controlsOf(design)
	return isIcons(design) and ICON_CONTROLS or CONTROLS
end

-- An Icons layout's row is its icon.
local function titleOf(design, part)
	return isIcons(design) and part == "row" and TITLES.icon or TITLES[part]
end

local window
local selected = "row"
local drag
local zoom, wide, light = 1, false, false
-- The samples' backdrop, dark or light, each half transparent.
LookWindow.BACKDROPS = { dark = { 0, 0, 0, 0.6 }, light = { 1, 1, 1, 0.5 } }
-- Room between the samples and their area's edge, when they do not fit.
LookWindow.STAGE_MARGIN = 12
-- The look the window edits.
local edited = Looks.DEFAULT

local function section()
	return Looks.Get(edited) or Looks.Get(Looks.DEFAULT)
end

local function scale()
	return Design.SIZE / Design.BASE_SIZE
end

-- The choices of a dropdown control for a part, as { value, text }.
local function choices(key, design, part)
	local list = {}
	if key == "anchor" then
		for _, element in ipairs(Design.Targets(design, part)) do
			list[#list + 1] = { element, TITLES[element] }
		end
	elseif key == "point" then
		for _, point in ipairs(Design.POINTS) do
			list[#list + 1] = { point, POINT_NAMES[point] }
		end
	elseif key == "count" then
		for _, count in ipairs(Design.COUNTS) do
			list[#list + 1] = { count, COUNT_NAMES[count] }
		end
	elseif key == "style" then
		for _, style in ipairs(Design.STYLES) do
			list[#list + 1] = { style, STYLE_NAMES[style] }
		end
	else
		for _, align in ipairs(Design.ALIGNS) do
			list[#list + 1] = { align, ALIGN_NAMES[align] }
		end
	end
	return list
end

-- The gold frame in a row: around the row or the chosen icon, and around the
-- most a chosen text may take, from the side it grows from: its maximum width,
-- as far as the row allows. Shown only on the designer's tab, and hidden
-- where the chosen part is not shown.
local function mark(rowFrame, layout)
	local frame = rowFrame.Selected
	frame:ClearAllPoints()
	local designing = window.tab == LookWindow.DESIGN
	if selected == "row" then
		frame:SetPoint("TOPLEFT", rowFrame, "TOPLEFT", -2, 2)
		frame:SetPoint("BOTTOMRIGHT", rowFrame, "BOTTOMRIGHT", 2, -2)
		frame:SetShown(designing)
		return
	end
	local region = rowFrame[Frames.REGIONS[selected]]
	frame:SetShown(designing and region:IsShown())
	if Design.TEXTS[selected] then
		local side = layout.parts[selected].align
		local outward = side == "LEFT" and -2 or 2
		local width = Design.Arrange(layout, { [selected] = math.huge })[selected].width
		frame:SetPoint("TOP" .. side, region, "TOP" .. side, outward, 2)
		frame:SetPoint("BOTTOM" .. side, region, "BOTTOM" .. side, outward, -2)
		frame:SetWidth(width + 4)
	else
		frame:SetPoint("TOPLEFT", region, "TOPLEFT", -2, 2)
		frame:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", 2, -2)
	end
end

-- Whether a part's hit area is there: an Icons layout's name cannot be
-- changed, and its icon stands for the row.
local function hittable(design, part)
	return not isIcons(design) or part ~= "name"
end

-- What clicking or dragging a part chooses: an Icons layout's icon is its row.
local function partOf(part)
	if part == "icon" and isIcons(Design.Current(section())) then
		return "row"
	end
	return part
end

-- After any change: the title, the preview and both tabs. A look deleted
-- meanwhile closes the window.
function LookWindow.Refresh()
	if not window then
		return
	end
	if not Looks.Get(edited) then
		window:Hide()
		return
	end
	window:SetTitle(L["Feed Look: %s"]:format(Looks.DisplayName(edited)))
	window.looks:GenerateMenu()
	window.apply:SetShown(edited ~= Looks.Current())
	window.resetPosition:SetEnabled(LootFeed.feed ~= nil and LootFeed:IsActive() and ns.EditMode.LayoutName() ~= nil)
	local design = Design.Current(section())
	-- Each tab as wide as its text, in every language: the game sizes a tab
	-- as it shows, which may come before its text is measured.
	if PanelTemplates_TabResize then
		for id = 1, 4 do
			PanelTemplates_TabResize(window["tab" .. id], LookWindow.TAB_PADDING)
		end
	end
	if not controlsOf(design)[selected] then
		selected = "row"
	end
	local layout = Design.Layout(design)
	local options = { layout = layout, showOwned = design.parts.owned.shown, showGlow = Looks.Value(edited, "glow") }
	-- The warning's sample in the look's own text.
	window.samples[#window.samples].row = Frames.SampleWarning(Looks.Value(edited, "slotsText"))
	-- Rows one under another, icons side by side in one line, all at the
	-- zoom: centred in their area, or from its top left corner when they do
	-- not fit, and cut at its edge.
	window.stage:SetScale(zoom)
	local stageWidth, stageHeight = window.previewWidth / zoom, window.previewHeight / zoom
	window.stage:SetSize(stageWidth, stageHeight)
	local count = #window.rows
	local blockWidth = isIcons(design) and count * layout.width + (count - 1) * layout.gap or layout.width
	local blockHeight = isIcons(design) and layout.height or count * layout.height + (count - 1) * layout.gap
	local margin = LookWindow.STAGE_MARGIN
	local originX = blockWidth + 2 * margin <= stageWidth and math.floor((stageWidth - blockWidth) / 2 + 0.5) or margin
	local originY = blockHeight + 2 * margin <= stageHeight and math.floor((stageHeight - blockHeight) / 2 + 0.5) or margin
	-- The feed's background behind them, as the feed draws it.
	local back = window.stage.Back
	local opacity = Looks.Value(edited, "background") and Looks.Value(edited, "backgroundOpacity") / 100 or 0
	local fade = Looks.Value(edited, "backgroundFade")
	Frames.StyleBackground(back, Frames.BackgroundMargin(layout, fade), { Design.RGB(Looks.Value(edited, "backgroundColor")) }, opacity,
		fade)
	back:ClearAllPoints()
	back:SetPoint("TOPLEFT", window.stage, "TOPLEFT", originX, -originY)
	back:SetSize(blockWidth, blockHeight)
	back:SetShown(opacity > 0)
	window.backdrop:SetColorTexture(unpack(LookWindow.BACKDROPS[light and "light" or "dark"]))
	local left, top = 0, 0
	for index, rowFrame in ipairs(window.rows) do
		Frames.ApplyLayout(rowFrame, layout)
		local sample = window.samples[index]
		Frames.Fill(rowFrame, sample.row, options, sample.stuck and { waiting = sample.waiting } or nil)
		rowFrame:ClearAllPoints()
		rowFrame:SetPoint("TOPLEFT", window.stage, "TOPLEFT", originX + left, -originY - top)
		rowFrame:Show()
		if isIcons(design) then
			left = left + layout.width + layout.gap
		else
			top = top + layout.height + layout.gap
		end
		mark(rowFrame, layout)
		window.layout = layout
		for part, hit in pairs(rowFrame.hits) do
			hit:SetShown(rowFrame[Frames.REGIONS[part]]:IsShown() and hittable(design, part))
		end
	end
	LookWindow.UpdateInspector()
	window.parts:GenerateMenu()
	LookWindow.UpdateFeed()
end

-- Changes one value of a part (from the inspector).
function LookWindow.Change(part, key, value)
	Looks.SetDesign(edited, part, key, value)
	LookWindow.Refresh()
end

-- Chooses a part, on the Design tab.
function LookWindow.Select(part)
	selected = part
	LookWindow.ShowTab(LookWindow.DESIGN)
	LookWindow.Refresh()
end

-- Changes one of the look's settings (from the Feed tab).
function LookWindow.Set(key, value)
	Looks.Set(edited, key, value)
	LookWindow.Refresh()
end

-- The look turned into the other view, after a confirmation: its design
-- starts afresh.
function LookWindow.SetView(view)
	if view == Looks.View(edited) then
		return
	end
	local name = edited
	local text = view == "icons" and L["Make look “%s” a look of icons? Its row design starts afresh."]
		or L["Make look “%s” a look of rows? Its row design starts afresh."]
	NameMenu.Confirm(text, Looks.DisplayName(name), L["Change"], function()
		Looks.SetView(name, view)
	end)
end

-- Shows a tab: one of the settings' tabs, or the designer's inspector.
function LookWindow.ShowTab(id)
	if not window then
		return
	end
	window.tab = id
	PanelTemplates_SetTab(window, id)
	for index, panel in ipairs(window.settingTabs) do
		panel:SetShown(id == index)
	end
	window.designTab:SetShown(id == LookWindow.DESIGN)
	-- The gold frame shows only on the designer's tab.
	if window.layout then
		for _, rowFrame in ipairs(window.rows) do
			mark(rowFrame, window.layout)
		end
	end
end

-- The samples drawn larger (LookWindow.ZOOMS).
function LookWindow.SetZoom(value)
	zoom = value
	LookWindow.Refresh()
end

function LookWindow.Zoom()
	return zoom
end

-- The samples' area by the window's size (as the game reports it, else as it
-- is now): all the room right of the tabs' panel, or over the whole width
-- while wide.
function LookWindow.Layout(width, height)
	if not window then
		return
	end
	width = width or window:GetWidth() or LookWindow.WIDTH
	height = height or window:GetHeight() or LookWindow.HEIGHT
	window.previewWidth = wide and width - 32 or width - LookWindow.PANEL_WIDTH - 48
	window.previewHeight = height + LookWindow.PANEL_TOP - 36
	local preview = window.preview
	preview:ClearAllPoints()
	preview:SetPoint("TOPRIGHT", -16, LookWindow.PANEL_TOP)
	preview:SetSize(window.previewWidth, window.previewHeight)
	window.panel:SetShown(not wide)
	window.inset:SetShown(not wide)
	for id = 1, 4 do
		window["tab" .. id]:SetShown(not wide)
	end
	LookWindow.Refresh()
end

-- The samples over the whole width of the window, the tabs hidden; and back.
function LookWindow.SetWide(on)
	wide = on == true
	LookWindow.Layout()
end

-- A light backdrop under the samples, or the dark one; for the session.
function LookWindow.SetLightBackdrop(on)
	light = on == true
	if window then
		window.lightBackdrop:SetChecked(light)
	end
	LookWindow.Refresh()
end

-- The window resized (from its corner, or by a test).
function LookWindow.Resize(width, height)
	if window then
		window:SetSize(math.max(LookWindow.WIDTH, width), math.max(LookWindow.HEIGHT, height))
	end
end

-- Switches the window to another look, which the profile may not use: Apply
-- makes it use it.
function LookWindow.Edit(name)
	if Looks.Get(name) then
		edited = name
		LookWindow.Refresh()
	end
end

-- The profile uses the look the window edits.
function LookWindow.Apply()
	LookMenu.Use(edited)
	LookWindow.Refresh()
end

-- The inspector's controls, placed from the top under the part's line: a
-- checkbox with its label after it (and a background's color swatch after
-- that), or a label over a slider with a field or over a dropdown. A control
-- under another (spec.parent) sits further in.
local CONTROL_HEIGHT = { check = 30, background = 30, number = 46, choice = 50 }
LookWindow.CONTROLS_TOP = -60
local CONTROL_INDENT = 20

local function place(control, kind, y, x)
	control.label:ClearAllPoints()
	if kind == "check" or kind == "background" then
		control.check:ClearAllPoints()
		control.check:SetPoint("TOPLEFT", x + 8, y)
		control.label:SetPoint("LEFT", control.check, "RIGHT", 4, 0)
		control.swatch:ClearAllPoints()
		control.swatch:SetPoint("LEFT", control.label, "RIGHT", 10, 0)
	else
		control.label:SetPoint("TOPLEFT", x + 12, y)
		control.slider:ClearAllPoints()
		control.slider:SetPoint("TOPLEFT", x + 12, y - 16)
		control.choice:ClearAllPoints()
		control.choice:SetPoint("TOPLEFT", x + 12, y - 16)
	end
end

-- The values of the chosen part, or the row's.
local function valuesOf(design, part)
	return part == "row" and design or design.parts[part]
end

-- The game's color picker for the background of a part, or for another of
-- its colours (key: "borderColor"): each color picked is saved at once, and
-- Cancel puts the one before back.
function LookWindow.PickColor(part, key)
	if not ColorPickerFrame then
		return
	end
	key = key or "color"
	local r, g, b = Design.RGB(valuesOf(Design.Current(section()), part)[key])
	local function save(red, green, blue)
		LookWindow.Change(part, key, Design.Hex(red, green, blue))
	end
	ColorPickerFrame:SetupColorPickerAndShow({
		r = r,
		g = g,
		b = b,
		swatchFunc = function()
			save(ColorPickerFrame:GetColorRGB())
		end,
		cancelFunc = function(previous)
			save(previous.r, previous.g, previous.b)
		end,
	})
end

-- The part's line (its Shown checkbox, for a part that can be hidden) and its
-- controls with its values; a hidden part shows none of them.
function LookWindow.UpdateInspector()
	local design = Design.Current(section())
	local values = valuesOf(design, selected)
	local canHide = values.shown ~= nil and controlsOf(design)[selected] ~= nil and selected ~= "row"
	window.partShown:SetShown(canHide)
	window.partShown:SetChecked(values.shown == true)
	local open = not canHide or values.shown == true
	window.updating = true
	local y = LookWindow.CONTROLS_TOP
	local specs = open and controlsOf(design)[selected] or {}
	for index, control in ipairs(window.controls) do
		local spec = specs[index]
		local kind = spec and (KINDS[spec.key] or "number")
		local part = spec and spec.part or selected
		local partValues = part == selected and values or valuesOf(design, part)
		control.spec, control.part, control.kind = spec, part, kind
		control.value = spec and partValues[spec.key]
		-- Before the dropdown is shown: showing it builds its menu from them.
		control.choices = kind == "choice" and choices(spec.key, design, part) or nil
		control.label:SetShown(spec ~= nil)
		control.check:SetShown(kind == "check" or kind == "background")
		control.swatch:SetShown(kind == "background")
		control.slider:SetShown(kind == "number")
		control.input:SetShown(kind == "number")
		control.choice:SetShown(kind == "choice")
		-- Under another control: only while that one is on.
		local enabled = not (spec and spec.parent) or partValues[spec.parent] == true
		if spec then
			control.label:SetText(spec.label)
			control.label:SetFontObject(enabled and "GameFontHighlight" or "GameFontDisable")
			place(control, kind, y, spec.parent and CONTROL_INDENT or 0)
			y = y - CONTROL_HEIGHT[kind]
		end
		if kind == "check" or kind == "background" then
			control.check:SetChecked(control.value)
		end
		if kind == "background" then
			-- The color can be picked only while the background is on.
			local on = control.value == true and ColorPickerFrame ~= nil
			control.swatch:SetColorRGB(Design.RGB(partValues[spec.colorKey or "color"]))
			control.swatch:SetEnabled(on)
			control.swatch:SetAlpha(on and 1 or 0.4)
		elseif kind == "number" then
			control.low, control.high = Design.Range(design, part, spec.key)
			control.slider:Init(control.value, control.low, control.high, math.max(1, control.high - control.low))
			control.slider:SetEnabled(enabled)
			control.input:SetText(tostring(control.value))
			control.input:SetEnabled(enabled)
		elseif kind == "choice" then
			control.choice:GenerateMenu()
		end
	end
	window.updating = false
end

-- The part chosen in the inspector: "row", "icon", "name", "amount" or "owned".
function LookWindow.Selected()
	return selected
end

-- A number typed into a control's field: taken within its range, or the value
-- shown before when it is not a number.
local function enter(control, text)
	local value = tonumber(text)
	if control.kind ~= "number" or not value then
		control.input:SetText(tostring(control.value or ""))
		return
	end
	value = math.min(math.max(math.floor(value + 0.5), control.low), control.high)
	if value ~= control.value then
		LookWindow.Change(control.part, control.spec.key, value)
	else
		control.input:SetText(tostring(value))
	end
end

-- Dragging a part: the pointer's distance since the drag began, in screen
-- pixels, becomes design pixels at the player's size.
local function startDrag(part)
	LookWindow.Select(part)
	local x, y = GetCursorPosition()
	drag = { x = x, y = y, move = Looks.Drag(edited, part, scale() * zoom * UIParent:GetEffectiveScale()) }
end

local function stopDrag()
	drag = nil
end

function LookWindow.OnUpdate()
	if drag then
		local x, y = GetCursorPosition()
		drag.move(x - drag.x, y - drag.y)
		LookWindow.Refresh()
	end
end

-- A gold frame, the mark of the chosen part; mark() places it.
local function createBorder(parent)
	local border = CreateFrame("Frame", nil, parent)
	border:SetFrameLevel(parent:GetFrameLevel() + LookWindow.MARK_LEVEL)
	local edges = { { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }
	border.edges = {}
	for index, ends in ipairs(edges) do
		local edge = border:CreateTexture(nil, "OVERLAY")
		border.edges[index] = edge
		edge:SetColorTexture(1, 0.82, 0, 1)
		edge:SetPoint(ends[1])
		edge:SetPoint(ends[2])
		if index <= 2 then
			edge:SetHeight(LookWindow.MARK_WIDTH)
		else
			edge:SetWidth(LookWindow.MARK_WIDTH)
		end
	end
	border:Hide()
	return border
end

local function createHit(rowFrame, part)
	local hit = CreateFrame("Button", nil, rowFrame)
	hit:SetAllPoints(rowFrame[Frames.REGIONS[part]])
	-- In the order they are drawn, so a text over the icon is picked, not the icon.
	hit:SetFrameLevel(rowFrame:GetFrameLevel() + LookWindow.HIT_LEVELS[part])
	hit:RegisterForDrag("LeftButton")
	hit.Highlight = hit:CreateTexture(nil, "HIGHLIGHT")
	hit.Highlight:SetAllPoints()
	hit.Highlight:SetColorTexture(1, 1, 1, 0.15)
	hit:SetScript("OnClick", function()
		LookWindow.Select(partOf(part))
	end)
	hit:SetScript("OnDragStart", function()
		-- An Icons layout's icon stays where it is.
		if partOf(part) == part then
			startDrag(part)
		else
			LookWindow.Select(partOf(part))
		end
	end)
	hit:SetScript("OnDragStop", stopDrag)
	return hit
end

-- One control of the inspector: a label with a checkbox (and a color
-- swatch), a dropdown or a slider with a field; UpdateInspector shows and
-- places the one the chosen part needs.
local function createControl(parent)
	local control = {}
	control.label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")

	control.check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	control.check:SetSize(26, 26)
	control.check:SetScript("OnClick", function(button)
		LookWindow.Change(control.part, control.spec.key, button:GetChecked() and true or false)
	end)
	-- The background's color, as the game's options show one; a click opens
	-- the color picker.
	control.swatch = CreateFrame("Button", nil, parent, "ColorSwatchTemplate")
	control.swatch:SetScript("OnClick", function()
		LookWindow.PickColor(control.part, control.spec and control.spec.colorKey)
	end)

	control.slider = CreateFrame("Frame", nil, parent, "MinimalSliderWithSteppersTemplate")
	-- The template is 40 high with its bar in the middle; as high as the bar,
	-- it sits right under its label.
	control.slider:SetSize(180, 20)
	control.slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
		if not window.updating then
			LookWindow.Change(control.part, control.spec.key, math.floor(value + 0.5))
		end
	end, control)
	control.input = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
	control.input:SetSize(44, 20)
	control.input:SetPoint("LEFT", control.slider, "RIGHT", 14, 0)
	control.input:SetAutoFocus(false)
	control.input:SetMaxLetters(5)
	control.input:SetScript("OnEnterPressed", function(input)
		enter(control, input:GetText())
		input:ClearFocus()
	end)
	control.input:SetScript("OnEscapePressed", function(input)
		input:SetText(tostring(control.value or ""))
		input:ClearFocus()
	end)
	control.input:SetScript("OnEditFocusLost", function(input)
		input:HighlightText(0, 0)
		enter(control, input:GetText())
	end)

	control.choice = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
	control.choice:SetWidth(180)
	control.choice:SetupMenu(function(_, root)
		if control.kind == "choice" then
			for _, choice in ipairs(control.choices) do
				root:CreateRadio(choice[2], function(value)
					return control.value == value
				end, function(value)
					LookWindow.Change(control.part, control.spec.key, value)
				end, choice[1])
			end
		end
	end)
	return control
end


-- The Feed tab: one control per setting of the look, in its groups, laid
-- out from the top: a header, a checkbox with its label, or a label over a
-- slider (with the value beside it) or a dropdown. A setting with a parent
-- sits indented under it and can be changed only while the parent is on.
local SETTING_HEIGHT = { header = 30, checkbox = 28, slider = 46, dropdown = 50, text = 48, color = 30 }
local INDENT = 20

-- The choices a dropdown setting offers now: the directions follow the view.
local function settingChoices(key)
	local setting = Looks.Setting(Looks.View(edited), key)
	return setting and setting.choices or {}
end

local function formatValue(setting, value)
	local format = setting.format or "%d"
	return format:format(value)
end

-- The view is the design's, not one of the look's values: on the Appearance
-- tab before the fill direction, whose choices follow it. Changing it starts the
-- design afresh, so SetView asks first.
local VIEW_SETTING = {
	kind = "dropdown", key = "view", tab = "appearance", label = L["View"],
	choices = { { "rows", L["Rows"] }, { "icons", L["Icons"] } },
	get = function()
		return Looks.View(edited)
	end,
	set = function(value)
		LookWindow.SetView(value)
	end,
}

-- The gap between rows (or icons) is the design's, but a matter of the whole
-- feed: on Appearance, after the number of rows.
local GAP_SETTING = {
	kind = "slider", key = "gap", tab = "appearance", min = Design.LIMITS.row.gap[1], max = Design.LIMITS.row.gap[2], step = 1, format = "%d",
	label = function()
		return Looks.View(edited) == "icons" and L["Gap Between Icons"] or L["Gap Between Rows"]
	end,
	get = function()
		return Design.Current(section()).gap
	end,
	set = function(value)
		LookWindow.Change("row", "gap", value)
	end,
}

-- A setting's label now: the window's own settings say it by a function; the
-- look's are made once, so their label is the one the look's view gives
-- (Looks.Setting: "Number of Icons" for a look of icons).
local function labelOf(setting, view)
	if type(setting.label) == "function" then
		return setting.label()
	end
	local declared = view and Looks.Setting(view, setting.key)
	return declared and declared.label or setting.label
end

-- The room a note under a text setting may take, from the setting's left edge.
local NOTE_WIDTH = LookWindow.PANEL_WIDTH - 48

local function createSetting(parent, setting, y)
	local control = { setting = setting }
	local x = setting.parent and INDENT or 0
	if setting.kind == "header" then
		control.text = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
		control.text:SetPoint("TOPLEFT", x, y - 6)
		control.text:SetText(setting.label)
		control.update = function() end
		return control
	end
	control.label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	if setting.kind == "checkbox" then
		control.check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
		control.check:SetSize(26, 26)
		control.check:SetPoint("TOPLEFT", x, y)
		control.label:SetPoint("LEFT", control.check, "RIGHT", 4, 0)
		control.check:SetScript("OnClick", function(button)
			LookWindow.Set(setting.key, button:GetChecked() and true or false)
		end)
	elseif setting.kind == "color" then
		-- The look's colour, as the game's options show one; a click opens the
		-- game's color picker, each colour picked is saved at once, and Cancel
		-- puts the one before back.
		control.label:SetPoint("TOPLEFT", x + 4, y - 6)
		control.swatch = CreateFrame("Button", nil, parent, "ColorSwatchTemplate")
		control.swatch:SetPoint("LEFT", control.label, "RIGHT", 10, 0)
		control.swatch:SetScript("OnClick", function()
			if not ColorPickerFrame then
				return
			end
			local r, g, b = Design.RGB(Looks.Value(edited, setting.key))
			local function save(red, green, blue)
				LookWindow.Set(setting.key, Design.Hex(red, green, blue))
			end
			ColorPickerFrame:SetupColorPickerAndShow({
				r = r,
				g = g,
				b = b,
				swatchFunc = function()
					save(ColorPickerFrame:GetColorRGB())
				end,
				cancelFunc = function(previous)
					save(previous.r, previous.g, previous.b)
				end,
			})
		end)
	elseif setting.kind == "text" then
		-- An edit box shows a "|" only doubled and gives a typed one back
		-- doubled; the look keeps it single, so the box takes up to twice the
		-- look's letters. Saved on Enter and when the box loses the focus, cut
		-- to the look's length: the box then shows what was kept.
		control.label:SetPoint("TOPLEFT", x + 4, y)
		control.input = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
		control.input:SetPoint("TOPLEFT", x + 10, y - 18)
		control.input:SetSize(300, 22)
		control.input:SetAutoFocus(false)
		control.input:SetMaxLetters(setting.maxLetters * 2)
		local function save(input)
			if not window.updating then
				LookWindow.Set(setting.key, Text.Truncate((input:GetText():gsub("||", "|")), setting.maxLetters))
			end
		end
		control.input:SetScript("OnEnterPressed", function(input)
			input:ClearFocus()
		end)
		control.input:SetScript("OnEscapePressed", function(input)
			input:ClearFocus()
		end)
		control.input:SetScript("OnEditFocusLost", save)
		-- A note under the box, such as the tokens a template takes: its
		-- tokens in white, a "|" shown as typed.
		if setting.note then
			control.note = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
			control.note:SetPoint("TOPLEFT", x + 4, y - 46)
			control.note:SetWidth(NOTE_WIDTH - x)
			control.note:SetJustifyH("LEFT")
			control.note:SetText((setting.note:gsub("|", "||"):gsub("{[^{}]*}", "|cffffffff%0|r")))
			control.height = SETTING_HEIGHT.text + math.ceil(control.note:GetStringHeight()) + 8
		end
		if setting.tooltip then
			control.input:SetScript("OnEnter", function(input)
				GameTooltip:SetOwner(input, "ANCHOR_RIGHT")
				GameTooltip_SetTitle(GameTooltip, setting.label)
				GameTooltip_AddNormalLine(GameTooltip, setting.tooltip)
				GameTooltip:Show()
			end)
			control.input:SetScript("OnLeave", function()
				GameTooltip:Hide()
			end)
		end
	elseif setting.kind == "slider" then
		control.label:SetPoint("TOPLEFT", x + 4, y)
		control.slider = CreateFrame("Frame", nil, parent, "MinimalSliderWithSteppersTemplate")
		control.slider:SetPoint("TOPLEFT", x + 4, y - 16)
		control.slider:SetSize(220, 20)
		control.value = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		control.value:SetPoint("LEFT", control.slider, "RIGHT", 12, 0)
		control.slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
			if not window.updating then
				local stepped = Storage.OnStep(value, setting.min, setting.max, setting.step)
				if setting.set then
					setting.set(stepped)
				else
					LookWindow.Set(setting.key, stepped)
				end
			end
		end, control)
	else
		control.label:SetPoint("TOPLEFT", x + 4, y)
		control.choice = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
		control.choice:SetPoint("TOPLEFT", x + 4, y - 16)
		control.choice:SetWidth(220)
		control.choice:SetupMenu(function(_, root)
			for _, choice in ipairs(setting.get and setting.choices or settingChoices(setting.key)) do
				root:CreateRadio(choice[2], function(value)
					if setting.get then
						return setting.get() == value
					end
					return Looks.Value(edited, setting.key) == value
				end, function(value)
					if setting.set then
						setting.set(value)
					else
						LookWindow.Set(setting.key, value)
					end
				end, choice[1])
			end
		end)
	end
	control.label:SetText(labelOf(setting))
	control.update = function(view)
		control.label:SetText(labelOf(setting, view))
		local value = setting.get and setting.get() or Looks.Value(edited, setting.key)
		local enabled = not setting.parent or Looks.Value(edited, setting.parent) == true
		control.label:SetFontObject(enabled and "GameFontHighlight" or "GameFontDisable")
		if control.check then
			control.check:SetChecked(value)
			control.check:SetEnabled(enabled)
		elseif control.swatch then
			control.swatch:SetColorRGB(Design.RGB(value))
			control.swatch:SetEnabled(enabled and ColorPickerFrame ~= nil)
		elseif control.input then
			if not control.input:HasFocus() then
				control.input:SetText((value:gsub("|", "||")))
			end
			control.input:SetEnabled(enabled)
		elseif control.slider then
			control.slider:Init(value, setting.min, setting.max, math.floor((setting.max - setting.min) / setting.step + 0.5))
			control.slider:SetEnabled(enabled)
			control.value:SetText(formatValue(setting, value))
		else
			control.choice:SetEnabled(enabled)
			control.choice:GenerateMenu()
		end
	end
	return control
end

-- A settings tab's controls, made once into controls: the settings do not
-- change, only the directions a dropdown offers.
local function buildSettingsTab(tab, which, controls)
	local scroll = CreateFrame("ScrollFrame", nil, tab, "ScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 0, 0)
	scroll:SetPoint("BOTTOMRIGHT", -26, 0)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(LookWindow.PANEL_WIDTH - 40, 10)
	scroll:SetScrollChild(content)
	local y = -4
	for _, setting in ipairs(Looks.Settings("icons")) do
		if setting.tab == which then
			if setting.key == "direction" then
				controls[#controls + 1] = createSetting(content, VIEW_SETTING, y)
				y = y - SETTING_HEIGHT.dropdown
			end
			local control = createSetting(content, setting, y)
			controls[#controls + 1] = control
			y = y - (control.height or SETTING_HEIGHT[setting.kind])
			if setting.key == "maxRows" then
				controls[#controls + 1] = createSetting(content, GAP_SETTING, y)
				y = y - SETTING_HEIGHT.slider
			end
		end
	end
	content:SetHeight(-y + 10)
end

-- The settings' values, from the look.
function LookWindow.UpdateFeed()
	window.updating = true
	local view = Looks.View(edited)
	for _, control in ipairs(window.settings) do
		control.update(view)
	end
	window.updating = false
end

-- Never smaller than it starts, never beyond the screen as it is when the
-- window shows: the UI scale or the resolution may have changed since, so a
-- window too big for it shrinks to fit.
local function fitScreen(frame)
	local width = math.max(LookWindow.WIDTH, UIParent:GetWidth() or 0)
	local height = math.max(LookWindow.HEIGHT, UIParent:GetHeight() or 0)
	frame:SetResizeBounds(LookWindow.WIDTH, LookWindow.HEIGHT, width, height)
	frame:SetSize(math.min(frame:GetWidth(), width), math.min(frame:GetHeight(), height))
end

local function build()
	local frame = CreateFrame("Frame", LookWindow.NAME, UIParent, "DefaultPanelFlatTemplate")
	frame:SetSize(LookWindow.WIDTH, LookWindow.HEIGHT)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("DIALOG")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:SetScript("OnUpdate", LookWindow.OnUpdate)
	frame:SetScript("OnHide", function()
		stopDrag()
		LootFeed:UpdatePreview()
	end)
	-- Resized from its bottom right corner, within the screen.
	frame:SetResizable(true)
	fitScreen(frame)
	frame.grip = CreateFrame("Button", nil, frame)
	frame.grip:SetSize(16, 16)
	frame.grip:SetPoint("BOTTOMRIGHT", -4, 4)
	frame.grip:SetNormalTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]])
	frame.grip:SetHighlightTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]])
	frame.grip:SetPushedTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]])
	-- Sized from where the mouse is, as the game's own resize buttons do (the
	-- second argument): without it, the corner could jump away as the sizing
	-- began, after a drag elsewhere (a sample's part, the color picker).
	frame.grip:SetScript("OnMouseDown", function()
		frame:StartSizing("BOTTOMRIGHT", true)
	end)
	frame.grip:SetScript("OnMouseUp", function()
		frame:StopMovingOrSizing()
	end)
	frame:SetScript("OnSizeChanged", function(_, width, height)
		LookWindow.Layout(width, height)
	end)

	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButtonNoScripts")
	close:SetPoint("TOPRIGHT", 1, 0)
	close:SetScript("OnClick", function()
		frame:Hide()
	end)
	-- Escape closes it as it closes the game's own windows: Blizzard's secure
	-- code hides the frames named in UISpecialFrames. (Registering a handler
	-- with RegisterGameMenuEscHandler would re-sort Blizzard's list from
	-- Lootoman's code and taint the game menu, which then cannot stop a cast.)
	table.insert(UISpecialFrames, LookWindow.NAME)

	-- The top row: the looks, with the look menu; the look the window edits is
	-- the chosen one. Apply, while the profile uses another.
	frame.looks = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
	frame.looks:SetPoint("TOPLEFT", 20, -34)
	frame.looks:SetWidth(240)
	frame.looks:SetupMenu(LookMenu.Generator({
		isSelected = function(name)
			return name == edited
		end,
		select = LookWindow.Edit,
		created = LookWindow.Edit,
	}))
	frame.apply = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	frame.apply:SetPoint("LEFT", frame.looks, "RIGHT", 8, 0)
	frame.apply:SetSize(100, 22)
	frame.apply:SetText(L["Apply"])
	frame.apply:SetScript("OnClick", LookWindow.Apply)
	frame.apply:SetScript("OnEnter", function(button)
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
		GameTooltip_SetTitle(GameTooltip, L["Apply"])
		GameTooltip_AddNormalLine(GameTooltip, L["This profile uses this look from now on."])
		GameTooltip:Show()
	end)
	frame.apply:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	-- The feed's place, at the far end of the row: it is not about the look.
	frame.resetPosition = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	frame.resetPosition:SetPoint("TOPRIGHT", -24, -34)
	frame.resetPosition:SetSize(140, 22)
	frame.resetPosition:SetText(L["Reset Position"])
	frame.resetPosition:SetScript("OnClick", function()
		if LootFeed.feed then
			ns.EditMode.ResetPosition(LootFeed.feed.frame)
		end
	end)
	frame.resetPosition:SetScript("OnEnter", function(button)
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
		GameTooltip_SetTitle(GameTooltip, L["Reset Position"])
		GameTooltip_AddNormalLine(GameTooltip, L["Puts the loot feed back at its default place in the current Edit Mode layout."])
		GameTooltip:Show()
	end)
	frame.resetPosition:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)

	-- The samples on the right, the tabs' panel on the left.
	frame.preview = CreateFrame("Frame", nil, frame)
	frame.preview:SetPoint("TOPRIGHT", -16, LookWindow.PANEL_TOP)
	frame.preview:SetSize(LookWindow.PREVIEW_WIDTH, LookWindow.PREVIEW_HEIGHT)
	-- The samples stand on a stage that takes the zoom, the feed's background
	-- behind them.
	frame.stage = CreateFrame("Frame", nil, frame.preview)
	frame.stage:SetPoint("TOPLEFT")
	frame.stage.Back = Frames.CreateBackground(frame.stage)
	-- Over the samples: the zoom, and the button that widens them over the tabs.
	frame.wideButton = CreateFrame("Frame", nil, frame, "MaximizeMinimizeButtonFrameTemplate")
	frame.wideButton:SetPoint("BOTTOMRIGHT", frame.preview, "TOPRIGHT", 0, 2)
	frame.wideButton:SetOnMaximizedCallback(function()
		LookWindow.SetWide(true)
	end)
	frame.wideButton:SetOnMinimizedCallback(function()
		LookWindow.SetWide(false)
	end)
	if frame.wideButton.SetMaximizedLook then
		frame.wideButton:SetMaximizedLook()
	end
	frame.zoom = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
	frame.zoom:SetPoint("RIGHT", frame.wideButton, "LEFT", -4, 0)
	frame.zoom:SetWidth(90)
	frame.zoom:SetupMenu(function(_, root)
		for _, value in ipairs(LookWindow.ZOOMS) do
			root:CreateRadio(L["%d %%"]:format(value * 100), function()
				return zoom == value
			end, LookWindow.SetZoom, value)
		end
	end)

	-- The samples' backdrop, dark or light, at the left over them.
	frame.lightBackdrop = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
	frame.lightBackdrop:SetSize(24, 24)
	frame.lightBackdrop:SetPoint("BOTTOMLEFT", frame.preview, "TOPLEFT", 0, 1)
	frame.lightBackdrop.label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.lightBackdrop.label:SetPoint("LEFT", frame.lightBackdrop, "RIGHT", 2, 0)
	frame.lightBackdrop.label:SetText(L["Light Backdrop"])
	frame.lightBackdrop:SetScript("OnClick", function(button)
		LookWindow.SetLightBackdrop(button:GetChecked())
	end)

	local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	hint:SetPoint("TOPLEFT", frame.preview, "BOTTOMLEFT", 4, -8)
	hint:SetText(L["Click a part to choose it, drag it to move it."])

	frame.panel = CreateFrame("Frame", nil, frame)
	frame.panel:SetPoint("TOPLEFT", 16, LookWindow.PANEL_TOP)
	frame.panel:SetPoint("BOTTOMLEFT", 16, 36)
	frame.panel:SetWidth(LookWindow.PANEL_WIDTH)
	-- A frame around the tabs' area, which the tabs stand on.
	frame.inset = CreateFrame("Frame", nil, frame, "InsetFrameTemplate")
	frame.inset:SetPoint("TOPLEFT", frame.panel, "TOPLEFT", -4, 4)
	frame.inset:SetPoint("BOTTOMRIGHT", frame.panel, "BOTTOMRIGHT", 4, -4)
	frame.inset:SetFrameLevel(frame:GetFrameLevel() + 1)
	frame.panel:SetFrameLevel(frame.inset:GetFrameLevel() + 1)
	-- A wide row is cut off at the preview's edge.
	frame.preview:SetClipsChildren(true)
	frame.backdrop = frame.preview:CreateTexture(nil, "BACKGROUND")
	frame.backdrop:SetAllPoints()
	frame.backdrop:SetColorTexture(unpack(LookWindow.BACKDROPS.dark))
	frame.preview:EnableMouse(true)
	frame.preview:SetScript("OnMouseDown", function()
		LookWindow.Select("row")
	end)
	-- The feed's samples, and last, at the anchor edge, the low-space warning.
	frame.samples = Frames.PreviewRows()
	frame.samples[#frame.samples + 1] = { row = Frames.SampleWarning(), alpha = 1 }
	frame.rows = {}
	for index = 1, #frame.samples do
		-- Drawn as the feed draws its rows, with nothing behind them of their
		-- own: the gold frame shows the chosen row's edges.
		local rowFrame = Frames.CreateRow(frame.stage)
		rowFrame.Selected = createBorder(rowFrame)
		-- A click on the row's free space chooses the row; the feed's rows only
		-- take the mouse for tooltips.
		rowFrame:SetMouseClickEnabled(true)
		rowFrame:SetScript("OnMouseDown", function()
			LookWindow.Select("row")
		end)
		rowFrame.hits = {}
		for part in pairs(Frames.REGIONS) do
			rowFrame.hits[part] = createHit(rowFrame, part)
		end
		frame.rows[index] = rowFrame
	end

	-- The tabs, over the panel; the designer's last, Layout, whatever the view.
	local previous
	for id, text in ipairs({ L["Content"], L["Appearance"], L["Timings"], L["Layout"] }) do
		local tab = CreateFrame("Button", nil, frame, "PanelTopTabButtonTemplate")
		tab:SetID(id)
		tab:SetText(text)
		if previous then
			tab:SetPoint("LEFT", previous, "RIGHT", 2, 0)
		else
			tab:SetPoint("BOTTOMLEFT", frame.inset, "TOPLEFT", 6, -1)
		end
		tab:SetScript("OnClick", function()
			LookWindow.ShowTab(id)
		end)
		frame["tab" .. id] = tab
		previous = tab
	end
	PanelTemplates_SetNumTabs(frame, 4)

	frame.settings, frame.settingTabs = {}, {}
	for index, which in ipairs(SETTING_TABS) do
		local panel = CreateFrame("Frame", nil, frame.panel)
		panel:SetAllPoints()
		buildSettingsTab(panel, which, frame.settings)
		frame.settingTabs[index] = panel
	end

	local inspector = CreateFrame("Frame", nil, frame.panel)
	inspector:SetAllPoints()
	frame.designTab = inspector
	local partLabel = inspector:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	partLabel:SetPoint("TOPLEFT", 12, -16)
	partLabel:SetText(L["Part:"])
	frame.parts = CreateFrame("DropdownButton", nil, inspector, "WowStyle1DropdownTemplate")
	frame.parts:SetPoint("LEFT", partLabel, "RIGHT", 8, 0)
	frame.parts:SetWidth(150)
	frame.parts:SetupMenu(function(_, root)
		local design = Design.Current(section())
		for _, part in ipairs(partsOf(design)) do
			root:CreateRadio(titleOf(design, part), function()
				return selected == part
			end, LookWindow.Select, part)
		end
	end)
	-- Whether the chosen part is shown: its other controls show only while it is.
	frame.partShown = CreateFrame("CheckButton", nil, inspector, "UICheckButtonTemplate")
	frame.partShown:SetSize(26, 26)
	frame.partShown:SetPoint("LEFT", frame.parts, "RIGHT", 16, 0)
	frame.partShown.label = inspector:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	frame.partShown.label:SetPoint("LEFT", frame.partShown, "RIGHT", 4, 0)
	frame.partShown.label:SetText(L["Shown"])
	frame.partShown:SetScript("OnClick", function(button)
		LookWindow.Change(selected, "shown", button:GetChecked() and true or false)
	end)
	frame.partShown:HookScript("OnShow", function() frame.partShown.label:Show() end)
	frame.partShown:HookScript("OnHide", function() frame.partShown.label:Hide() end)
	frame.divider = inspector:CreateTexture(nil, "ARTWORK")
	frame.divider:SetAtlas("Options_HorizontalDivider", true)
	frame.divider:SetPoint("TOPLEFT", 4, -40)
	frame.divider:SetPoint("TOPRIGHT", -4, -40)
	frame.controls = {}
	for index = 1, CONTROL_COUNT do
		frame.controls[index] = createControl(inspector)
	end

	-- The look changes elsewhere too: in a menu, an import, a rename.
	local function refreshShown()
		if frame:IsShown() then
			LookWindow.Refresh()
		end
	end
	Bus:On("LookChanged", LookWindow, function(_, kind, name)
		if kind == "feed" and name == edited then
			refreshShown()
		end
	end)
	Bus:On("LookRenamed", LookWindow, function(_, kind, old, new)
		if kind == "feed" and old == edited then
			edited = new
			refreshShown()
		end
	end)
	-- Another look in use (a menu, another profile): Apply shows or goes.
	Bus:On("SettingChanged", LookWindow, function(_, module, key)
		if module == LootFeed.name and key == "look" then
			refreshShown()
		end
	end)
	Bus:On("ProfileChanged", LookWindow, refreshShown)
	frame.tab = LookWindow.CONTENT
	return frame
end

-- Opened from Edit Mode (the feed picked there), the window closes when Edit
-- Mode does; opened any other way, it stays.
local fromEditMode = false

-- Opens the window on a look (the profile's, without one); it is built the
-- first time, which waits for the end of combat.
function LookWindow.Open(name)
	if not window then
		if Compat.InCombat() then
			ns.Print(L["The look window opens out of combat."])
			return false
		end
		window = build()
		LookWindow.window = window
		edited = Looks.Get(name) and name or Looks.Current()
		LookWindow.Layout()
	end
	edited = Looks.Get(name) and name or Looks.Current()
	if not window:IsShown() then
		fromEditMode = false
		fitScreen(window)
	end
	window:Show()
	LootFeed:UpdatePreview()
	LookWindow.ShowTab(window.tab)
	LookWindow.Refresh()
	return true
end

-- The profile's look, or the look the window shows already.
function LookWindow.OpenFromEditMode()
	local wasShown = window ~= nil and window:IsShown()
	if LookWindow.Open(wasShown and edited or nil) and not wasShown then
		fromEditMode = true
	end
end

function LookWindow.IsShown()
	return window ~= nil and window:IsShown() == true
end

function LookWindow.CloseFromEditMode()
	if fromEditMode and window then
		window:Hide()
	end
	fromEditMode = false
end

-- The look the window edits.
function LookWindow.Edited()
	return edited
end

function LookWindow.Toggle()
	if window and window:IsShown() then
		window:Hide()
	else
		LookWindow.Open()
	end
end

ns.Slash.Register("feed", function()
	ns.TurnOn.WhenOn("LootFeed", LookWindow.Toggle)
end, L["/ltm feed: open the loot feed's look window"])
