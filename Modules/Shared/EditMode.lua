local _, ns = ...
local Bus, Compat, L, Storage = ns.Bus, ns.Compat, ns.L, ns.Storage

-- Places module frames with Blizzard's Edit Mode through LibEditMode.
-- Positions are kept per Edit Mode layout in the profile
-- section "positions": positions[key][layoutName] = { point, x, y }. They are
-- restored when the layout or the profile changes, and follow a layout that
-- is renamed or copied. Module settings can also be shown in the frame's
-- Edit Mode dialog, bound to the same profile values as the options page.
--
--   ns.EditMode.Register(module, frame, {
--       key = "LootFeed",                    -- in the positions section; default module.name
--       name = <localized name>,             -- shown in Edit Mode; default module.title
--       default = { point = "CENTER", x = 250, y = 0 },
--       settings = {                         -- shown in the Edit Mode dialog
--           { kind = "header", label = … },  -- a divider with a title, starts a group
--           { kind = "slider", key = "rows", label = …, tooltip = …, min = 1, max = 20, step = 1, format = "%d" },
--           { kind = "dropdown", key = "direction", label = …, choices = { { "up", <label> }, … } },
--           { kind = "dropdown", key = "look", label = …, generator = function(owner, root) end },
--                                            -- a menu of its own (LibEditMode's generator)
--           { kind = "checkbox", key = "money", label = … },
--       },
--       onEditMode = function(active) end,   -- show a preview while Edit Mode is on
--       buttons = { { text = …, click = function() end } },   -- in the Edit Mode dialog
--       noReset = true,                      -- no Reset To Default button in the dialog
--       window = function() end,             -- the owner's window instead of the dialog
--       closeWindow = function() end,        -- when the frame is no longer picked
--   })
--
-- A frame with a window of its own is still moved in Edit Mode, but picking it
-- opens that window rather than the library's dialog (EditMode.ResetPosition
-- puts it back where it starts); picking another frame or system calls
-- closeWindow.
--
-- LibEditMode draws the selection on the frame itself, so a hidden frame
-- cannot be picked: an active module shows a preview in onEditMode(true). An
-- inactive module keeps its frame hidden, which leaves it out of Edit Mode.
local EditMode = {}
ns.EditMode = EditMode

local entries = {}
local lib
-- Frames whose dialog has no Reset To Default button (options.noReset), frames
-- with a window of their own instead of the dialog (options.window), and the
-- dialog that is watched for them (see onDialogUpdate).
local noReset, windows = {}, {}
local hookedDialog
local layoutName
-- True while a value set in the Edit Mode dialog is being stored.
local fromDialog = false

-- The selection LibEditMode draws over a frame (its own frame, a child of
-- ours), or nil without the library.
function EditMode.Selection(frame)
	return lib and type(lib.frameSelections) == "table" and lib.frameSelections[frame] or nil
end

-- Sets how far a frame's selection reaches past the frame on each side, for a
-- frame whose drawing reaches past it (the loot feed's background).
function EditMode.Outset(frame, pixels)
	local selection = EditMode.Selection(frame)
	if not (selection and selection.SetPoint) then
		return
	end
	selection:ClearAllPoints()
	selection:SetPoint("TOPLEFT", frame, "TOPLEFT", -pixels, pixels)
	selection:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", pixels, -pixels)
end

-- Picks a frame as a click on its selection does (the library's own
-- handler), now in Edit Mode, or as soon as Edit Mode opens.
local pendingPick
local function pick(frame)
	local selection = EditMode.Selection(frame)
	local onMouseDown = selection and selection.GetScript and selection:GetScript("OnMouseDown")
	if onMouseDown and not Compat.InCombat() then
		onMouseDown(selection)
	end
end

local function positions()
	return Storage:GetSection("positions")
end

local POINTS = {
	TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true,
	RIGHT = true, BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true,
}

-- A frame's positions from a profile text: only well-formed ones, { point, x,
-- y } per Edit Mode layout.
local function cleanPositions(layouts)
	local kept = {}
	for layout, position in pairs(layouts) do
		if type(layout) == "string" and type(position) == "table" and POINTS[position.point]
			and type(position.x) == "number" and type(position.y) == "number" then
			kept[layout] = { point = position.point, x = position.x, y = position.y }
		end
	end
	return kept
end

-- A module's frame positions (key as in Register) can be shared with its
-- settings in profile texts (Share), as the part "Position" under them.
function EditMode.SharePosition(module, key)
	ns.Share.RegisterPart({
		name = "positions:" .. key,
		module = module,
		label = L["Position"],
		get = function(profile)
			local sections = type(profile.sections) == "table" and profile.sections
			local saved = sections and type(sections.positions) == "table" and sections.positions[key]
			return type(saved) == "table" and saved or nil
		end,
		set = function(profile, layouts)
			profile.sections = type(profile.sections) == "table" and profile.sections or {}
			local saved = profile.sections.positions
			profile.sections.positions = type(saved) == "table" and saved or {}
			profile.sections.positions[key] = layouts
		end,
		clean = cleanPositions,
	})
