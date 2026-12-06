-- A stand-in for the game's frame API, enough for UI code to run in tests.
-- Frames, textures and font strings record what is done with them; methods
-- the tests do not look at do nothing. Like the client, a frame is visible
-- only when it and all its parents are shown, and takes its parent's strata
-- when the parent changes. Loader.LoadAddon installs it; Loader.ui is the
-- last installed one.
--
-- A frame made from a secure template is protected: in combat (api.inCombat,
-- which the loader ties to the fake client) showing, hiding, moving, sizing it
-- or setting its attributes is refused and recorded in api.blocked, as the
-- client blocks it; anchoring it to a texture or a font string fails at any
-- time, as in the client. api.SecureClick plays a click on such a button: its
-- wrapped secure snippet, its action (type "item" records api.used), then the
-- hooks.

local UI = {}

local function noop() end

local methods = {}

-- The last installed api.
local current

-- Whether a call on a protected frame is refused now; it is recorded.
local function blocked(frame, call)
	if frame.protected and current and current.inCombat and current.inCombat() then
		current.blocked[#current.blocked + 1] = call
		return true
	end
	return false
end

-- A frame's OnShow or OnHide script and its hooks, as the client runs them.
local function runScript(frame, name)
	if frame.scripts[name] then
		frame.scripts[name](frame)
	end
	for _, hook in ipairs(frame.hooks and frame.hooks[name] or {}) do
		hook(frame)
	end
end

-- A dropdown builds its menu when it is shown, as Blizzard's does
-- (DropdownSelectionTextMixin:OnShow calls GenerateMenu). OnShow and OnHide run
-- when the frame itself is shown or hidden (not when a parent is).
function methods:SetShown(shown)
	if blocked(self, shown and "Show" or "Hide") then
		return
	end
	local was = self.shown
	self.shown = shown and true or false
	if self.dropdown and self.shown and not was then
		self:GenerateMenu()
	end
	if self.shown ~= was then
		runScript(self, self.shown and "OnShow" or "OnHide")
	end
end
function methods:Show() self:SetShown(true) end
function methods:Hide() self:SetShown(false) end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (self.parent == nil or self.parent:IsVisible()) end
function methods:SetAlpha(alpha) self.alpha = alpha end
function methods:GetAlpha() return self.alpha end
function methods:SetMovable(movable) self.movable = movable end
function methods:IsMovable() return self.movable == true end
function methods:SetIgnoreParentAlpha(ignore) self.ignoresParentAlpha = ignore end
function methods:SetScript(name, fn) self.scripts[name] = fn end
function methods:GetScript(name) return self.scripts[name] end
function methods:ClearAllPoints()
	if not blocked(self, "ClearAllPoints") then
		self.points = {}
	end
end
function methods:SetPoint(...)
	local relative = select(2, ...)
	if self.protected and type(relative) == "table" and relative.isRegion then
		error("Action[SetPoint] failed because[Cannot anchor protected frames to regions]", 2)
	end
	if not blocked(self, "SetPoint") then
		self.points[#self.points + 1] = { ... }
	end
end
-- An anchor as the client gives it back: point, relative frame, relative
-- point, x, y (a SetPoint(point, x, y) is relative to the parent).
function methods:GetPoint(index)
	local anchor = self.points[index or 1]
	if not anchor then
		return nil
	end
	if type(anchor[2]) ~= "table" then
		return anchor[1], self.parent, anchor[1], anchor[2] or 0, anchor[3] or 0
	end
	return anchor[1], anchor[2], anchor[3] or anchor[1], anchor[4] or 0, anchor[5] or 0
end
function methods:SetSize(width, height)
	if not blocked(self, "SetSize") then
		local changed = self.width ~= width or self.height ~= height
		self.width, self.height = width, height
		-- As the game does, a frame hears that its size changed.
		if changed and self.scripts and self.scripts.OnSizeChanged then
			self.scripts.OnSizeChanged(self, width, height)
		end
	end
end
function methods:SetResizable(resizable) self.resizable = resizable end
function methods:SetClipsChildren(clips) self.clipsChildren = clips end
function methods:SetResizeBounds(...) self.resizeBounds = { ... } end
function methods:StartSizing(point, fromMouse) self.sizing, self.sizingFromMouse = point, fromMouse end
function methods:StopMovingOrSizing() self.sizing, self.moving = nil, nil end
function methods:StartMoving() self.moving = true end
function methods:RegisterForDrag(...) self.dragButtons = { ... } end
-- A frame's centre, in its own scale: where a test put it (frame.center), as
-- the client knows it after a drag.
function methods:GetCenter()
	if self.center then
		return self.center[1], self.center[2]
	end
end
function methods:SetAttribute(name, value)
	if not blocked(self, "SetAttribute") then
		self.attributes = self.attributes or {}
		self.attributes[name] = value
	end
end
function methods:GetAttribute(name) return self.attributes and self.attributes[name] end
function methods:SetAllPoints(target) self.allPoints = target or self.parent end
function methods:SetDesaturated(desaturated) self.desaturated = desaturated end
function methods:SetColorTexture(r, g, b, a) self.colorTexture = { r, g, b, a } end
function methods:SetFrameLevel(level) self.level = level end
function methods:SetWidth(width) self.width = width end
-- A frame's size: what SetSize, SetWidth and SetHeight gave (anchors set none).
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
-- Positive insets shrink the area that takes the mouse, negative ones grow it.
function methods:SetHitRectInsets(left, right, top, bottom) self.hitRectInsets = { left, right, top, bottom } end
function methods:SetHeight(height) self.height = height end
function methods:EnableMouseWheel(enabled) self.wheel = enabled end
function methods:SetMouseClickEnabled(enabled) self.mouseClicks = enabled end
function methods:SetMouseMotionEnabled(enabled) self.mouseMotion = enabled end
function methods:IsMouseOver() return self.mouseOver == true end
function methods:SetParent(parent)
	self.parent = parent
	self.strata = parent.strata
end
function methods:GetParent() return self.parent end
function methods:GetName() return self.name end
function methods:SetFrameStrata(strata) self.strata = strata end
function methods:GetFrameStrata() return self.strata end
function methods:SetText(text) self.text = text end
function methods:SetFont(file, size, flags) self.font = { file, size, flags } end
-- A font string's font: what SetFont gave, else the template's (GameFontNormal's).
function methods:GetFont()
	if self.font then
		return self.font[1], self.font[2], self.font[3]
	end
	return "Fonts\\FRIZQT__.TTF", 12, ""
end
function methods:SetShadowOffset(x, y) self.shadowOffset = { x, y } end
function methods:SetShadowColor(r, g, b, a) self.shadowColor = { r, g, b, a } end
-- A texture shows a file or a colour: each replaces the other.
function methods:SetColorTexture(r, g, b, a) self.colorTexture, self.texture = { r, g, b, a }, nil end
-- About 7 pixels a letter (not a byte: "×" is two bytes in UTF-8); an atlas
-- in the text (a coin) is one letter.
function methods:GetUnboundedStringWidth()
	-- A secret text's size is secret too, as the client gives it.
	if type(self.text) == "table" and self.text.secret then
		return { secret = true }
	end
	return select(2, (self.text or ""):gsub("|A[^|]*|a", "M"):gsub("[^\128-\191]", "")) * 7
end
-- A text without a width of its own is as wide as its letters.
function methods:GetStringWidth() return self:GetUnboundedStringWidth() end
-- A text wraps every 520 pixels, 14 pixels a line.
function methods:GetStringHeight()
	local width = self:GetUnboundedStringWidth()
	if type(width) == "table" then
		return width
	end
	return 14 * math.max(1, math.ceil(width / 520))
end
function methods:SetGradient(orientation, from, to) self.gradient = { orientation, from, to } end
function methods:GetText() return self.text end
function methods:SetTextColor(r, g, b) self.color = { r, g, b } end
-- Before any SetTextColor, its font object's colour: white here.
function methods:GetTextColor()
	local color = self.color or { 1, 1, 1 }
	return color[1], color[2], color[3], 1
end
function methods:SetJustifyH(justify) self.justify = justify end
function methods:SetTexture(texture) self.texture, self.colorTexture = texture, nil end
function methods:SetAtlas(atlas) self.atlas = atlas end
function methods:SetVertexColor(r, g, b) self.vertex = { r, g, b } end
function methods:SetTexCoord(...) self.texCoord = { ... } end
function methods:SetScale(scale) self.scale = scale end
function methods:GetScale() return self.scale or 1 end
function methods:GetEffectiveScale() return self.scale or 1 end
function methods:GetFrameLevel() return self.level or 0 end
function methods:SetChecked(checked) self.checked = checked end
function methods:GetChecked() return self.checked end
function methods:SetEnabled(enabled) self.enabled = enabled end
-- A status bar's range and value.
function methods:SetMinMaxValues(low, high) self.range = { low, high } end
function methods:SetValue(value) self.value = value end
function methods:SetStatusBarColor(r, g, b) self.statusBarColor = { r, g, b } end
function methods:GetValue() return self.value end
-- A panel template's title (DefaultPanelFlatTemplate's SetTitle).
function methods:SetTitle(text) self.title = text end
-- A button's textures: an atlas or a file.
function methods:SetNormalAtlas(atlas) self.normalAtlas = atlas end
function methods:SetNormalTexture(texture) self.normalTexture = texture end
function methods:IsEnabled() return self.enabled ~= false end
function methods:SetFontObject(font) self.fontObject = font end
function methods:HookScript(name, fn)
	self.hooks = self.hooks or {}
	self.hooks[name] = self.hooks[name] or {}
	table.insert(self.hooks[name], fn)
end
-- The options panel's controls (DefaultTooltipMixin).
function methods:SetTooltipFunc(fn) self.tooltipFunc = fn end
-- Slider: MinimalSliderWithSteppersTemplate.
function methods:Init(value, minValue, maxValue, steps) self.value, self.range = value, { minValue, maxValue, steps } end
function methods:RegisterCallback(event, fn, owner) self.callbacks = self.callbacks or {}; self.callbacks[event] = { fn, owner } end
-- Dropdown: WowStyle1DropdownTemplate and WowStyle2DropdownTemplate.
function methods:SetupMenu(generator) self.menu = generator end
-- Like Blizzard's: the menu is built only once a generator is set.
function methods:GenerateMenu()
	self.generated = (self.generated or 0) + 1
	if self.menu then
		UI.OpenMenu(self)
	end
end
function methods:CreateTexture()
	local texture = UI.NewFake(self)
	texture.isRegion = true
	return texture
end
-- A font string's template is its font object until SetFontObject changes it.
function methods:CreateFontString(_, layer, template)
	local text = UI.NewFake(self)
	text.layer, text.fontObject, text.isRegion = layer, template, true
	return text
end

-- A fake frame, texture or font string; shown by default, like a new frame.
function UI.NewFake(parent, strata)
	local fake = { parent = parent, shown = true, alpha = 1, scripts = {}, points = {}, strata = strata or "MEDIUM" }
	return setmetatable(fake, {
		-- Game API methods start with a capital letter; unset fields stay nil.
		__index = function(_, key)
			if methods[key] then
				return methods[key]
			end
			if type(key) == "string" and key:match("^%u") then
				return noop
			end
			return nil
		end,
	})
end

-- Blizzard's item quality colours (ITEM_QUALITY_COLORS), Poor to Legendary.
UI.QUALITY_COLORS = {
	[0] = { r = 0.62, g = 0.62, b = 0.62 },
	[1] = { r = 1, g = 1, b = 1 },
	[2] = { r = 0.12, g = 1, b = 0 },
	[3] = { r = 0, g = 0.44, b = 0.87 },
	[4] = { r = 0.64, g = 0.21, b = 0.93 },
	[5] = { r = 1, g = 0.5, b = 0 },
}

-- A menu description (Blizzard_Menu's ElementMenuDescription) that records
-- what is built into it.
local function newDescription(kind, text)
	local description = { kind = kind, text = text, entries = {}, initializers = {} }
	local function add(entry)
		description.entries[#description.entries + 1] = entry
		return entry
	end
	function description:CreateRadio(radioText, isSelected, setSelected, data)
		local radio = add(newDescription("radio", radioText))
		radio.isSelected, radio.setSelected, radio.data = isSelected, setSelected, data
		return radio
	end
	function description:CreateCheckbox(checkboxText, isSelected, setSelected, data)
		local checkbox = add(newDescription("checkbox", checkboxText))
		checkbox.isSelected, checkbox.setSelected, checkbox.data = isSelected, setSelected, data
		return checkbox
	end
	function description:CreateButton(buttonText, callback)
		local button = add(newDescription("button", buttonText))
		button.callback = callback
		return button
	end
	function description:CreateDivider()
		return add(newDescription("divider"))
	end
	function description:SetGridMode(direction, columns) self.grid = { direction, columns } end
	function description:DeactivateSubmenu() self.submenuDeactivated = true end
	function description:ForceOpenSubmenu() self.submenuOpened = true end
	function description:AddInitializer(initializer) self.initializers[#self.initializers + 1] = initializer end
	function description:SetTooltip(fn) self.tooltip = fn end
	function description:SetEnabled(enabled) self.enabled = enabled end
	-- Test helpers: the tooltip's lines, and what shows on hover.
	function description:TooltipLines()
		local lines = {}
		self.tooltip(lines, self)
		return lines
	end
	function description:Hover()
		local button, menu = { attached = {} }, { closed = false }
		function menu:Close() self.closed = true end
		for _, initializer in ipairs(self.initializers) do
			initializer(button, self, menu)
		end
		return button.attached, menu
	end
	return description
end

-- The menu of a dropdown (DropdownButton:SetupMenu) as it opens.
function UI.OpenMenu(dropdown)
	local root = newDescription("root")
	dropdown.menu(dropdown, root)
	return root
end

function UI.Install()
	local api = { frames = {}, blocked = {}, used = {} }
	current = api

	api.UIParent = UI.NewFake()
	rawset(_G, "UIParent", api.UIParent)
	rawset(_G, "CreateFrame", function(_, name, parent, template)
		local frame = UI.NewFake(parent)
		frame.template = template
		frame.protected = type(template) == "string" and template:find("Secure") ~= nil
		-- A named frame is a global, as in the client.
		if name then
			frame.name = name
			rawset(_G, name, frame)
		end
		-- What a template's frame holds that the code reads.
		if template == "InputScrollFrameTemplate" then
			frame.EditBox, frame.CharCount = UI.NewFake(frame), UI.NewFake(frame)
		elseif template == "ScrollFrameTemplate" then
			-- ScrollFrame_OnLoad makes the bar.
			frame.ScrollBar = UI.NewFake(frame)
		elseif template and template:match("DropdownTemplate$") then
			frame.dropdown = true
		elseif template == "UIPanelCloseButtonNoScripts" then
			-- Above a panel's border and title bar (frame levels 500 and 510).
			frame.level = 510
		elseif template == "DefaultPanelFlatTemplate" then
			-- DefaultPanelBaseTemplate's border; DefaultPanelFlatTemplate's
			-- background, where the template puts it.
			frame.NineSlice = UI.NewFake(frame)
			frame.Bg = UI.NewFake(frame)
			frame.Bg:SetPoint("TOPLEFT", 6, -20)
			frame.Bg:SetPoint("BOTTOMRIGHT", -2, 2)
		elseif template == "NineSlicePanelTemplate" then
			-- NineSliceCodeTemplate: its parent's rect, above its content.
			frame:SetAllPoints(parent)
			frame.level = 500
		elseif template == "ColorSwatchTemplate" then
			-- ColorSwatchMixin.
			function frame:SetColorRGB(r, g, b) self.color = { r, g, b } end
		end
		api.frames[#api.frames + 1] = frame
		return frame
	end)

	local tooltip = { shown = false, lines = {} }
	function tooltip:SetOwner(owner) self.owner, self.lines, self.bagItem, self.compared = owner, {}, nil, false end
	function tooltip:ClearAllPoints() self.points = {} end
	function tooltip:SetPoint(...) self.points = self.points or {}; self.points[#self.points + 1] = { ... } end
	function tooltip:SetBagItem(bag, slot) self.bagItem = { bag, slot } end
	function tooltip:AddLine(text) self.lines[#self.lines + 1] = text end
	function tooltip:AddDoubleLine(left, right) self.lines[#self.lines + 1] = tostring(left) .. " | " .. tostring(right) end
	function tooltip:SetHyperlink(link) self.link = link end
	function tooltip:SetCurrencyByID(id) self.currency = id end
	function tooltip:SetItemByID(id) self.item = id end
	function tooltip:Show() self.shown = true end
	function tooltip:Hide() self.shown = false end
	function tooltip:IsOwned(owner) return self.owner == owner end
	api.tooltip = tooltip
	rawset(_G, "GameTooltip", tooltip)
	-- The comparison with what is equipped shows while the compare key is held
	-- (TooltipUtil.lua); api.compare holds it.
	rawset(_G, "TooltipUtil", { ShouldDoItemComparison = function() return api.compare == true end })
	rawset(_G, "GameTooltip_ShowCompareItem", function(owner) owner.compared = true end)

	rawset(_G, "GetMoneyString", function(copper) return copper .. " copper" end)
	rawset(_G, "ColorManager", {
		GetColorDataForItemQuality = function(quality)
			return UI.QUALITY_COLORS[quality]
		end,
		-- Like the client: no loot border for Poor items.
		GetAtlasDataForLootBorderItemQuality = function(quality)
			return quality and quality >= 1 and "loottoast-itemborder-" .. quality or nil
		end,
		GetAtlasDataForNewItemQuality = function(quality)
			return "bags-glow-" .. quality
		end,
	})
	rawset(_G, "CreateColor", function(r, g, b, a) return { r = r, g = g, b = b, a = a } end)
	-- Blizzard's menu API (Blizzard_Menu), as far as a dropdown's menu uses it.
	rawset(_G, "MenuConstants", { VerticalGridDirection = 2 })
	rawset(_G, "MenuVariants", { GearButtonAnchor = "gear anchor", CancelButtonAnchor = "cancel anchor" })
	local function attach(kind)
		return function(parent)
			local button = { kind = kind }
			parent.attached[#parent.attached + 1] = button
			return button
		end
	end
	rawset(_G, "MenuTemplates", {
		AttachAutoHideGearButton = attach("gear"),
		AttachAutoHideCancelButton = attach("cancel"),
		SetUtilityButtonTooltipText = function(button, text) button.tooltip = text end,
		SetUtilityButtonAnchor = function(button, anchor, relativeTo) button.anchor = { anchor, relativeTo } end,
		SetUtilityButtonClickHandler = function(button, handler) button.click = handler end,
	})
	-- With a size, the atlas markup says it, height first, as the real one does.
	rawset(_G, "CreateAtlasMarkup", function(atlas, width, height)
		return "|A:" .. atlas .. (width and (":" .. (height or 0) .. ":" .. width) or "") .. "|a"
	end)
	-- Secure handlers (SecureHandlers.lua): the snippet runs before the script.
	rawset(_G, "SecureHandlerWrapScript", function(frame, script, _, preBody)
		frame.wrapped = frame.wrapped or {}
		frame.wrapped[script] = preBody
	end)
	-- A click on a secure button, as the client plays it: the wrapped snippet,
	-- run with a handle that may set attributes in combat too; the action of
	-- the button's type for that mouse button; the OnClick hooks.
	function api.SecureClick(frame, button, down)
		local snippet = frame.wrapped and frame.wrapped.OnClick
		if snippet then
			local handle = {
				SetAttribute = function(_, name, value)
					frame.attributes = frame.attributes or {}
					frame.attributes[name] = value
				end,
				GetAttribute = function(_, name) return frame:GetAttribute(name) end,
			}
			assert(loadstring("local self, button, down = ...\n" .. snippet))(handle, button, down)
		end
		local suffix = button == "RightButton" and "2" or "1"
		if not down and (frame:GetAttribute("type" .. suffix) or frame:GetAttribute("type")) == "item" then
			api.used[#api.used + 1] = frame:GetAttribute("item")
		end
		for _, hook in ipairs(frame.hooks and frame.hooks.OnClick or {}) do
			hook(frame, button, down)
		end
	end
	-- NineSliceUtil.ApplyLayoutByName: the layout's pieces as textures under
	-- their keys, as NineSliceUtil.ApplyLayout makes them; a layout the game
	-- does not have is an error there too (NineSliceLayouts[name] is nil).
	local layouts = {
		ButtonFrameTemplateNoPortrait = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner",
			"TopEdge", "BottomEdge", "LeftEdge", "RightEdge" },
		TooltipDefaultLayout = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner",
			"TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "Center" },
	}
	rawset(_G, "NineSliceUtil", {
		ApplyLayoutByName = function(container, name)
			local pieces = assert(layouts[name], "no NineSlice layout " .. tostring(name))
			container.layoutName = name
			for _, piece in ipairs(pieces) do
				local texture = rawget(container, piece) or container:CreateTexture()
				rawset(container, piece, texture)
				texture:Show()
			end
		end,
	})
	rawset(_G, "TEXTURE_ITEM_QUEST_BANG", "Interface\\ContainerFrame\\UI-Icon-QuestBang")
	rawset(_G, "TEXTURE_ITEM_QUEST_BORDER", "Interface\\ContainerFrame\\UI-Icon-QuestBorder")
	-- A tooltip's title goes first among its lines (a menu's tooltip gives a plain list).
	rawset(_G, "GameTooltip_SetTitle", function(owner, text)
		local lines = owner.lines or owner
		lines[#lines + 1] = text
	end)
	rawset(_G, "GameTooltip_AddNormalLine", function(owner, text)
		local lines = owner.lines or owner
		lines[#lines + 1] = text
	end)
	api.OpenMenu = UI.OpenMenu
	-- MenuUtil.CreateContextMenu: the last menu opened, as built.
	rawset(_G, "MenuUtil", { CreateContextMenu = function(owner, generator)
		local root = newDescription("root")
		generator(owner, root)
		api.contextMenu = root
		return root
	end })
	api.cursor = { 0, 0 }
	rawset(_G, "GetCursorPosition", function() return api.cursor[1], api.cursor[2] end)
	-- Escape: Blizzard hides the frames named in UISpecialFrames
	-- (CloseSpecialWindows in UIParentPanelManager.lua).
	local specialFrames = {}
	rawset(_G, "UISpecialFrames", specialFrames)
	function api.PressEscape()
		local found = false
		for _, name in pairs(specialFrames) do
			local frame = _G[name]
			if frame and frame:IsShown() then
				frame:Hide()
				found = true
			end
		end
		return found
	end
	rawset(_G, "MinimalSliderWithSteppersMixin", {
		Label = { Left = 1, Right = 2, Top = 3, Min = 4, Max = 5 },
		Event = { OnValueChanged = "OnValueChanged" },
	})
	rawset(_G, "CreateMinimalSliderFormatter", function(_, formatter) return formatter or tostring end)
	-- Runs hook after the table's function, with the same arguments.
	rawset(_G, "hooksecurefunc", function(object, name, hook)
		local original = object[name]
		object[name] = function(...)
			local results = { original(...) }
			hook(...)
			return unpack(results)
		end
	end)
	-- The tabs of a frame (SharedUIPanelTemplates.lua): the chosen one.
	rawset(_G, "PanelTemplates_SetNumTabs", function(frame, count) frame.numTabs = count end)
	rawset(_G, "PanelTemplates_SetTab", function(frame, id) frame.selectedTab = id end)
	-- A tab as wide as its text and the padding (here: the padding it was given).
	rawset(_G, "PanelTemplates_TabResize", function(tab, padding) tab.resizedWith = padding end)
	-- The game's color picker (Blizzard_ColorPickerFrame): what it was opened
	-- with, and Pick(r, g, b) or Cancel() as the player does.
	local picker = { shown = false }
	function picker:SetupColorPickerAndShow(info)
		self.info, self.shown, self.color = info, true, { info.r, info.g, info.b }
	end
	function picker:GetColorRGB() return self.color[1], self.color[2], self.color[3] end
	function picker:Pick(r, g, b)
		self.color = { r, g, b }
		self.info.swatchFunc()
	end
	function picker:Cancel()
		self.shown = false
		self.info.cancelFunc({ r = self.info.r, g = self.info.g, b = self.info.b })
	end
	api.colorPicker = picker
	rawset(_G, "ColorPickerFrame", picker)
	rawset(_G, "GameFontNormal", { GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "" end })
	rawset(_G, "NumberFontNormal", { GetFont = function() return "Fonts\\ARIALN.TTF", 14, "OUTLINE" end })
	return api
end

return UI
