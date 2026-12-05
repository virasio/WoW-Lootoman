local _, ns = ...
local L, NameMenu, Storage, Text = ns.L, ns.NameMenu, ns.Storage, ns.Text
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

-- The window's frame and its common parts are a look window's
-- (Modules/Shared/LookWindow.lua); its sizes are that window's.
local Shell = ns.LookWindow
LookWindow.WIDTH = Shell.WIDTH
LookWindow.HEIGHT = Shell.HEIGHT
LookWindow.PREVIEW_WIDTH = Shell.PREVIEW_WIDTH
LookWindow.PANEL_WIDTH = Shell.PANEL_WIDTH
LookWindow.PANEL_TOP = Shell.PANEL_TOP
LookWindow.PREVIEW_HEIGHT = Shell.PREVIEW_HEIGHT
LookWindow.ZOOMS = Shell.ZOOMS
LookWindow.TAB_PADDING = Shell.TAB_PADDING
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

-- What greys what: the look parts' own rules (Core/LookParts.lua), with a
-- part's values.
local LookParts = ns.LookParts
local function activeIn(spec, key)
	return function(values)
		return LookParts.Active(spec, values, key)
	end
end

-- A text's colour and plate, as every look's texts have them: the colour the
-- feed gives it or its own (with its swatch), and a plate with its colour's
-- swatch and, under it, its opacity.
local TEXT_LOOK = {
	{ key = "colorMode", label = L["Text Color"] },
	{ key = "color", label = L["Color"], active = activeIn(Design.TEXT, "color"), sub = true },
	{ key = "plate", label = L["Plate"], colorKey = "plateColor" },
	{ key = "plateOpacity", label = L["Opacity"], active = activeIn(Design.TEXT, "plateOpacity"), sub = true },
}

