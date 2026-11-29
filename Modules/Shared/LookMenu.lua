local _, ns = ...
local Bus, L, NameMenu = ns.Bus, ns.L, ns.NameMenu

-- The menu of a kind's named looks (Core/LookStore.lua), like the profile
-- menu (NameMenu): every look as a radio that the profile then uses in a
-- setting, with Edit (its look window), Copy, Rename and Reset under its gear
-- and a delete button; + New look; Import and Share, which open the dialogs
-- of profile texts for its looks. Names are typed in the game's input dialog,
-- and what cannot be undone is confirmed.
--
--   local menu = ns.LookMenu.New({
--       store = <LookStore>, key = "look",   -- the setting the profile names its look in
--       collection = "looks",                -- its looks in profile texts
--       edit = function(name) end,           -- opens the look's window
--       editTooltip = …, resetText = … ("%s": the look), resetTooltip = …,
--   })
--   dropdown:SetupMenu(menu:Build())         -- the profile's look
--   dropdown:SetupMenu(menu:Generator(how))  -- how: isSelected, select, created
local LookMenu = {}
ns.LookMenu = LookMenu

local ERRORS = {
	empty = L["Enter a look name."],
	too_long = L["The look name is too long."],
	exists = L["A look with this name already exists."],
	missing = L["This look no longer exists."],
}

local function report(result, err)
	if not result then
		ns.Print(ERRORS[err] or tostring(err))
	end
	return result
end

local Menu = {}
Menu.__index = Menu

function LookMenu.New(options)
	return setmetatable({ options = options, store = options.store, key = options.key }, Menu)
end

function Menu:AskName(text, textArg, initial, callback)
	NameMenu.AskName(text, textArg, initial, ns.LookStore.MAX_NAME_LENGTH, callback)
end

-- The profile uses this look from now on.
function Menu:Use(name)
	return report(self.store:Use(name, self.key))
end

-- A new look, which the profile then uses; then, given, created(name).
function Menu:New(created)
	self:AskName(L["Name of the new look:"], nil, nil, function(name)
		local made = report(self.store:Create(name))
		if made then
			self:Use(made)
			if created then
				created(made)
			end
		end
	end)
end

function Menu:Copy(source, created)
	self:AskName(L["Name of the copy of “%s”:"], self.store:DisplayName(source), nil, function(name)
		local copied = report(self.store:Copy(source, name))
		if copied then
			self:Use(copied)
			if created then
				created(copied)
			end
		end
	end)
end

function Menu:Rename(name)
	self:AskName(L["New name of “%s”:"], name, name, function(newName)
		report(self.store:Rename(name, newName))
	end)
end

-- Every value back to its default, after a confirmation.
function Menu:Reset(name)
	NameMenu.Confirm(self.options.resetText, self.store:DisplayName(name), L["Reset"], function()
		report(self.store:Reset(name))
	end)
end

function Menu:Delete(name)
	NameMenu.Confirm(L["Delete look “%s”? Profiles that use it switch to the Default look."], name, L["Delete"], function()
		report(self.store:Delete(name))
	end)
end

-- Opens the look's window, whichever look the profile uses.
function Menu:Edit(name)
	self.options.edit(name)
end

function Menu:AddLook(root, name, how)
	local isDefault = name == ns.LookStore.DEFAULT
	local actions = {
		{ text = L["Edit"], tooltip = self.options.editTooltip, run = function()
			self:Edit(name)
		end },
		{ text = L["Copy"], tooltip = L["Creates a copy of this look, and this profile uses it."], run = function()
			self:Copy(name, how.created)
		end },
	}
	if not isDefault then
		actions[#actions + 1] = { text = L["Rename"], tooltip = L["Renames this look in every profile that uses it."], run = function()
			self:Rename(name)
		end }
	end
	actions[#actions + 1] = { text = L["Reset"], tooltip = self.options.resetTooltip, run = function()
		self:Reset(name)
	end }
	NameMenu.AddName(root, {
		text = self.store:DisplayName(name),
		data = name,
		isSelected = function()
			return how.isSelected(name)
		end,
		select = function()
			how.select(name)
		end,
		actions = actions,
		gearTooltip = isDefault and L["Edit, copy or reset"] or L["Edit, copy, rename or reset"],
		deleteTooltip = L["Delete look"],
		delete = not isDefault and function()
			self:Delete(name)
		end or nil,
	})
end

-- A menu for a dropdown's SetupMenu: the looks, + New look, Import, Share.
-- how: isSelected(name) and select(name) for the looks' radios, and
-- created(name) after a new look or a copy, which the profile then uses.
function Menu:Generator(how)
	local collection = self.options.collection
	return function(_, root)
		NameMenu.OneColumn(root)
		for _, name in ipairs(self.store:List()) do
			self:AddLook(root, name, how)
		end
		root:CreateDivider()
		NameMenu.AddNew(root, L["New look"], L["Starts a look with every option at its default, and this profile uses it."], function()
			self:New(how.created)
		end)
		NameMenu.AddShareEntries(root, function()
			Bus:Send("OpenImportDialog", collection)
		end, function()
			Bus:Send("OpenShareDialog", collection)
		end, L["Makes a text of your looks to copy and give to another character or player."])
	end
end

-- A row of the options page: the look the profile uses, with the menu, and
-- Edit beside it, which opens that look's window; greyed while enabledWhen()
-- says no. Returns the dropdown and the button.
function Menu:AddRow(page, indent, label, tooltip, enabledWhen)
	local row = page:NewRow()
	local dropdown = page:NewDropdown(row)
	dropdown:SetupMenu(self:Build())
	page:AddRow(label, dropdown, { indent = indent, height = 30, tooltip = tooltip })
	local edit = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
	edit:SetSize(90, 22)
	edit:SetPoint("LEFT", dropdown, "RIGHT", 8, 0)
	edit:SetText(L["Edit"])
	edit:SetScript("OnClick", function()
		self:Edit(nil)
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

-- The options page's menu: the radios choose the look the profile uses.
function Menu:Build()
	return self:Generator({
		isSelected = function(name)
			return self.store:Current(self.key) == name
		end,
		select = function(name)
			self:Use(name)
		end,
	})
end
