local _, ns = ...
local Bus, Compat, L = ns.Bus, ns.Compat, ns.L

-- A look window: everything about one named look (Core/LookStore.lua) in one
-- window. At its top, a dropdown of the looks showing the look the window
-- edits, with the look menu; choosing a look there edits it, and Apply
-- beside it, shown while the profile uses another look, makes the profile use
-- it; at the far right, Reset Position where the element has a place. On the
-- left, the element's tabs standing on a frame; on the right, its samples on
-- a stage that takes the zoom, over a dark or light backdrop, with the zoom
-- and a button that widens them over the tabs. Resized from its bottom right
-- corner, never smaller than it starts, never beyond the screen.
--
--   local window = ns.LookWindow.New({
--       name = "LootomanLookWindow",     -- its global name, for UISpecialFrames
--       store = <LookStore>,              -- whose looks it edits
--       key = "look",                     -- the setting naming the profile's look
--                                         -- (window:SetKey changes it)
--       title = function(display, key) end,  -- its title for a look's shown name
--       menu = function(callbacks) end,   -- the looks' menu generator: callbacks
--                                         -- { isSelected(name), select(name), created(name) }
--       use = function(name) end,         -- Apply
--       resetPosition = { enabled = fn, click = fn, tooltip = text },  -- optional
--       width = number,                   -- optional: its first width, for samples
--                                         -- that want more room; still as narrow
--                                         -- as WIDTH when resized, and the screen
--       tabs = { { title = text, build = function(panel, window) end }, … },
--       buildSamples = function(window) end,   -- the stage is window.frame.stage
--       refresh = function(window) end,   -- the element's samples and tabs, after the common part
--       showTab = function(window, id) end,
--       hint = text,                      -- under the samples
--       onOpen, onHide, onUpdate = function(window) end,
--   })
--
-- The window is the player's own frame, built the first time it opens, never
-- in combat; Escape and its close button hide it. Opened from Edit Mode (its
-- element picked there), it closes when Edit Mode does; opened any other way,
-- it stays. The zoom, the width, the backdrop and its size last for the
-- session.
local LookWindow = {}
ns.LookWindow = LookWindow

