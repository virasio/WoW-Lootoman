local _, ns = ...
local L, LookParts, Storage, Text = ns.L, ns.LookParts, ns.Storage, ns.Text

-- The controls of a look window's tab, the same in every look window.
--
-- LookControls.Settings(spec, options) lists a part's controls (Core/
-- LookParts.lua), in its kind's order, as setting tables the builder takes:
--   { kind = "dropdown" | "slider" | "checkbox" | "color", key, label,
--     choices = { { value, text } }, min, max, step, format,
--     sub = true (indented under the control before it),
--     active = function(part) end (false greys it: LookParts.Active) }
-- options: labels = { key = text } in place of the kind's, skip = { key =
-- true }, steps = { key = step }, formats = { key = format }, choiceNames =
-- { key = { value = text } } for a part of an element's own, sub = { key =
-- false } for a control that stands on its own where the kind indents it.
--
-- LookControls.Create(parent, setting, y, access) makes one control at y
-- from the top of parent: a header, a checkbox with its label, a colour
-- swatch after its label, a label over a slider (with its value beside it),
-- over a dropdown, or over a text box (with a note under it). access:
--   get(setting) → the value shown; set(setting, value) → saves it;
--   enabled(setting) → false greys the control; updating() → true while the
--   window fills its controls (a slider moved then saves nothing).
-- A setting may carry get, set and a label function of its own, which win.
-- control.update() shows the value again; control.height is its room.
local LookControls = {}
ns.LookControls = LookControls

LookControls.HEIGHT = { header = 30, checkbox = 28, slider = 46, dropdown = 50, text = 48, color = 30 }
LookControls.INDENT = 20
LookControls.SLIDER_WIDTH = 220

-- Every kind's labels, choices, steps and formats.
local LABELS = {
	box = {
		fill = L["Background"], color = L["Color"], opacity = L["Opacity"], border = L["Border"],
		borderColor = L["Border Color"], borderWidth = L["Border Width"], borderOpacity = L["Border Opacity"],
	},
	text = {
		size = L["Text Size"], colorMode = L["Text Color"], color = L["Color"], style = L["Text Style"],
		plate = L["Plate"], plateColor = L["Plate Color"], plateOpacity = L["Plate Opacity"],
	},
	icon = { size = L["Icon Size"], qualityBorder = L["Quality Border"], glow = L["Glow for Rare Items"] },
	list = {
		direction = L["New Rows"], rows = L["Number of Rows"], gap = L["Gap Between Rows"],
		duration = L["Time on Screen"], fade = L["Fade-Out Time"],
	},
	timer = { kind = L["Timer"], colorMode = L["Timer Color"], color = L["Color"] },
	place = { drag = L["Move with the Mouse"], scale = L["Scale"] },
}

local CHOICES = {
	fill = { none = L["None"], game = L["The Game's"], color = L["Own Color"] },
	border = { none = L["None"], game = L["The Game's"], line = L["Line"], soft = L["Soft Edge"] },
	textColorMode = { game = L["The Game's Colors"], own = L["Own Color"] },
	style = { none = L["None"], shadow = L["Shadow"], outline = L["Outline"], thick = L["Thick outline"] },
	direction = { down = L["At the Top"], up = L["At the Bottom"] },
	timerKind = { bar = L["Bar"], seconds = L["Seconds"] },
	timerColorMode = { own = L["Own Color"], time = L["By Time Left"] },
}

local STEPS = { opacity = 5, borderOpacity = 5, plateOpacity = 5, fade = 0.1, scale = 5 }
local FORMATS = {
	opacity = L["%d %%"], borderOpacity = L["%d %%"], plateOpacity = L["%d %%"], scale = L["%d %%"],
	duration = L["%d s"], fade = L["%.1f s"],
}
-- Controls set under the one before them.
local SUB = { color = true, opacity = true, borderColor = true, borderWidth = true, borderOpacity = true,
	plateColor = true, plateOpacity = true }