end

local function apply(entry)
	local saved = layoutName and positions()[entry.key]
	local position = saved and saved[layoutName] or entry.default
	entry.frame:ClearAllPoints()
	entry.frame:SetPoint(position.point, position.x, position.y)
end

local function applyAll()
	for _, entry in ipairs(entries) do
		apply(entry)
	end
end

local function preview(entry, active)
	if entry.onEditMode and entry.module:IsActive() then
		entry.onEditMode(active)
	end
end

-- Positions of one layout under another name (or none, to forget them), in
-- every profile; move drops the old name.
local function copyLayout(from, to, move)
	Storage:EachSection("positions", function(section)
		for _, layouts in pairs(section) do
			if type(layouts) == "table" and layouts[from] then
				if to then
					layouts[to] = layouts[from]
				end
				if move then
					layouts[from] = nil
				end
			end
		end
	end)
end

local function setup()
	lib:RegisterCallback("layout", function(name)
		layoutName = name
		applyAll()
	end)
	lib:RegisterCallback("create", function(name, _, sourceName)
		if sourceName then
			copyLayout(sourceName, name, false)
		end
	end)
	lib:RegisterCallback("rename", function(oldName, newName)
		copyLayout(oldName, newName, true)
		layoutName = layoutName == oldName and newName or layoutName
	end)
	lib:RegisterCallback("delete", function(name)
		copyLayout(name, nil, true)
	end)
	lib:RegisterCallback("enter", function()
		for _, entry in ipairs(entries) do
			preview(entry, true)
		end
		if pendingPick then
			local frame = pendingPick
			pendingPick = nil
			pick(frame)
		end
	end)
	lib:RegisterCallback("exit", function()
		for _, entry in ipairs(entries) do
			preview(entry, false)
		end
	end)
	Bus:On("ProfileChanged", EditMode, applyAll)
	Bus:On("ModuleToggled", EditMode, function(_, name, active)
		for _, entry in ipairs(entries) do
			if entry.module.name == name then
				if active then
					apply(entry)
				end
				if lib:IsInEditMode() then
					preview(entry, active)
				end
			end
		end
	end)
	-- A value changed on the options page shows in an open Edit Mode dialog.
	-- A change made in the dialog itself does not rebuild it: that would hide
	-- and recreate the slider being dragged.
	Bus:On("SettingChanged", EditMode, function(_, name)
		if lib:IsInEditMode() and not fromDialog then
			for _, entry in ipairs(entries) do
				if entry.module.name == name and entry.settings then
					lib:RefreshFrameSettings(entry.frame)
				end
			end
		end
	end)
end

-- Runs what stores a value set in the Edit Mode dialog, marked as coming from
-- it.
local function fromTheDialog(action, ...)
	fromDialog = true
	local ok, problem = pcall(action, ...)
	fromDialog = false
	if not ok then
		error(problem, 0)
	end
end

local function store(name, key, value)
	fromTheDialog(Storage.Set, Storage, name, key, value)
end

-- A module setting as a LibEditMode setting object. Settings are per profile,
-- so the layout name that LibEditMode passes is not used. A header becomes a
-- divider with its title, or nothing where LibEditMode has no dividers.
local function toLibSetting(module, setting)
	local name = module.name
	if setting.kind == "header" then
		return lib.SettingType.Divider and { kind = lib.SettingType.Divider, name = setting.label } or nil
	elseif setting.pageOnly then
		-- On the options page only, to keep the dialog short.
		return nil
	end
	local function save(value)
		store(name, setting.key, value)
	end
	local object = {
		name = setting.label,
		desc = setting.tooltip,
		default = Storage:GetDefault(name, setting.key),
		get = function()
			return Storage:Get(name, setting.key)
		end,
		set = function(_, value)
			save(value)
		end,
	}
	if setting.kind == "checkbox" then
		object.kind = lib.SettingType.Checkbox
	elseif setting.kind == "slider" then
		object.kind = lib.SettingType.Slider
		object.minValue, object.maxValue, object.valueStep = setting.min, setting.max, setting.step
		object.set = function(_, value)
			save(Storage.OnStep(value, setting.min, setting.max, setting.step))
		end
		local format = setting.format
		if format then
			object.formatter = type(format) == "function" and format or function(value)
				return format:format(value)
			end
		end
	elseif setting.kind == "dropdown" and setting.generator then
		-- Its menu chooses and stores the value itself.
		object.kind = lib.SettingType.Dropdown
		object.generator = setting.generator
	elseif setting.kind == "dropdown" then
		object.kind = lib.SettingType.Dropdown
		-- Built when the menu opens, so it offers the choices of that moment.
		object.values = function()
			local values = {}
			for index, choice in ipairs(setting.offered and setting.offered() or setting.choices) do
				values[index] = { value = choice[1], text = choice[2] }
			end
			return values
		end
	else
		error(("%s.%s: unknown Edit Mode setting kind %s"):format(name, setting.key, tostring(setting.kind)))
	end
	return object
