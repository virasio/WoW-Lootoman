local _, ns = ...

-- The highlight look window: a look window (Modules/Shared/LookWindow.lua)
-- for the highlights' looks (Looks.lua). Its tabs: Sparkles (the stars'
-- intensity and colour, what shows above the object and its opacity) and
-- Icon and Name (the icon's size and height, the name's place beside it and
-- its text, the plate under both). Its sample, drawn by the highlights' own
-- code in the look: still stars in the look's colour and brightness around a
-- made-up herb, and its label laid out as over a real one.
--
-- Only WoW Forever has the highlights (Highlights.lua).
if not (ns.Data and ns.Data.highlights) then
	return
end

local L = ns.L
ns.Highlights = ns.Highlights or {}
local HighlightLookWindow = {}
ns.Highlights.LookWindow = HighlightLookWindow
local HighlightLooks, Sparkles = ns.Highlights.Looks, ns.Highlights.Sparkles

HighlightLookWindow.NAME = "LootomanHighlightLookWindow"
-- The sample's object: a herb, with the game's cursor for gathering it.
HighlightLookWindow.ICON = [[Interface\Cursor\GatherHerbs]]
-- The sample's stars, standing still: where each is from the centre, its
-- size and its brightness.
HighlightLookWindow.STARS = {
	{ -16, 6, 18, 0.9 }, { 14, 12, 14, 0.7 }, { 2, -10, 20, 1 },
	{ -20, -14, 12, 0.5 }, { 22, -6, 16, 0.8 }, { -4, 20, 10, 0.6 },
}

local shell

HighlightLookWindow.menu = ns.LookMenu.New({
	store = HighlightLooks.store,
	key = "look",
	collection = "highlightLooks",
	edit = function(name)
		HighlightLookWindow.Open(name)
	end,
	editTooltip = L["Opens the window of this look, to change how the highlights look."],
	resetText = L["Return look “%s” to the defaults?"],
	resetTooltip = L["Returns every option of this look to its default."],
})

-- Each tab's parts, with their headings.
local TABS = {
	{ title = L["Sparkles"], parts = { { "sparkles", L["Sparkles"] }, { "label", L["Above the Object"] } } },
	{ title = L["Icon and Name"], parts = { { "icon", L["Icon"] }, { "name", L["Name"] }, { "text", L["Text"] },
		{ "plate", L["Background and Border"] } } },
}
-- The labels, choices and formats of the highlights' own parts.
local OPTIONS = {
	sparkles = {
		labels = { intensity = L["Intensity"], color = L["Sparkle Color"] },
		formats = { intensity = L["%d %%"] },
		steps = { intensity = 10 },
		sub = { color = false },
	},
	label = {
		labels = { show = L["What Shows"], opacity = L["Opacity"] },
		choiceNames = { show = { none = L["Nothing"], icon = L["Icon"], name = L["Icon and name"] } },
		formats = { opacity = L["%d %%"] },
		steps = { opacity = 10 },
	},
	icon = { labels = { size = L["Icon Size"], height = L["Height Above the Sparkles"] } },
	name = {
		labels = { place = L["Place"], gap = L["Gap"] },
		choiceNames = { place = { below = L["Under the Icon"], above = L["Above the Icon"], left = L["Left of the Icon"],
			right = L["Right of the Icon"] } },
	},
}
-- What each part needs to show to do anything: the icon and the plate
-- something above the object, the name and its text the name.
local NEEDS = { icon = "any", plate = "any", name = "name", text = "name" }

local window
local controls = {}
local updating = false

local function edited()
	return shell.edited
end

local PARTS = {
	specs = HighlightLooks.SPECS,
	options = OPTIONS,
	get = function(path, key)
		return HighlightLooks.Value(edited(), path, key)
	end,
	set = function(path, key, value)
		HighlightLooks.Set(edited(), path, key, value)
	end,
	updating = function()
		return updating
	end,
	part = function(path)
		return HighlightLooks.Get(edited())[path]
	end,
	enabled = function(path, setting)
		local show = HighlightLooks.Get(edited()).label.show
		local need = NEEDS[path] or (path == "label" and setting.key == "opacity" and "any")
		if need == "any" then
			return show ~= "none"
		elseif need == "name" then
			return show == "name"
		end
		return true
	end,
}

-- The sample: still stars around the centre of the stage, and the label over
-- them with the herb's icon and name.
local function buildSamples(win)
	window = win.frame
	HighlightLookWindow.window = window
	local sample = CreateFrame("Frame", nil, window.stage)
	sample:SetSize(Sparkles.SIZE, Sparkles.SIZE)
	sample:SetPoint("CENTER", window.stage, "CENTER", 0, -20)
	sample.stars = {}
	for index, star in ipairs(HighlightLookWindow.STARS) do
		local texture = sample:CreateTexture(nil, "ARTWORK")
		texture:SetTexture(Sparkles.STAR)
		texture:SetBlendMode("ADD")
		texture:SetSize(star[3], star[3])
		texture:SetPoint("CENTER", sample, "CENTER", star[1], star[2])
		texture:SetAlpha(star[4])
		sample.stars[index] = texture
	end
	local label = Sparkles.CreateLabel(sample)
	label.icon:SetTexture(HighlightLookWindow.ICON)
	label.name:SetText(L["Peacebloom"])
	window.sample = sample
end

-- The sample and the controls, in the edited look.
local function refresh()
	local look = HighlightLooks.Get(edited())
	local sample = window.sample
	local r, g, b = ns.Text.RGB(look.sparkles.color)
	for _, star in ipairs(sample.stars) do
		star:SetVertexColor(r, g, b)
	end
	sample:SetAlpha(look.sparkles.intensity / 100)
	local show = look.label.show
	Sparkles.Layout(sample.label, look, show ~= "none", show == "name")
	sample.label:SetShown(show ~= "none")
	updating = true
	for _, control in ipairs(controls) do
		control.update()
	end
	updating = false
end

local function tab(index)
	return { title = TABS[index].title, build = function(panel)
		ns.LookWindow.PartsTab(panel, TABS[index].parts, PARTS, controls)
	end }
end

shell = ns.LookWindow.New({
	name = HighlightLookWindow.NAME,
	store = HighlightLooks.store,
	key = "look",
	title = function(display)
		return L["Highlight Look: %s"]:format(display)
	end,
	menu = function(callbacks)
		return HighlightLookWindow.menu:Generator(callbacks)
	end,
	use = function(name)
		HighlightLooks.store:Use(name, "look")
	end,
	tabs = { tab(1), tab(2) },
	buildSamples = buildSamples,
	refresh = refresh,
	hint = L["In the game the stars twinkle, and the name is the object's own."],
})
HighlightLookWindow.shell = shell

-- Opens the window on a look (the profile's, without one).
function HighlightLookWindow.Open(name)
	return shell:Open(name)
end

function HighlightLookWindow.IsShown()
	return shell:IsShown()
end

-- A control of the window, by its part's path and its key (for tests).
function HighlightLookWindow.Control(path, key)
	for _, control in ipairs(controls) do
		if control.path == path and control.setting.key == key then
			return control
		end
	end
end