-- Whether a part is shown is the checkbox beside the part's name, above these.
local TEXT_CONTROLS = {
	{ key = "anchor", label = L["Anchor To"] },
	{ key = "point", label = L["Anchor Point"] },
	{ key = "align", label = L["Text Alignment"] },
	{ key = "size", label = L["Text Size"] },
	{ key = "style", label = L["Text Style"] },
	{ key = "width", label = L["Maximum Width"] },
	{ key = "x", label = L["Horizontal Offset"] },
	{ key = "y", label = L["Vertical Offset"] },
}
for _, control in ipairs(TEXT_LOOK) do
	TEXT_CONTROLS[#TEXT_CONTROLS + 1] = control
end

-- The row's box, as every look's boxes are: its background (none, the
-- game's, or its own colour with its swatch and its opacity), then its border
-- (none, the game's, or a line with its colour, width and opacity).
local ROW_BOX = {
	{ key = "fill", label = L["Background"] },
	{ key = "color", label = L["Color"], active = activeIn(Design.ROW_BOX, "color"), sub = true },
	{ key = "opacity", label = L["Opacity"], active = activeIn(Design.ROW_BOX, "opacity"), sub = true },
	{ key = "border", label = L["Border"] },
	{ key = "borderColor", label = L["Border Color"], active = activeIn(Design.ROW_BOX, "borderColor"), sub = true },
	{ key = "borderWidth", label = L["Border Width"], active = activeIn(Design.ROW_BOX, "borderWidth"), sub = true },
	{ key = "borderOpacity", label = L["Opacity"], active = activeIn(Design.ROW_BOX, "borderOpacity"), sub = true },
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
	amount = TEXT_CONTROLS,
	owned = {},
}
for _, control in ipairs(ROW_BOX) do
	table.insert(CONTROLS.row, control)
end
-- The owned count also says what it counts.
local COUNTS = { key = "count", label = L["Counts"] }
CONTROLS.owned[1] = COUNTS
for _, control in ipairs(TEXT_CONTROLS) do
	CONTROLS.owned[#CONTROLS.owned + 1] = control
end
-- An Icons layout's parts and controls: the rest of it is fixed (Design.lua).
-- The amount and the owned count sit on the icon, each set alike. The row is
-- the icon, so it also offers the icon's border (a control may name the part
-- whose value it sets).
local ICON_PARTS = { "row", "amount", "owned" }
local ON_THE_ICON = {
	{ key = "point", label = L["Anchor Point"] },
	{ key = "align", label = L["Text Alignment"] },
	{ key = "size", label = L["Text Size"] },
	{ key = "style", label = L["Text Style"] },
	{ key = "x", label = L["Horizontal Offset"] },
	{ key = "y", label = L["Vertical Offset"] },
}
for _, control in ipairs(TEXT_LOOK) do
	ON_THE_ICON[#ON_THE_ICON + 1] = control
end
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
-- A checkbox for a switch (with a color swatch for a plate), a swatch for a
-- colour, a dropdown for a choice, else a slider with a field.
local KINDS = { shown = "check", qualityBorder = "check", plate = "background", anchor = "choice", point = "choice",
	align = "choice", count = "choice", style = "choice", colorMode = "choice", fill = "choice", border = "choice",
	color = "color", borderColor = "color" }
local CONTROL_COUNT = 0
for _, list in pairs(CONTROLS) do
	CONTROL_COUNT = math.max(CONTROL_COUNT, #list)
end
for _, list in pairs(ICON_CONTROLS) do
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

-- The window's frame, once built; the look window it is (shell).
local window
local shell
local selected = "row"
local drag
LookWindow.BACKDROPS = Shell.BACKDROPS
LookWindow.STAGE_MARGIN = Shell.STAGE_MARGIN

local function section()
	return Looks.Get(shell.edited) or Looks.Get(Looks.DEFAULT)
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
	elseif key == "style" or key == "colorMode" or key == "fill" or key == "border" then
		-- A look part's own choices, as every look window names them.
		local spec = part == "row" and Design.ROW_BOX or Design.TEXT
		for _, setting in ipairs(ns.LookControls.Settings(spec)) do
			if setting.key == key then
				return setting.choices
			end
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

-- The feed's part of a refresh, after the window's own: the samples, the
-- inspector and the settings' tabs.
local function refreshFeed()
	local edited = shell.edited
	local design = Design.Current(section())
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
	local zoom = shell.zoom
	local stageWidth, stageHeight = window.previewWidth / zoom, window.previewHeight / zoom
	local count = #window.rows
	local blockWidth = isIcons(design) and count * layout.width + (count - 1) * layout.gap or layout.width
	local blockHeight = isIcons(design) and layout.height or count * layout.height + (count - 1) * layout.gap
	local margin = LookWindow.STAGE_MARGIN
	local originX = blockWidth + 2 * margin <= stageWidth and math.floor((stageWidth - blockWidth) / 2 + 0.5) or margin
	local originY = blockHeight + 2 * margin <= stageHeight and math.floor((stageHeight - blockHeight) / 2 + 0.5) or margin
	-- The feed's background behind them, as the feed draws it.
	local back = window.stage.Back
	Frames.StyleBackground(back, layout)
	back:ClearAllPoints()
	back:SetPoint("TOPLEFT", window.stage, "TOPLEFT", originX, -originY)
	back:SetSize(blockWidth, blockHeight)
	back:SetShown(layout.parts.background.fill ~= "none")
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

-- After any change: the title, the samples and the tabs. A look deleted
-- meanwhile closes the window.
function LookWindow.Refresh()
	shell:Refresh()
end

-- Changes one value of a part (from the inspector).
function LookWindow.Change(part, key, value)
	Looks.SetDesign(shell.edited, part, key, value)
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
	Looks.Set(shell.edited, key, value)
	LookWindow.Refresh()
end

-- The look turned into the other view, after a confirmation: its design
-- starts afresh.
function LookWindow.SetView(view)
	if view == Looks.View(shell.edited) then
		return
	end
	local name = shell.edited
	local text = view == "icons" and L["Make look “%s” a look of icons? Its row design starts afresh."]
		or L["Make look “%s” a look of rows? Its row design starts afresh."]
	NameMenu.Confirm(text, Looks.DisplayName(name), L["Change"], function()
		Looks.SetView(name, view)
	end)
end

-- Shows a tab: one of the settings' tabs, or the designer's inspector.
function LookWindow.ShowTab(id)
	shell:ShowTab(id)
end

-- The samples drawn larger (LookWindow.ZOOMS).
function LookWindow.SetZoom(value)
	shell:SetZoom(value)
end

function LookWindow.Zoom()
	return shell.zoom
end

-- The samples' area by the window's size.
function LookWindow.Layout(width, height)
	shell:Layout(width, height)
end

-- The samples over the whole width of the window, the tabs hidden; and back.
function LookWindow.SetWide(on)
	shell:SetWide(on)
end

-- A light backdrop under the samples, or the dark one; for the session.
function LookWindow.SetLightBackdrop(on)
	shell:SetLightBackdrop(on)
end

-- The window resized (from its corner, or by a test).
function LookWindow.Resize(width, height)
	shell:Resize(width, height)
end

-- Switches the window to another look, which the profile may not use: Apply
-- makes it use it.
function LookWindow.Edit(name)
	shell:Edit(name)
end

-- The profile uses the look the window edits.
function LookWindow.Apply()
	shell:Apply()
end

-- The inspector's controls, placed from the top of a scrolled list under
-- the part's line, which stays: a checkbox with its label after it (and a
-- plate's color swatch after that), a label with a colour's swatch after it,
-- or a label over a slider with a field or over a dropdown. A control under
-- another (spec.sub) sits further in.
local CONTROL_HEIGHT = { check = 30, background = 30, color = 30, number = 46, choice = 50 }
-- The list starts under the divider, the controls a little below its top.
LookWindow.LIST_TOP = -46
LookWindow.CONTROLS_TOP = -14
local CONTROL_INDENT = 20

local function place(control, kind, y, x)
	control.label:ClearAllPoints()
	if kind == "check" or kind == "background" then
		control.check:ClearAllPoints()
		control.check:SetPoint("TOPLEFT", x + 8, y)
		control.label:SetPoint("LEFT", control.check, "RIGHT", 4, 0)
		control.swatch:ClearAllPoints()
		control.swatch:SetPoint("LEFT", control.label, "RIGHT", 10, 0)
	elseif kind == "color" then
		control.label:SetPoint("TOPLEFT", x + 12, y - 6)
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
		control.swatch:SetShown(kind == "background" or kind == "color")
		control.slider:SetShown(kind == "number")
		control.input:SetShown(kind == "number")
		control.choice:SetShown(kind == "choice")
		-- Greyed where it does nothing with the part's other values.
		local enabled = not (spec and spec.active) or spec.active(partValues)
		if spec then
			control.label:SetText(spec.label)
			control.label:SetFontObject(enabled and "GameFontHighlight" or "GameFontDisable")
			place(control, kind, y, spec.sub and CONTROL_INDENT or 0)
			y = y - CONTROL_HEIGHT[kind]
		end
		if kind == "check" or kind == "background" then
			control.check:SetChecked(control.value)
		end
		if kind == "background" or kind == "color" then
			-- A plate's color can be picked only while the plate is on.
			local on = (kind == "color" and enabled or control.value == true) and ColorPickerFrame ~= nil
			control.swatch:SetColorRGB(Design.RGB(partValues[kind == "color" and spec.key or spec.colorKey]))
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
	-- The list is as long as its controls; another part starts at its top.
	window.list:SetHeight(-y + 10)
	if window.listPart ~= selected then
		window.listPart = selected
		window.listScroll:SetVerticalScroll(0)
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
	drag = { x = x, y = y, move = Looks.Drag(shell.edited, part, scale() * shell.zoom * UIParent:GetEffectiveScale()) }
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
		local spec = control.spec
		LookWindow.PickColor(control.part, spec and (control.kind == "color" and spec.key or spec.colorKey))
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
	local setting = Looks.Setting(Looks.View(shell.edited), key)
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
		return Looks.View(shell.edited)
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
		return Looks.View(shell.edited) == "icons" and L["Gap Between Icons"] or L["Gap Between Rows"]
	end,
	get = function()
		return Design.Current(section()).gap
	end,
	set = function(value)
		LookWindow.Change("row", "gap", value)
	end,
}

-- The background behind all the rows, a box of the design's: on Appearance,
-- after the glow, with the same controls as every look's boxes.
local BACKGROUND_SETTINGS = {}
for _, setting in ipairs(ns.LookControls.Settings(Design.BACKGROUND_BOX)) do
	local key = setting.key
	setting.tab = "appearance"
	setting.get = function()
		return Design.Current(section()).parts.background[key]
	end
	setting.set = function(value)
		LookWindow.Change("background", key, value)
	end
	BACKGROUND_SETTINGS[#BACKGROUND_SETTINGS + 1] = setting
end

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
	local x = (setting.parent or setting.sub) and INDENT or 0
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
			local r, g, b = Design.RGB(setting.get and setting.get() or Looks.Value(shell.edited, setting.key))
			local function save(red, green, blue)
				if setting.set then
					setting.set(Design.Hex(red, green, blue))
				else
					LookWindow.Set(setting.key, Design.Hex(red, green, blue))
				end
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
					return Looks.Value(shell.edited, setting.key) == value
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
		local value = setting.get and setting.get() or Looks.Value(shell.edited, setting.key)
		local enabled = (not setting.parent or Looks.Value(shell.edited, setting.parent) == true)
			and (not setting.active or setting.active(Design.Current(section()).parts.background))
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
			elseif setting.key == "glow" then
				for _, background in ipairs(BACKGROUND_SETTINGS) do
					controls[#controls + 1] = createSetting(content, background, y)
					y = y - SETTING_HEIGHT[background.kind]
				end
			end
		end
	end
	content:SetHeight(-y + 10)
end

-- The settings' values, from the look.
function LookWindow.UpdateFeed()
	window.updating = true
	local view = Looks.View(shell.edited)
	for _, control in ipairs(window.settings) do
		control.update(view)
	end
	window.updating = false
end

-- The samples on the stage of the window, the feed's background behind
-- them, and last, at the anchor edge, the low-space warning.
local function buildSamples(win)
	window = win.frame
	LookWindow.window = window
	local frame = window
	frame.stage.Back = Frames.CreateBackground(frame.stage)
	frame.preview:EnableMouse(true)
	frame.preview:SetScript("OnMouseDown", function()
		LookWindow.Select("row")
	end)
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
	frame.settings, frame.settingTabs = {}, {}
end

-- One of the tabs of the look's settings.
local function settingsTab(which)
	return function(panel)
		buildSettingsTab(panel, which, window.settings)
		window.settingTabs[#window.settingTabs + 1] = panel
	end
end

-- The designer's tab: the chosen part, whether it is shown, its controls.
local function buildDesignTab(inspector)
	local frame = window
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
	-- The part's controls scroll under the divider when the window is too
	-- low for them.
	local scroll = CreateFrame("ScrollFrame", nil, inspector, "ScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 0, LookWindow.LIST_TOP)
	scroll:SetPoint("BOTTOMRIGHT", -26, 0)
	local list = CreateFrame("Frame", nil, scroll)
	list:SetSize(LookWindow.PANEL_WIDTH - 40, 10)
	scroll:SetScrollChild(list)
	frame.listScroll, frame.list = scroll, list
	frame.controls = {}
	for index = 1, CONTROL_COUNT do
		frame.controls[index] = createControl(list)
	end
end

shell = Shell.New({
	name = LookWindow.NAME,
	store = Looks.store,
	key = "look",
	title = function(display)
		return L["Feed Look: %s"]:format(display)
	end,
	menu = LookMenu.Generator,
	use = LookMenu.Use,
	-- The feed's place, at the far end of the top row.
	resetPosition = {
		enabled = function()
			return LootFeed.feed ~= nil and LootFeed:IsActive() and ns.EditMode.LayoutName() ~= nil
		end,
		click = function()
			if LootFeed.feed then
				ns.EditMode.ResetPosition(LootFeed.feed.frame)
			end
		end,
		tooltip = L["Puts the loot feed back at its default place in the current Edit Mode layout."],
	},
	-- Three of the look's settings (their tab in Looks.Settings), then the
	-- designer's, Layout, whatever the view.
	tabs = {
		{ title = L["Content"], build = settingsTab("content") },
		{ title = L["Appearance"], build = settingsTab("appearance") },
		{ title = L["Timings"], build = settingsTab("timings") },
		{ title = L["Layout"], build = buildDesignTab },
	},
	buildSamples = buildSamples,
	refresh = refreshFeed,
	-- The gold frame shows only on the designer's tab.
	showTab = function()
		if window.layout then
			for _, rowFrame in ipairs(window.rows) do
				mark(rowFrame, window.layout)
			end
		end
	end,
	hint = L["Click a part to choose it, drag it to move it."],
	-- While it is open, the feed shows its sample rows.
	onOpen = function()
		LootFeed:UpdatePreview()
	end,
	onHide = function()
		stopDrag()
		LootFeed:UpdatePreview()
	end,
	onUpdate = function()
		LookWindow.OnUpdate()
	end,
})
LookWindow.shell = shell

-- Opens the window on a look (the profile's, without one); it is built the
-- first time, which waits for the end of combat.
function LookWindow.Open(name)
	return shell:Open(name)
end

-- Opened from Edit Mode (the feed picked there), the window closes when Edit
-- Mode does; opened any other way, it stays. The profile's look, or the look
-- the window shows already.
function LookWindow.OpenFromEditMode()
	shell:OpenFromEditMode()
end

function LookWindow.IsShown()
	return shell:IsShown()
end

function LookWindow.CloseFromEditMode()
	shell:CloseFromEditMode()
end

-- The look the window edits.
function LookWindow.Edited()
	return shell.edited
end

function LookWindow.Toggle()
	shell:Toggle()
end

ns.Slash.Register("feed", function()
	ns.TurnOn.WhenOn("LootFeed", LookWindow.Toggle)
end, L["/ltm feed: open the loot feed's look window"])