end

-- LibEditMode's own dialog, and the Reset To Default button in it. The library
-- offers no public way to either, so both are found through its internals, here
-- and nowhere else: an update of the library is what is likely to move them,
-- and the self-test report looks them up the same way.
local function dialogOf(library)
	local dialog = library and library.internal and library.internal.dialog
	return type(dialog) == "table" and dialog or nil
end

local function resetButtonOf(dialog)
	return dialog and dialog.Settings and dialog.Settings.ResetButton or nil
end

-- LibEditMode's dialog always has a Reset To Default button, which sets every
-- setting to the default it was given, and offers no option to leave it out.
-- For a frame whose settings reset otherwise it is hidden while the dialog
-- shows that frame, and shown again for the frames of other addons, which
-- share the dialog.
--
-- A frame with a window of its own never shows the dialog: it is hidden as
-- the library shows it. Hiding it deselects the library's frames (its OnHide),
-- so the frame is selected again and stays movable, to be dragged as usual;
-- the library deselects it when another frame or system is picked, or Edit
-- Mode closes. Its window opens from the frame's own click, and closes as
-- another frame or system is picked (see Register).
local function onDialogUpdate(dialog, selection)
	if selection and windows[selection.parent] then
		dialog:Hide()
		selection:ShowSelected(true)
		selection.parent:SetMovable(true)
		return
	end
	local reset = resetButtonOf(dialog)
	if reset and selection then
		local hide = noReset[selection.parent] == true
		reset:SetShown(not hide)
		if hide and dialog.Layout then
			dialog:Layout()
		end
	end
end

local function watchDialog()
	local dialog = dialogOf(lib)
	if dialog and type(dialog.Update) == "function" and hookedDialog ~= dialog then
		hookedDialog = dialog
		hooksecurefunc(dialog, "Update", onDialogUpdate)
	end
end

