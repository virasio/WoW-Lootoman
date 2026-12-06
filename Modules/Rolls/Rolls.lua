local _, ns = ...
local Compat, L = ns.Compat, ns.L

-- The loot rolls: the model of the rolls and the loot history (Model.lua,
-- with the chat as a fallback, Chat.lua), and, while Keep the Roll History is
-- on, every drop seen in a group in the history by group (History.lua,
-- Groups.lua). A roll is shown one of two ways (Roll In): in the game's roll
-- frames, which keep working as they do (the module only hooks their showing
-- and hiding, and the player's choice), with a panel at the side of each
-- while Show Who Rolled What is on (Panel.lua), moved in Edit Mode while its
-- own module is on (RollFrames), and the Loot Rolls window after the choice
-- while its option is on; or in the Loot Rolls window, the game's frames kept
-- away (LiveWindow.lua). No switch: the module runs while any of its options
-- is on.
local function rollsWanted()
	local Storage = ns.Storage
	for _, key in ipairs({ "history", "panels", "liveWindow", "ninja" }) do
		if Storage:Get("Rolls", key) == true then
			return true
		end
	end
	return Storage:Get("Rolls", "rollIn") == "window" or Storage:Get("RollFrames", "enabled") == true
end

local function gameFrames()
	return ns.Storage:Get("Rolls", "rollIn") ~= "window"
end

local Rolls = ns.Modules:Register({
	name = "Rolls",
	title = L["Loot rolls"],
	heading = L["Loot Rolls"],
	switchLabel = false,
	wanted = rollsWanted,
	wantedBy = { "history", "panels", "liveWindow", "ninja", "rollIn" },
	defaults = {
		-- Never off: what runs is up to the options below (rollsWanted).
		enabled = true,
		-- How a roll is shown: in the game's roll frames, or in the Loot Rolls
		-- window with the game's frames kept away.
		rollIn = "game",
		-- Every drop in the group kept in the roll history.
		history = true,
		-- The panels beside the game's roll frames.
		panels = true,
		-- Ninja detection, off until the player turns it on, and its checks.
		ninja = false,
		checkArmor = true,
		checkWeapons = true,
		checkStats = true,
		checkEverything = true,
		checkBoE = true,
		checkLastTime = true,
		strictness = "normal",
		minQuality = 2,
		spareFriends = true,
		summary = true,
		-- With the game's frames, the Loot Rolls window after the player's
		-- choice, where the game does not open its own loot history window.
		liveWindow = true,
		-- The looks the Loot Rolls window and the Roll Panel draw with (Looks.lua).
		windowLook = "Default",
		panelLook = "Default",
		-- The roll history's filters.
		historyMinQuality = 2,
		historyMarkedOnly = false,
	},
	-- How a roll is shown, and with the game's frames their three options;
	-- while no addon gives advice on whether to need, where to get one (Forever
	-- Leveling BiS on its client, else Pawn); keeping the history, with the
	-- Roll History button at the right end of its row; the detection with the
	-- Ninja Rules button beside it. The demo is a debug command's, not the
	-- player's.
	mainSettings = {
		{ kind = "choice", key = "rollIn", label = L["Roll In"],
			tooltip = L["Where you roll: the game's roll frames, with what Lootoman adds to them, or the Loot Rolls window with its own buttons, the game's frames hidden. Going back to the game's frames needs a reload."],
			choices = { { "game", L["The Game's Roll Frames"] }, { "window", L["The Loot Rolls Window"] } } },
		{ kind = "module", name = "RollFrames", level = 2, enabledWhen = gameFrames },
		{ kind = "checkbox", key = "panels", label = L["Show Who Rolled What"], level = 2,
			tooltip = L["Who chose what and rolled what, in class colours, as it happens."],
			note = L["A panel beside the game's roll frame: who chose what and what they rolled."],
			enabledWhen = gameFrames },
		{ kind = "checkbox", key = "liveWindow", label = L["Open the Loot Rolls Window After Your Choice"], level = 2,
			tooltip = L["Once you have chosen on a roll, a window shows it with the group's other rolls as they go, and keeps every item rolled on until you close it; not where the game opens its own loot history window."],
			note = L["It opens once you have chosen; closing it clears its list."],
			enabledWhen = gameFrames },
		-- The looks the panel and the window draw with, each with Edit.
		{ kind = "custom", build = function(page, indent)
			page.panelLook = ns.Rolls.LookWindow.AddRow(page, indent, "panelLook", L["Roll Panel Look"],
				L["The look of the panel beside the game's roll frame, and of the game's frame while it is moved: its box, its side, its texts."],
				gameFrames)
		end },
		{ kind = "custom", build = function(page, indent)
			page.windowLook = ns.Rolls.LookWindow.AddRow(page, indent, "windowLook", L["Loot Rolls Window Look"],
				L["The look of the Loot Rolls window: its background and border, its scale, its rows, its timer and its texts."],
				function()
					return not gameFrames() or ns.Storage:Get("Rolls", "liveWindow") == true
				end)
		end },
		{ kind = "suggestion",
			text = function()
				return L["Advice on whether to need comes with %s, which is not installed."]:format(ns.Rolls.NeedAdvice.Suggested().NAME)
			end,
			button = ns.Data.levelingBiS and L["Copy the Forever Leveling BiS Address"] or L["Copy the Pawn Address"],
			tooltip = L["The game cannot open a browser: copy the address and open it in yours."],
			-- Asked at each layout of the page: one installed makes it go.
			visible = function()
				return ns.Rolls.NeedAdvice.Missing()
			end,
			click = function()
				local addon = ns.Rolls.NeedAdvice.Suggested()
				ns.SettingsPanel.CopyText(addon.NAME, L["Copy the address (Ctrl+C, or Cmd+C on a Mac) and open it in your browser."], addon.ADDRESS)
			end },
		{ kind = "custom", build = function(page, indent)
			local check = page:AddCheckbox("Rolls", "history", L["Keep the Roll History"],
				L["Every roll in your group goes into the roll history: who chose what, who won and with which button."], indent, nil, nil, nil,
				L["Every roll in your group goes into the roll history."])
			local row = check:GetParent()
			local button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
			button:SetSize(120, 22)
			-- At the right end of the row, beside the checkbox's line.
			button:SetPoint("RIGHT", row, "TOPRIGHT", -5, -ns.SettingsPanel.CHECKBOX_HEIGHT / 2)
			button:SetFrameLevel(check:GetFrameLevel() + 2)
			button:SetText(L["Roll History"])
			button:SetScript("OnClick", function()
				ns.Rolls.HistoryWindow.Open()
			end)
			button:SetScript("OnEnter", function(owner)
				GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
				GameTooltip_SetTitle(GameTooltip, L["Roll History"])
				GameTooltip_AddNormalLine(GameTooltip, L["Opens the rolls kept in your groups: who chose what, who won and with which button."])
				GameTooltip:Show()
			end)
			button:SetScript("OnLeave", function()
				GameTooltip:Hide()
			end)
			page:OnRefresh(function()
				button:SetEnabled(ns.Storage:Get("Rolls", "history") == true)
			end)
			page.rollHistory = button
		end },
		{ kind = "custom", build = function(page, indent)
			local check = page:AddCheckbox("Rolls", "ninja", L["Detect Ninja Looters (Beta)"],
				L["Marks needs that look like ninja looting beside the game's roll frames and in the Loot Rolls window, with the reasons in their tooltips."],
				indent)
			local row = check:GetParent()
			local button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
			button:SetSize(120, 22)
			-- Right after the label, whatever its length.
			button:SetPoint("LEFT", check.label, "RIGHT", 12, 0)
			-- Above the checkbox's hit area, which spans the row.
			button:SetFrameLevel(check:GetFrameLevel() + 2)
			button:SetText(L["Edit Rules"])
			button:SetScript("OnClick", function()
				ns.Rolls.NinjaRules.Open()
			end)
			-- Greyed while the detection is off.
			page:OnRefresh(function()
				button:SetEnabled(ns.Storage:Get("Rolls", "ninja") == true)
			end)
			page.ninjaRules = button
			-- Without the history it judges less: a grey line under it says so.
			page.historyWarning = page:AddNote(
				L["Without the roll history, only the item's stats and type are judged; with it, also what a player needed in the group and last time."],
				{ indent = indent, visible = function()
					return ns.Storage:Get("Rolls", "history") ~= true
				end })
		end },
	},
	-- What profile texts may hold for the choices of the Ninja Rules window.
	settings = function()
		return {
			{ kind = "choice", key = "rollIn", choices = { { "game" }, { "window" } } },
			{ kind = "choice", key = "strictness", choices = { { "lenient" }, { "normal" }, { "strict" } } },
			{ kind = "choice", key = "minQuality", choices = { { 2 }, { 3 }, { 4 } } },
			{ kind = "choice", key = "historyMinQuality", choices = { { 2 }, { 3 }, { 4 } } },
		}
	end,
})

local Model, Chat, Groups, History, Panel = ns.Rolls.Model, ns.Rolls.Chat, ns.Rolls.Groups, ns.Rolls.History, ns.Rolls.Panel
ns.Rolls.Module = Rolls

-- In profile texts (Share): the looks the Roll Panel and the Loot Rolls
-- window use, under the loot rolls' settings, and the player's roll looks.
ns.Rolls.Looks.store:SharePart("panelLook", L["Use look “%s” for the Roll Panel"])
ns.Rolls.Looks.store:SharePart("windowLook", L["Use look “%s” for the Loot Rolls window"])

-- Texts of 0.5 to 0.7 (format 2) held the loot rolls' switch and the Loot
-- Rolls window's opacity and border in their settings: they read as 1.0
-- keeps them, as saved data did (Migrations.RollsFrom, RollLookFrom), the
-- window's look a roll look Default of the text.
ns.Share.RegisterUpgrade(2, function(data)
	local sections = type(data.sections) == "table" and data.sections or {}
	local values = type(sections["module:Rolls"]) == "table" and sections["module:Rolls"] or nil
	if not values then
		return
	end
	local frames = type(sections["module:RollFrames"]) == "table" and sections["module:RollFrames"] or nil
	local modules = { Rolls = values, RollFrames = frames }
	ns.Migrations.RollsFrom(modules)
	local made = {}
	ns.Migrations.RollLookFrom(made, ns.LookStore.DEFAULT, modules)
	values = modules.Rolls or {}
	if values.windowLook then
		sections["windowLook:Rolls"] = { look = values.windowLook }
		values.windowLook = nil
	end
	sections["module:Rolls"] = values
	-- The game's roll frames only where the text had their settings.
	if frames then
		sections["module:RollFrames"] = modules.RollFrames or {}
	end
	if made.sections and made.sections.rollLooks then
		data.collections = type(data.collections) == "table" and data.collections or {}
		data.collections.rollLooks = made.sections.rollLooks
	end
end)


-- Whether the module works now: on, or starting (the registry calls it
-- active only once OnEnable is over).
local function on()
	return Rolls.active or Rolls.starting == true
end

-- One panel per game roll frame, by the frame.
local panels = {}
local hooked = {}
local chosenHooked = false

-- The view of a roll as its panel draws it; the marks (Marks.lua) add to it.
function Rolls.View(rollID)
	local view = Model.View(rollID)
	if view and ns.Rolls.Marks then
		ns.Rolls.Marks.Add(view)
	end
	return view
end

-- Draws a panel under xpcall: one that fails hides for its roll, the error
-- goes to the journal, and the game's frame is untouched, so rolling works.
local function draw(panel, frame, rollID)
	local ok = xpcall(function()
		Panel.Show(panel, frame, Rolls.View(rollID), nil, ns.Rolls.Looks.Panel())
	end, Compat.ReportError)
	if not ok then
		panel.frame:Hide()
	end
end

-- The game's roll frames kept away (below), for the panels.
local framesAway = false

-- Whether the panels beside the game's roll frames show: their option, and
-- the frames not kept away.
local function panelsShown()
	return ns.Storage:Get("Rolls", "panels") == true and not framesAway and gameFrames()
end

local function show(frame)
	local panel = panels[frame]
	local rollID = frame.rollID
	if not on() or not panel or rollID == nil then
		return
	end
	Model.AddRoll(rollID)
	if not panelsShown() then
		Panel.Hide(panel)
		return
	end
	panel.rollID = rollID
	draw(panel, frame, rollID)
end

local function hide(frame)
	local panel = panels[frame]
	if panel then
		Panel.Hide(panel)
	end
end

-- Redraws the panel of a roll, wherever it is.
function Rolls.Redraw(rollID)
	for frame, panel in pairs(panels) do
		if panel.rollID == rollID and panel.anchor == frame then
			if Model.Roll(rollID) and panelsShown() then
				draw(panel, frame, rollID)
			else
				Panel.Hide(panel)
			end
		end
	end
end

function Rolls.RedrawAll()
	for frame, panel in pairs(panels) do
		if panel.rollID and panel.anchor == frame then
			Rolls.Redraw(panel.rollID)
		end
	end
	ns.Rolls.LiveWindow.Redraw()
	ns.Rolls.HistoryWindow.Changed()
end

-- Shows the panels of the game's roll frames on the screen, or hides them
-- all, as the option now says.
local function refreshPanels()
	for frame, panel in pairs(panels) do
		if panelsShown() and frame:IsShown() then
			show(frame)
		else
			Panel.Hide(panel)
		end
	end
end

-- The game's roll frames kept away while the rolls are in the Loot Rolls
-- window (Roll In): each roll comes into the window instead. Done
-- once a session, as the options turn on or the module starts with them on;
-- a client that routes its roll frames otherwise keeps them, with a line
-- saying so. Only a reload brings them back, which a dialog offers when Roll
-- In goes back to the game's frames.
function Rolls.GameFramesAway()
	return framesAway
end

-- Whether the options keep the game's roll frames away: the rolls are in the
-- Loot Rolls window.
function Rolls.HidesGameFrames()
	return not gameFrames()
end

-- Whether drops are kept in the roll history.
function Rolls.KeepsHistory()
	return ns.Storage:Get("Rolls", "history") == true
end

-- Whether the game's roll frames are hidden, or will be: kept away now, or
-- the options say so.
function Rolls.FramesHidden()
	return framesAway or Rolls.HidesGameFrames()
end

local function keepFramesAway()
	if framesAway or not Rolls.HidesGameFrames() then
		return
	end
	if Compat.KeepGameRollFramesAway() then
		framesAway = true
		refreshPanels()
	else
		ns.Print(L["This client shows its roll frames in a way Lootoman cannot hold back, so they stay."])
	end
end

-- Asked once for one change: going back to the game's frames may also stop
-- the module at the same moment, which would ask again.
local askedAt
local function askReload()
	local now = Compat.GetTime()
	if askedAt and now - askedAt < 1 then
		return
	end
	askedAt = now
	ns.NameMenu.Confirm(L["The game's roll frames come back after a reload. Reload now?"], nil, L["Reload"], function()
		Compat.ReloadUI()
	end)
end

-- An item's stats are asked for: once an item comes in, the marks are
-- judged again; the module listens only while it waits.
local waiting = false
function Rolls.WaitForItem()
	if waiting or not on() then
		return
	end
	waiting = true
	Rolls:OnEvent("ITEM_DATA_LOAD_RESULT", function()
		waiting = false
		ns.Bus:OffEvent("ITEM_DATA_LOAD_RESULT", Rolls)
		Rolls.RedrawAll()
	end)
end

-- The right click on a marked name or square, and leaving a group: the
-- exceptions (SuspiciousNeeds.lua).
function Rolls.OnRightClick(owner, player, view)
	ns.Rolls.SuspiciousNeeds.Menu(owner, player, view)
end

function Rolls.OnGroupLeft(group)
	ns.Rolls.SuspiciousNeeds.GroupLeft(group)
end

-- The panel of a game roll frame (for tests and the demo's place).
function Rolls.PanelOf(frame)
	return panels[frame]
end

Model.Subscribe(function(kind, value)
	if not on() then
		return
	end
	if kind == "roll" then
		Rolls.Redraw(value)
	elseif kind == "drop" then
		if Rolls.KeepsHistory() and Groups.Current() then
			History.Record(value)
			ns.Rolls.HistoryWindow.ChangedSoon()
		end
	elseif kind == "drops" then
		-- A refresh of the whole loot history: each panel and drop, then
		-- each window once.
		for _, rollID in ipairs(value.rolls) do
			Rolls.Redraw(rollID)
		end
		if Rolls.KeepsHistory() and Groups.Current() then
			for _, drop in ipairs(value.drops) do
				History.Record(drop)
			end
			ns.Rolls.HistoryWindow.ChangedSoon()
		end
	end
	ns.Rolls.LiveWindow.OnModel(kind, value)
end)

local function hookFrames()
	for _, frame in ipairs(Compat.GetGameRollFrames()) do
		if not panels[frame] then
			panels[frame] = Panel.New()
			panels[frame].onRightClick = function(...)
				if Rolls.OnRightClick then
					Rolls.OnRightClick(...)
				end
			end
		end
		if not hooked[frame] then
			hooked[frame] = true
			frame:HookScript("OnShow", show)
			frame:HookScript("OnHide", hide)
		end
	end
end

function Rolls:OnEnable()
	Rolls.starting = true
	hookFrames()
	ns.Rolls.LiveWindow.Build()
	-- In Edit Mode, the roll frames' look-alikes get panels of made-up choices.
	self:On("RollFramesPreview", function(_, active, frames, strata, level)
		if active and panelsShown() then
			ns.Rolls.Demo.Preview(frames, strata, level)
		else
			ns.Rolls.Demo.EndPreview()
		end
	end)
	if not chosenHooked then
		chosenHooked = true
		Compat.OnRollChosen(function(rollID, rollType)
			if Rolls.active then
				Model.Chose(rollID, rollType)
				ns.Rolls.LiveWindow.Chose(rollID)
			end
		end)
	end
	-- New rules or checks mean new marks.
	self:On("NeedRulesChanged", function()
		ns.Rolls.Marks.Invalidate()
		Rolls.RedrawAll()
	end)
	self:On("SettingChanged", function(_, module, key, value)
		if module == Rolls.name then
			if key == "rollIn" then
				if value == "window" then
					keepFramesAway()
				elseif framesAway then
					askReload()
				end
				refreshPanels()
			elseif key == "panels" then
				refreshPanels()
			elseif key == "history" and value then
				Groups.Login()
			elseif key == "windowLook" or key == "panelLook" then
				ns.Rolls.Looks.Changed()
			end
			ns.Rolls.Marks.Invalidate()
			Rolls.RedrawAll()
		end
	end)
	keepFramesAway()
	self:OnEvent("START_LOOT_ROLL", function(_, rollID, rollTime)
		Model.AddRoll(rollID, rollTime)
		ns.Rolls.LiveWindow.Started(rollID)
		Compat.After(Chat.WAIT, function()
			if Rolls.active then
				Chat.Use(rollID)
			end
		end)
	end)
	self:OnEvent("CANCEL_LOOT_ROLL", function(_, rollID)
		Model.RemoveRoll(rollID)
	end)
	self:OnEvent("CANCEL_ALL_LOOT_ROLLS", function()
		for _, roll in ipairs(Model.Rolls()) do
			Model.RemoveRoll(roll.rollID)
		end
	end)
	self:OnEvent("LOOT_HISTORY_UPDATE_DROP", function(_, encounterID, listID)
		Model.UpdateDrop(encounterID, listID)
	end)
	self:OnEvent("LOOT_HISTORY_UPDATE_ENCOUNTER", function()
		Model.RefreshDrops()
	end)
	self:OnEvent("LOOT_HISTORY_CLEAR_HISTORY", function()
		Model.ClearDrops()
	end)
	self:OnEvent("CHAT_MSG_LOOT", function(_, text)
		Chat.Hear(text)
	end)
	-- A group is kept only with the history.
	self:OnEvent("GROUP_JOINED", function(_, category, partyGUID)
		if Rolls.KeepsHistory() then
			Groups.Joined(category, partyGUID)
		end
	end)
	self:OnEvent("GROUP_LEFT", function(_, category, partyGUID)
		local left = History.Open()
		Groups.Left(category, partyGUID)
		if left and left.ended and Rolls.OnGroupLeft then
			Rolls.OnGroupLeft(left)
		end
	end)
	if Rolls.KeepsHistory() then
		Groups.Login()
	end
	Model.RefreshDrops()
	-- Rolls open before a /reload: the game shows their frames again.
	for _, rollID in ipairs(Compat.GetActiveRolls()) do
		Model.AddRoll(rollID)
		ns.Rolls.LiveWindow.Started(rollID)
	end
	for frame in pairs(panels) do
		if frame:IsShown() then
			show(frame)
		end
	end
	Rolls.starting = false
end

function Rolls:OnDisable()
	Rolls.starting = false
	-- With the game's frames kept away, the rolls would have nowhere to go.
	if framesAway then
		askReload()
	end
	waiting = false
	ns.Rolls.Demo.EndPreview()
	-- The played demo, in the repository's version only.
	if ns.Rolls.Demo.Stop then
		ns.Rolls.Demo.Stop()
	end
	ns.Rolls.LiveWindow.Hide()
	ns.Rolls.HistoryWindow.Hide()
	for _, panel in pairs(panels) do
		Panel.Hide(panel)
	end
	Model.Clear()
	Chat.Reset()
end
