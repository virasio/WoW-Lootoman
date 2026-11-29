local _, ns = ...
local L, LookParts = ns.L, ns.LookParts

-- The highlights' looks: named, shared by every profile, kept by the store
-- of named looks (Core/LookStore.lua, kind "highlights"); each profile names
-- the one it uses (the setting "look"). A look:
--
--   { sparkles = { color, intensity },   -- the stars
--     label = { show, opacity },         -- above the object: nothing, the
--                                        -- icon, or the icon and the name
--     icon = { size, height },           -- its size, its height above the stars
--     name = { place, gap },             -- beside the icon: under, above, left, right
--     text = { … },                      -- the name's text (Core/LookParts.lua)
--     plate = { … } }                    -- a box under the icon and the name
--
-- Each part keeps only the values that differ from its defaults, which draw
-- the highlights as 0.7 did. Only WoW Forever has the highlights
-- (Highlights.lua): on retail there are no highlights' looks.
if not (ns.Data and ns.Data.highlights) then
	return
end

ns.Highlights = ns.Highlights or {}
local HighlightLooks = {}
ns.Highlights.Looks = HighlightLooks

local function ownSpec(kind, order, fields)
	local spec = { kind = kind, fields = {}, order = order }
	for key, field in pairs(fields) do
		field.offered = true
		spec.fields[key] = field
	end
	return spec
end

HighlightLooks.SPECS = {
	sparkles = ownSpec("sparkles", { "intensity", "color" }, {
		color = { color = true, default = "ffd100" },
		intensity = { range = { 10, 100 }, default = 100 },
	}),
	label = ownSpec("label", { "show", "opacity" }, {
		show = { choices = { "none", "icon", "name" }, default = "name" },
		opacity = { range = { 10, 100 }, default = 100 },
	}),
	icon = ownSpec("labelIcon", { "size", "height" }, {
		size = { range = { 12, 48 }, default = 24 },
		height = { range = { -40, 40 }, default = 0 },
	}),
	name = ownSpec("labelName", { "place", "gap" }, {
		place = { choices = { "below", "above", "left", "right" }, default = "below" },
		gap = { range = { 0, 20 }, default = 4 },
	}),
	-- The name always in its own colour (white by default), in the game's
	-- normal font for the client's alphabet.
	text = LookParts.Spec("text", { only = { "size", "color", "style", "plate", "plateColor", "plateOpacity" },
		defaults = { size = 12, colorMode = "own", style = "outline" }, ranges = { size = { 8, 24 } } }),
	plate = LookParts.Spec("box", { choices = { border = { "none", "game", "line" } }, defaults = { fill = "none", opacity = 60 } }),
}
HighlightLooks.PATHS = { "sparkles", "label", "icon", "name", "text", "plate" }

-- A look as it is drawn: every part's every key.
function HighlightLooks.Resolve(look)
	local resolved = {}
	for _, path in ipairs(HighlightLooks.PATHS) do
		resolved[path] = LookParts.Merge(HighlightLooks.SPECS[path], type(look) == "table" and look[path] or nil)
	end
	return resolved
end

-- A look from a profile text, or a saved one, as it may be kept.
function HighlightLooks.Clean(data)
	local look = {}
	for _, path in ipairs(HighlightLooks.PATHS) do
		look[path] = LookParts.Clean(HighlightLooks.SPECS[path], type(data) == "table" and data[path] or nil)
	end
	return look
end

local resolved = {}

local store = ns.LookStore.Register({
	kind = "highlights",
	section = "highlightLooks",
	module = "Highlights",
	settings = { "look" },
	fresh = function()
		return {}
	end,
	clean = HighlightLooks.Clean,
	collection = { name = "highlightLooks", label = L["Highlight looks"] },
})
HighlightLooks.store = store

-- The look of a name, as it is drawn; the same table until a look changes.
function HighlightLooks.Get(name)
	local key = store:Get(name) and name or ns.LookStore.DEFAULT
	if not resolved[key] then
		resolved[key] = HighlightLooks.Resolve(store:Of(key))
	end
	return resolved[key]
end

-- The look the current profile uses, as it is drawn.
function HighlightLooks.Current()
	return HighlightLooks.Get(store:Current("look"))
end

function HighlightLooks.Value(name, path, key)
	return LookParts.Merge(HighlightLooks.SPECS[path], store:Of(name)[path])[key]
end

-- Changes a value of a look's part; a number is brought into its range, a
-- value the part cannot hold is refused (nil and "value").
function HighlightLooks.Set(name, path, key, value)
	local look = store:Get(name)
	local spec = HighlightLooks.SPECS[path]
	if not look then
		return nil, "missing"
	elseif not spec or not spec.fields[key] or not spec.fields[key].offered then
		return nil, "value"
	end
	if type(value) == "number" and spec.fields[key].range then
		value = LookParts.Clamp(spec, key, value)
	end
	if not LookParts.Valid(spec, key, value) then
		return nil, "value"
	end
	look[path] = type(look[path]) == "table" and look[path] or {}
	if value == spec.fields[key].default then
		look[path][key] = nil
	else
		look[path][key] = value
	end
	if next(look[path]) == nil then
		look[path] = nil
	end
	store:Changed(name, path)
	return value
end

-- A look changed or another profile uses another one: made again.
local function changed()
	resolved = {}
end
ns.Bus:On("LookChanged", HighlightLooks, function(_, kind)
	if kind == "highlights" then
		changed()
	end
end)
ns.Bus:On("LookRenamed", HighlightLooks, function(_, kind)
	if kind == "highlights" then
		changed()
	end
end)