local function choicesOf(spec, key, own)
	local names = own
	if names then
		names = names
	elseif key == "colorMode" then
		names = spec.kind == "timer" and CHOICES.timerColorMode or CHOICES.textColorMode
	elseif key == "kind" then
		names = CHOICES.timerKind
	else
		names = CHOICES[key]
	end
	local list = {}
	for _, value in ipairs(spec.fields[key].choices) do
		list[#list + 1] = { value, names and names[value] or value }
	end
	return list
end

-- A part's controls; see the top of this file.
function LookControls.Settings(spec, options)
	options = options or {}
	local labels = options.labels or {}
	local list = {}
	for _, key in ipairs(spec.order) do
		if not (options.skip and options.skip[key]) then
			local field = spec.fields[key]
			local sub = SUB[key] == true
			if options.sub and options.sub[key] ~= nil then
				sub = options.sub[key]
			end
			local setting = {
				key = key,
				label = labels[key] or (LABELS[spec.kind] or {})[key],
				sub = sub,
				active = function(part)
					return LookParts.Active(spec, part, key)
				end,
			}
			if field.flag then
				setting.kind = "checkbox"
			elseif field.color then
				setting.kind = "color"
			elseif field.choices then
				setting.kind = "dropdown"
				setting.choices = choicesOf(spec, key, options.choiceNames and options.choiceNames[key])
			else
				setting.kind = "slider"
				setting.min, setting.max = field.range[1], field.range[2]
				setting.step = options.steps and options.steps[key] or STEPS[key] or 1
				setting.format = options.formats and options.formats[key] or FORMATS[key] or "%d"
			end
			list[#list + 1] = setting
		end
	end
	return list
end

local function labelOf(setting)
	if type(setting.label) == "function" then
		return setting.label()
	end
	return setting.label
end

local function formatValue(setting, value)
	return (setting.format or "%d"):format(value)
end

local function getOf(setting, access)
	if setting.get then
		return setting.get()
	end
	return access.get(setting)
end

local function setOf(setting, access, value)
	if setting.set then
		setting.set(value)
	else
		access.set(setting, value)
	end
end

-- The room a note under a text box may take, past its left edge.
LookControls.NOTE_WIDTH = 300

-- One control; see the top of this file.
function LookControls.Create(parent, setting, y, access)
	local control = { setting = setting }
	local x = (setting.sub or setting.parent) and LookControls.INDENT or 0
	control.height = LookControls.HEIGHT[setting.kind] or LookControls.HEIGHT.checkbox
	if setting.kind == "header" then
		control.text = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
		control.text:SetPoint("TOPLEFT", x, y - 6)
		control.text:SetText(labelOf(setting))
		control.update = function()
			control.text:SetText(labelOf(setting))
		end
		return control
	end
	control.label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	if setting.kind == "checkbox" then
		control.check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
		control.check:SetSize(26, 26)
		control.check:SetPoint("TOPLEFT", x, y)
		control.label:SetPoint("LEFT", control.check, "RIGHT", 4, 0)
		control.check:SetScript("OnClick", function(button)
			setOf(setting, access, button:GetChecked() and true or false)
		end)
	elseif setting.kind == "color" then
		-- The colour, as the game's options show one; a click opens the game's
		-- color picker, each colour picked is saved at once, and Cancel puts
		-- the one before back.
		control.label:SetPoint("TOPLEFT", x + 4, y - 6)
		control.swatch = CreateFrame("Button", nil, parent, "ColorSwatchTemplate")
		control.swatch:SetPoint("LEFT", control.label, "RIGHT", 10, 0)
		control.swatch:SetScript("OnClick", function()
			if not ColorPickerFrame then
				return
			end
			local r, g, b = Text.RGB(getOf(setting, access))
			local function save(red, green, blue)
				setOf(setting, access, Text.Hex(red, green, blue))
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
		-- doubled; the value keeps it single, so the box takes up to twice the
		-- value's letters. Saved on Enter and when the box loses the focus, cut
		-- to the value's length: the box then shows what was kept.
		control.label:SetPoint("TOPLEFT", x + 4, y)
		control.input = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
		control.input:SetPoint("TOPLEFT", x + 10, y - 18)
		control.input:SetSize(300, 22)
		control.input:SetAutoFocus(false)
		control.input:SetMaxLetters(setting.maxLetters * 2)
		local function save(input)
			if not access.updating() then
				setOf(setting, access, Text.Truncate((input:GetText():gsub("||", "|")), setting.maxLetters))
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
			control.note:SetWidth((setting.noteWidth or LookControls.NOTE_WIDTH) - x)
			control.note:SetJustifyH("LEFT")
			control.note:SetText((setting.note:gsub("|", "||"):gsub("{[^{}]*}", "|cffffffff%0|r")))
			control.height = LookControls.HEIGHT.text + math.ceil(control.note:GetStringHeight()) + 8
		end
		if setting.tooltip then
			control.input:SetScript("OnEnter", function(input)
				GameTooltip:SetOwner(input, "ANCHOR_RIGHT")
				GameTooltip_SetTitle(GameTooltip, labelOf(setting))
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
		control.slider:SetSize(LookControls.SLIDER_WIDTH, 20)
		control.value = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		control.value:SetPoint("LEFT", control.slider, "RIGHT", 12, 0)
		control.slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
			if not access.updating() then
				setOf(setting, access, Storage.OnStep(value, setting.min, setting.max, setting.step))
			end
		end, control)
	else
		control.label:SetPoint("TOPLEFT", x + 4, y)
		control.choice = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
		control.choice:SetPoint("TOPLEFT", x + 4, y - 16)
		control.choice:SetWidth(LookControls.SLIDER_WIDTH)
		control.choice:SetupMenu(function(_, root)
			local choices = type(setting.choices) == "function" and setting.choices() or setting.choices or {}
			for _, choice in ipairs(choices) do
				root:CreateRadio(choice[2], function(value)
					return getOf(setting, access) == value
				end, function(value)
					setOf(setting, access, value)
				end, choice[1])
			end
		end)
	end
	control.label:SetText(labelOf(setting))
	control.update = function()
		control.label:SetText(labelOf(setting))
		local value = getOf(setting, access)
		local enabled = access.enabled(setting) ~= false
		control.label:SetFontObject(enabled and "GameFontHighlight" or "GameFontDisable")
		if control.check then
			control.check:SetChecked(value)
			control.check:SetEnabled(enabled)
		elseif control.swatch then
			control.swatch:SetColorRGB(Text.RGB(value))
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

-- A part's controls made one under another from y; returns them and the y
-- under the last. access as in Create; access.part() gives the part's values
-- now, for what greys what.
function LookControls.Build(parent, settings, y, access)
	local controls = {}
	local function enabled(setting)
		if access.enabled and access.enabled(setting) == false then
			return false
		end
		return not setting.active or setting.active(access.part())
	end
	local wrapped = { get = access.get, set = access.set, updating = access.updating, enabled = enabled }
	for _, setting in ipairs(settings) do
		local control = LookControls.Create(parent, setting, y, wrapped)
		controls[#controls + 1] = control
		y = y - control.height
	end
	return controls, y
end
