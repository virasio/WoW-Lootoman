local _, ns = ...
local L = ns.L

-- The menu of feed looks (Looks.lua), a menu of named looks of its own kind
-- (Modules/Shared/LookMenu.lua): Edit opens the feed look's window
-- (LookWindow.lua), and a reset starts the row design afresh too. The options
-- page shows it; the look window's dropdown is the same menu (Generator),
-- its radios choosing the look the window edits.
--
--   dropdown:SetupMenu(LookMenu.Build)
ns.Feed = ns.Feed or {}
local LookMenu = {}
ns.Feed.LookMenu = LookMenu

local menu = ns.LookMenu.New({
	store = ns.Feed.Looks.store,
	key = "look",
	collection = "looks",
	edit = function(name)
		ns.Feed.LookWindow.Open(name)
	end,
	editTooltip = L["Opens the window of this look, to change its options and its row design."],
	resetText = L["Return look “%s” to the defaults? Its row design starts afresh."],
	resetTooltip = L["Returns every option of this look to its default and starts its row design afresh."],
})
LookMenu.menu = menu

-- The profile uses this look from now on.
function LookMenu.Use(name)
	return menu:Use(name)
end

-- A new look, which the profile then uses; then, given, created(name).
function LookMenu.New(created)
	menu:New(created)
end

function LookMenu.Copy(source, created)
	menu:Copy(source, created)
end

function LookMenu.Rename(name)
	menu:Rename(name)
end

function LookMenu.Reset(name)
	menu:Reset(name)
end

function LookMenu.Delete(name)
	menu:Delete(name)
end

function LookMenu.Edit(name)
	menu:Edit(name)
end

-- A menu for a dropdown's SetupMenu (Menu:Generator).
function LookMenu.Generator(how)
	return menu:Generator(how)
end

-- The options page's menu: the radios choose the look the profile uses.
LookMenu.Build = menu:Build()