-- A tab of a look's parts, each under its heading, in a scroll frame: the
-- controls of every part (LookControls), each added to controls with its
-- part's path, after its heading's.
--   parts = { { path, heading }, … }
--   how = { specs = { path = spec }, options = { path = options },
--           get(path, key), set(path, key, value), part(path) → the part as
--           drawn, enabled(path, setting) → false greys it (optional),
--           updating() }
function LookWindow.PartsTab(panel, parts, how, controls)
	local LookControls = ns.LookControls
	local scroll = CreateFrame("ScrollFrame", nil, panel, "ScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 0, 0)
	scroll:SetPoint("BOTTOMRIGHT", -26, 0)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(LookWindow.PANEL_WIDTH - 40, 10)
	scroll:SetScrollChild(content)
	local y = -4
	for _, entry in ipairs(parts) do
		local path, heading = entry[1], entry[2]
		local header = LookControls.Create(content, { kind = "header", label = heading }, y, {})
		controls[#controls + 1] = header
		y = y - header.height
		local settings = LookControls.Settings(how.specs[path], how.options and how.options[path])
		local built
		built, y = LookControls.Build(content, settings, y, {
			get = function(setting)
				return how.get(path, setting.key)
			end,
			set = function(setting, value)
				how.set(path, setting.key, value)
			end,
			enabled = how.enabled and function(setting)
				return how.enabled(path, setting)
			end or nil,
			updating = how.updating,
			part = function()
				return how.part(path)
			end,
		})
		for _, control in ipairs(built) do
			control.path = path
			controls[#controls + 1] = control
		end
		y = y - 8
	end
	content:SetHeight(-y + 10)
	return content
end

-- Its smallest size, and its parts' places.
LookWindow.WIDTH = 900
LookWindow.HEIGHT = 640
LookWindow.PREVIEW_WIDTH = 440
-- The tabs' panel on the left, and where the panels start under the top row.
LookWindow.PANEL_WIDTH = LookWindow.WIDTH - LookWindow.PREVIEW_WIDTH - 48
LookWindow.PANEL_TOP = -100
LookWindow.PREVIEW_HEIGHT = LookWindow.HEIGHT + LookWindow.PANEL_TOP - 36
LookWindow.ZOOMS = { 1, 1.5, 2 }
-- Room beside a tab's text, past the game's own.
LookWindow.TAB_PADDING = 8
-- The samples' backdrop, dark or light, each half transparent.
LookWindow.BACKDROPS = { dark = { 0, 0, 0, 0.6 }, light = { 1, 1, 1, 0.5 } }
-- Room between the samples and their area's edge, when they do not fit.
LookWindow.STAGE_MARGIN = 12

local Window = {}
Window.__index = Window

-- Never smaller than it starts, never beyond the screen as it is when the
-- window shows: the UI scale or the resolution may have changed since, so a
-- window too big for it shrinks to fit.
local function fitScreen(frame)
	local width = math.max(LookWindow.WIDTH, UIParent:GetWidth() or 0)
	local height = math.max(LookWindow.HEIGHT, UIParent:GetHeight() or 0)
	frame:SetResizeBounds(LookWindow.WIDTH, LookWindow.HEIGHT, width, height)
	frame:SetSize(math.min(frame:GetWidth(), width), math.min(frame:GetHeight(), height))
end

local function tooltip(button, title, text)
	button:SetScript("OnEnter", function()
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
		GameTooltip_SetTitle(GameTooltip, title)
		GameTooltip_AddNormalLine(GameTooltip, text)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
end

-- A new look window; it builds its frame when it first opens.
function LookWindow.New(def)
	local window = setmetatable({
		def = def,
		store = def.store,
		edited = ns.LookStore.DEFAULT,
		key = def.key,
		zoom = 1,
		wide = false,
		light = false,
		fromEditMode = false,
	}, Window)
	return window
end

-- The look the window edits, or Default's when it is gone.
function Window:Look()
	return self.store:Of(self.edited)
end

function Window:Edited()
	return self.edited
end

function Window:IsShown()
	return self.frame ~= nil and self.frame:IsShown() == true
end

-- After any change: the title, the top row, the tabs' widths, then the
-- element's samples and tabs. A look deleted meanwhile closes the window.
function Window:Refresh()
	local frame = self.frame
	if not frame then
		return
	end
	if not self.store:Get(self.edited) then
		frame:Hide()
		return
	end
	frame:SetTitle(self.def.title(self.store:DisplayName(self.edited), self.key))
	frame.looks:GenerateMenu()
	frame.apply:SetShown(self.edited ~= self.store:Current(self.key))
	if frame.resetPosition then
		frame.resetPosition:SetEnabled(self.def.resetPosition.enabled() == true)
	end
	-- Each tab as wide as its text, in every language: the game sizes a tab
	-- as it shows, which may come before its text is measured.
	if PanelTemplates_TabResize then
		for id = 1, #self.def.tabs do
			PanelTemplates_TabResize(frame["tab" .. id], LookWindow.TAB_PADDING)
		end
	end
	frame.stage:SetScale(self.zoom)
	frame.stage:SetSize(frame.previewWidth / self.zoom, frame.previewHeight / self.zoom)
	frame.backdrop:SetColorTexture(unpack(LookWindow.BACKDROPS[self.light and "light" or "dark"]))
	if self.def.refresh then
		self.def.refresh(self)
	end
end

-- Shows one of the element's tabs.
function Window:ShowTab(id)
	local frame = self.frame
	if not frame then
		return
	end
	frame.tab = id
	PanelTemplates_SetTab(frame, id)
	for index, panel in ipairs(frame.tabPanels) do
		panel:SetShown(id == index)
	end
	if self.def.showTab then
		self.def.showTab(self, id)
	end
end

-- The samples drawn larger (LookWindow.ZOOMS).
function Window:SetZoom(value)
	self.zoom = value
	self:Refresh()
end

function Window:Zoom()
	return self.zoom
end

-- The samples' area by the window's size (as the game reports it, else as it
-- is now): all the room right of the tabs' panel, or over the whole width
-- while wide.
function Window:Layout(width, height)
	local frame = self.frame
	if not frame then
		return
	end
	width = width or frame:GetWidth() or LookWindow.WIDTH
	height = height or frame:GetHeight() or LookWindow.HEIGHT
	frame.previewWidth = self.wide and width - 32 or width - LookWindow.PANEL_WIDTH - 48
	frame.previewHeight = height + LookWindow.PANEL_TOP - 36
	local preview = frame.preview
	preview:ClearAllPoints()
	preview:SetPoint("TOPRIGHT", -16, LookWindow.PANEL_TOP)
	preview:SetSize(frame.previewWidth, frame.previewHeight)
	frame.panel:SetShown(not self.wide)
	frame.inset:SetShown(not self.wide)
	for id = 1, #self.def.tabs do
		frame["tab" .. id]:SetShown(not self.wide)
	end
	self:Refresh()
end

-- The samples over the whole width of the window, the tabs hidden; and back.
function Window:SetWide(on)
	self.wide = on == true
	self:Layout()
end

-- A light backdrop under the samples, or the dark one; for the session.
function Window:SetLightBackdrop(on)
	self.light = on == true
	if self.frame then
		self.frame.lightBackdrop:SetChecked(self.light)
	end
	self:Refresh()
end

-- The window resized (from its corner, or by a test).
function Window:Resize(width, height)
	if self.frame then
		self.frame:SetSize(math.max(LookWindow.WIDTH, width), math.max(LookWindow.HEIGHT, height))
	end
end

-- Switches the window to another look, which the profile may not use: Apply
-- makes it use it.
function Window:Edit(name)
	if self.store:Get(name) then
		self.edited = name
		self:Refresh()
	end
end

-- The profile uses the look the window edits, in the window's setting.
function Window:Apply()
	self.def.use(self.edited, self.key)
	self:Refresh()
end

-- The setting the window's Apply and the profile's look are about, for a
-- kind of look that more than one setting names (the loot rolls' window and
-- panel).
function Window:SetKey(key)
	self.key = key
	self:Refresh()
end

function Window:Build()
	local def, window = self.def, self
	local frame = CreateFrame("Frame", def.name, UIParent, "DefaultPanelFlatTemplate")
	self.frame = frame
	frame:SetSize(math.max(LookWindow.WIDTH, def.width or 0), LookWindow.HEIGHT)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("DIALOG")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	if def.onUpdate then
		frame:SetScript("OnUpdate", function()
			def.onUpdate(window)
		end)
	end
	frame:SetScript("OnHide", function()
		if def.onHide then
			def.onHide(window)
		end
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
		window:Layout(width, height)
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
	table.insert(UISpecialFrames, def.name)

	-- The top row: the looks, with the look menu; the look the window edits is
	-- the chosen one. Apply, while the profile uses another.
	frame.looks = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
	frame.looks:SetPoint("TOPLEFT", 20, -34)
	frame.looks:SetWidth(240)
	frame.looks:SetupMenu(def.menu({
		isSelected = function(name)
			return name == window.edited
		end,
		select = function(name)
			window:Edit(name)
		end,
		created = function(name)
			window:Edit(name)
		end,
	}))
	frame.apply = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	frame.apply:SetPoint("LEFT", frame.looks, "RIGHT", 8, 0)
	frame.apply:SetSize(100, 22)
	frame.apply:SetText(L["Apply"])
	frame.apply:SetScript("OnClick", function()
		window:Apply()
	end)
	tooltip(frame.apply, L["Apply"], L["This profile uses this look from now on."])
	-- The element's place, at the far end of the row: it is not about the look.
	if def.resetPosition then
		frame.resetPosition = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
		frame.resetPosition:SetPoint("TOPRIGHT", -24, -34)
		frame.resetPosition:SetSize(140, 22)
		frame.resetPosition:SetText(L["Reset Position"])
		frame.resetPosition:SetScript("OnClick", def.resetPosition.click)
		tooltip(frame.resetPosition, L["Reset Position"], def.resetPosition.tooltip)
	end

	-- The samples on the right, the tabs' panel on the left.
	frame.preview = CreateFrame("Frame", nil, frame)
	frame.preview:SetPoint("TOPRIGHT", -16, LookWindow.PANEL_TOP)
	frame.preview:SetSize(LookWindow.PREVIEW_WIDTH, LookWindow.PREVIEW_HEIGHT)
	frame.stage = CreateFrame("Frame", nil, frame.preview)
	frame.stage:SetPoint("TOPLEFT")
	-- Over the samples: the zoom, and the button that widens them over the tabs.
	frame.wideButton = CreateFrame("Frame", nil, frame, "MaximizeMinimizeButtonFrameTemplate")
	frame.wideButton:SetPoint("BOTTOMRIGHT", frame.preview, "TOPRIGHT", 0, 2)
	frame.wideButton:SetOnMaximizedCallback(function()
		window:SetWide(true)
	end)
	frame.wideButton:SetOnMinimizedCallback(function()
		window:SetWide(false)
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
				return window.zoom == value
			end, function(chosen)
				window:SetZoom(chosen)
			end, value)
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
		window:SetLightBackdrop(button:GetChecked())
	end)
	if def.hint then
		local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		hint:SetPoint("TOPLEFT", frame.preview, "BOTTOMLEFT", 4, -8)
		hint:SetText(def.hint)
	end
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
	-- A wide sample is cut off at the preview's edge.
	frame.preview:SetClipsChildren(true)
	frame.backdrop = frame.preview:CreateTexture(nil, "BACKGROUND")
	frame.backdrop:SetAllPoints()
	frame.backdrop:SetColorTexture(unpack(LookWindow.BACKDROPS.dark))
	if def.buildSamples then
		def.buildSamples(self)
	end

	-- The tabs, over the panel, each with its own panel.
	local previous
	frame.tabPanels = {}
	for id, tabDef in ipairs(def.tabs) do
		local tab = CreateFrame("Button", nil, frame, "PanelTopTabButtonTemplate")
		tab:SetID(id)
		tab:SetText(tabDef.title)
		if previous then
			tab:SetPoint("LEFT", previous, "RIGHT", 2, 0)
		else
			tab:SetPoint("BOTTOMLEFT", frame.inset, "TOPLEFT", 6, -1)
		end
		tab:SetScript("OnClick", function()
			window:ShowTab(id)
		end)
		frame["tab" .. id] = tab
		previous = tab
		local panel = CreateFrame("Frame", nil, frame.panel)
		panel:SetAllPoints()
		frame.tabPanels[id] = panel
	end
	PanelTemplates_SetNumTabs(frame, #def.tabs)
	for id, tabDef in ipairs(def.tabs) do
		tabDef.build(frame.tabPanels[id], self)
	end

	-- The look changes elsewhere too: in a menu, an import, a rename.
	local store = self.store
	local function refreshShown()
		if frame:IsShown() then
			window:Refresh()
		end
	end
	Bus:On("LookChanged", self, function(_, kind, name)
		if kind == store.kind and name == window.edited then
			refreshShown()
		end
	end)
	Bus:On("LookRenamed", self, function(_, kind, old, new)
		if kind == store.kind and old == window.edited then
			window.edited = new
			refreshShown()
		end
	end)
	-- Another look in use (a menu, another profile): Apply shows or goes.
	Bus:On("SettingChanged", self, function(_, module, key)
		if module == store.module and key == window.key then
			refreshShown()
		end
	end)
	Bus:On("ProfileChanged", self, refreshShown)
	frame.tab = 1
	return frame
end

-- Opens the window on a look (the profile's, without one); it is built the
-- first time, which waits for the end of combat.
function Window:Open(name)
	local store = self.store
	if not self.frame then
		if Compat.InCombat() then
			ns.Print(L["The look window opens out of combat."])
			return false
		end
		self:Build()
		self.edited = store:Get(name) and name or store:Current(self.key)
		self:Layout()
	end
	self.edited = store:Get(name) and name or store:Current(self.key)
	local frame = self.frame
	if not frame:IsShown() then
		self.fromEditMode = false
		fitScreen(frame)
	end
	frame:Show()
	if self.def.onOpen then
		self.def.onOpen(self)
	end
	self:ShowTab(frame.tab)
	self:Refresh()
	return true
end

-- The profile's look, or the look the window shows already.
function Window:OpenFromEditMode()
	local wasShown = self:IsShown()
	if self:Open(wasShown and self.edited or nil) and not wasShown then
		self.fromEditMode = true
	end
end

function Window:CloseFromEditMode()
	if self.fromEditMode and self.frame then
		self.frame:Hide()
	end
	self.fromEditMode = false
end

function Window:Toggle()
	if self:IsShown() then
		self.frame:Hide()
	else
		self:Open()
	end
end