-- Registers a frame once, when the module creates it. Returns false on a
-- client without LibEditMode, where the frame stays where the module put it.
function EditMode.Register(module, frame, options)
	if not lib then
		lib = LibStub and LibStub("LibEditMode", true)
		if not lib then
			return false
		end
		setup()
	end
	local entry = {
		module = module,
		frame = frame,
		key = options.key or module.name,
		default = options.default,
		onEditMode = options.onEditMode,
		settings = options.settings,
	}
	entries[#entries + 1] = entry
	lib:AddFrame(frame, function(_, name, point, x, y)
		if not name then
			return
		end
		local layouts = positions()[entry.key] or {}
		positions()[entry.key] = layouts
		layouts[name] = { point = point, x = x, y = y }
	end, options.default, options.name or module.title)
	if options.settings then
		local objects = {}
		for _, setting in ipairs(options.settings) do
			objects[#objects + 1] = toLibSetting(module, setting)
		end
		lib:AddFrameSettings(frame, objects)
	end
	if options.buttons then
		lib:AddFrameSettingsButtons(frame, options.buttons)
	end
	if options.noReset then
		noReset[frame] = true
		watchDialog()
	end
	if options.window then
		windows[frame] = options.window
		watchDialog()
		-- The frame's selection, as the library keeps it: a press opens the window,
		-- also on a frame picked already.
		local selection = type(lib.frameSelections) == "table" and lib.frameSelections[frame]
		if selection and selection.HookScript then
			selection:HookScript("OnMouseDown", function()
				if not Compat.InCombat() then
					options.window()
				end
			end)
		end
		-- Unpicked, the selection is only highlighted: the library does so when
		-- another frame or a system of the game is picked, and also while it
		-- picks this one (more than once), so whether it is picked is read once
		-- that is over, on the next frame.
		if selection and options.closeWindow and type(selection.ShowHighlighted) == "function" then
			local pending = false
			hooksecurefunc(selection, "ShowHighlighted", function()
				if pending then
					return
				end
				pending = true
				Compat.After(0, function()
					pending = false
					if lib:IsInEditMode() and not selection.isSelected then
						options.closeWindow()
					end
				end)
			end)
		end
	end
	apply(entry)
	if lib:IsInEditMode() then
		preview(entry, true)
	end
	return true
end

-- Puts a registered frame where its saved position says, and shows its
-- settings again in an open Edit Mode dialog (after their choices changed), unless
-- the change comes from that dialog: rebuilding it would hide and recreate
-- the slider being dragged.
function EditMode.Refresh(frame)
	for _, entry in ipairs(entries) do
		if entry.frame == frame then
			apply(entry)
			if lib and lib:IsInEditMode() and entry.settings and not fromDialog then
				lib:RefreshFrameSettings(frame)
			end
		end
	end
end

-- Keeps where a registered frame stands now, after the player dragged it
-- outside Edit Mode, as its place in the Edit Mode layout in use: by its
-- centre, from the centre of its parent, in its own scale (as SetPoint takes
-- it). False while no layout is known or the frame has no centre yet.
function EditMode.SavePosition(frame)
	if not layoutName then
		return false
	end
	for _, entry in ipairs(entries) do
		if entry.frame == frame then
			local parent = frame:GetParent() or UIParent
			local centerX, centerY = frame:GetCenter()
			local width, height = parent:GetWidth(), parent:GetHeight()
			if not centerX or not width or not height then
				return false
			end
			local scale = frame:GetScale() or 1
			local x = (centerX * scale - width / 2) / scale
			local y = (centerY * scale - height / 2) / scale
			local layouts = positions()[entry.key] or {}
			positions()[entry.key] = layouts
			layouts[layoutName] = { point = "CENTER", x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
			apply(entry)
			return true
		end
	end
	return false
end

-- Puts a registered frame at a place (as SetPoint(point, x, y) takes it,
-- from its parent's same point) and keeps it as its place in the layout in
-- use; false while no layout is known.
function EditMode.SetPosition(frame, point, x, y)
	if not layoutName then
		return false
	end
	for _, entry in ipairs(entries) do
		if entry.frame == frame then
			local layouts = positions()[entry.key] or {}
			positions()[entry.key] = layouts
			layouts[layoutName] = { point = point, x = x, y = y }
			apply(entry)
			return true
		end
	end
	return false
end

-- Lets the player drag a registered frame with the mouse outside Edit Mode,
-- while allowed() says so (a look's "Move with the Mouse"), by handle (the
-- frame itself by default); where it is dropped is kept as in Edit Mode. In
-- Edit Mode the library moves it.
function EditMode.Draggable(frame, allowed, handle)
	handle = handle or frame
	frame:SetMovable(true)
	handle:EnableMouse(true)
	handle:RegisterForDrag("LeftButton")
	handle:SetScript("OnDragStart", function()
		if allowed() and not EditMode.IsActive() then
			frame.lootomanDragging = true
			frame:StartMoving()
		end
	end)
	handle:SetScript("OnDragStop", function()
		if frame.lootomanDragging then
			frame.lootomanDragging = nil
			frame:StopMovingOrSizing()
			EditMode.SavePosition(frame)
		end
	end)
end

-- Puts a registered frame back at its default place in the Edit Mode layout in
-- use, forgetting the place saved for that layout; false while no layout is
-- known.
function EditMode.ResetPosition(frame)
	if not layoutName then
		return false
	end
	for _, entry in ipairs(entries) do
		if entry.frame == frame then
			local layouts = positions()[entry.key]
			if layouts then
				layouts[layoutName] = nil
			end
			apply(entry)
			return true
		end
	end
	return false
end

function EditMode.PickWhenOpen(frame)
	if EditMode.IsActive() then
		pick(frame)
	else
		pendingPick = frame
	end
end

-- Whether the layout in use has a place saved for the frame other than its
-- default: whether the player moved it there.
function EditMode.HasPosition(frame)
	for _, entry in ipairs(entries) do
		if entry.frame == frame then
			local layouts = layoutName and positions()[entry.key]
			local position = layouts and layouts[layoutName]
			if not position then
				return false
			end
			local default = entry.default
			return not (default and position.point == default.point and math.abs(position.x - default.x) < 0.5
				and math.abs(position.y - default.y) < 0.5)
		end
	end
	return false
end

-- The Edit Mode layout in use, or nil before LibEditMode has said.
function EditMode.LayoutName()
	return layoutName
end

-- Whether Edit Mode is open.
function EditMode.IsActive()
	return lib ~= nil and lib:IsInEditMode()
end

-- What the self-test reports: LibEditMode's version as LibStub has it, and
-- whether its dialog's Reset To Default button was found. The button is
-- reached through the library's internals (no public way), so an update of
-- the library is the likely thing to break it.
ns.SelfTest.AddReport(function()
	local library, minor
	if LibStub then
		library, minor = LibStub("LibEditMode", true)
	end
	if not library then
		return "Edit Mode: LibEditMode not found"
	end
	local dialog = dialogOf(library)
	return ("Edit Mode: LibEditMode %s; dialog %s, reset button %s, hooked %s"):format(tostring(minor),
		dialog and "found" or "NOT found", resetButtonOf(dialog) and "found" or "NOT found", hookedDialog and "yes" or "no")
end)
