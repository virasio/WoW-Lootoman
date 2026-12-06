local _, ns = ...

-- The parts every look is made of, the same wherever they appear: the loot
-- feed, the Loot Rolls window, the Roll Panel and the label over a sparkling
-- object. A part is a table of plain values; a key it lacks is its default.
--
--   box    a background and its border:
--            fill "none" | "game" | "color", color "rrggbb", opacity 0-100,
--            border "none" | "game" | "line" | "soft" (the background fading
--            out past the box), borderColor "rrggbb", borderWidth 1-4,
--            borderOpacity 0-100
--   text   size, colorMode "game" (the colour the game gives: the item's
--            quality, the class) | "own", color "rrggbb", style "none" |
--            "shadow" | "outline" | "thick", plate (a dark strip close around
--            the text), plateColor "rrggbb", plateOpacity 0-100
--   icon   size, qualityBorder, glow
--   list   direction "down" (newest at the top) | "up", rows, gap,
--            duration, fade
--   timer  kind "bar" | "seconds", colorMode "own" | "time" (green to red as
--            it runs out), color "rrggbb"
--   place  drag (moved with the mouse too, not only in Edit Mode), scale
--
-- An element describes the parts it uses with LookParts.Spec(kind, options):
-- its own defaults, its own ranges, and the keys it offers (only); a key it
-- does not offer keeps its default and is never saved.
local LookParts = {}
ns.LookParts = LookParts

local Text = ns.Text

-- Each kind's keys: what a value may be, and its default.
LookParts.FIELDS = {
	box = {
		fill = { choices = { "none", "game", "color" }, default = "none" },
		color = { color = true, default = "000000" },
		opacity = { range = { 0, 100 }, default = 60 },
		border = { choices = { "none", "game", "line", "soft" }, default = "none" },
		borderColor = { color = true, default = "ffffff" },
		borderWidth = { range = { 1, 4 }, default = 1 },
		borderOpacity = { range = { 0, 100 }, default = 50 },
	},
	text = {
		size = { range = { 6, 24 }, default = 12 },
		colorMode = { choices = { "game", "own" }, default = "game" },
		color = { color = true, default = "ffffff" },
		style = { choices = { "none", "shadow", "outline", "thick" }, default = "none" },
		plate = { flag = true, default = false },
		plateColor = { color = true, default = "000000" },
		plateOpacity = { range = { 0, 100 }, default = 60 },
	},
	icon = {
		size = { range = { 8, 64 }, default = 24 },
		qualityBorder = { flag = true, default = true },
		glow = { flag = true, default = true },
	},
	list = {
		direction = { choices = { "down", "up" }, default = "down" },
		rows = { range = { 1, 20 }, default = 5 },
		gap = { range = { 0, 30 }, default = 4 },
		duration = { range = { 1, 60 }, default = 6 },
		fade = { range = { 0, 5 }, default = 1 },
	},
	timer = {
		kind = { choices = { "bar", "seconds" }, default = "bar" },
		colorMode = { choices = { "own", "time" }, default = "own" },
		color = { color = true, default = "ffd100" },
	},
	place = {
		drag = { flag = true, default = true },
		scale = { range = { 50, 200 }, default = 100 },
	},
}

-- The keys of each kind in the order a look window lists them.
LookParts.ORDER = {
	box = { "fill", "color", "opacity", "border", "borderColor", "borderWidth", "borderOpacity" },
	text = { "size", "colorMode", "color", "style", "plate", "plateColor", "plateOpacity" },
	icon = { "size", "qualityBorder", "glow" },
	list = { "direction", "rows", "gap", "duration", "fade" },
	timer = { "kind", "colorMode", "color" },
	place = { "drag", "scale" },
}

-- How a text style is drawn: the font's flags, and whether it has the
-- game's shadow.
LookParts.STYLES = {
	none = { flags = "" },
	shadow = { flags = "", shadow = true },
	outline = { flags = "OUTLINE" },
	thick = { flags = "THICKOUTLINE" },
}

local function contains(list, value)
	for _, item in ipairs(list) do
		if item == value then
			return true
		end
	end
	return false
end

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in pairs(value) do
		result[key] = copy(item)
	end
	return result
end

-- A part as one element uses it. options:
--   defaults = { key = value }   that element's defaults
--   ranges = { key = { low, high } }   narrower or other ranges
--   choices = { key = { … } }    fewer choices (a subset of the kind's)
--   only = { "key", … }          the keys it offers; default all of them
function LookParts.Spec(kind, options)
	local fields = LookParts.FIELDS[kind]
	assert(fields, ("no look part of the kind %s"):format(tostring(kind)))
	options = options or {}
	local spec = { kind = kind, fields = {}, order = {} }
	local offered = {}
	for _, key in ipairs(options.only or LookParts.ORDER[kind]) do
		assert(fields[key], ("the look part %s has no key %s"):format(kind, tostring(key)))
		offered[key] = true
	end
	for _, key in ipairs(LookParts.ORDER[kind]) do
		local field = copy(fields[key])
		if options.ranges and options.ranges[key] then
			field.range = copy(options.ranges[key])
		end
		if options.choices and options.choices[key] then
			for _, choice in ipairs(options.choices[key]) do
				assert(contains(fields[key].choices, choice), ("%s is not a choice of %s.%s"):format(tostring(choice), kind, key))
			end
			field.choices = copy(options.choices[key])
		end
		if options.defaults and options.defaults[key] ~= nil then
			field.default = options.defaults[key]
		end
		field.offered = offered[key] == true
		spec.fields[key] = field
		if field.offered then
			spec.order[#spec.order + 1] = key
		end
	end
	return spec
end

-- Whether a value is one the key may hold.
function LookParts.Valid(spec, key, value)
	local field = spec.fields[key]
	if not field or not field.offered then
		return false
	end
	if field.flag then
		return type(value) == "boolean"
	elseif field.color then
		return type(value) == "string" and value:match("^%x%x%x%x%x%x$") ~= nil
	elseif field.choices then
		return contains(field.choices, value)
	elseif field.range then
		return type(value) == "number" and value == value and value >= field.range[1] and value <= field.range[2]
	end
	return false
end

-- A number brought into its key's range (a typed value out of range).
function LookParts.Clamp(spec, key, value)
	local field = spec.fields[key]
	if not field or not field.range or type(value) ~= "number" or value ~= value then
		return nil
	end
	return math.min(math.max(value, field.range[1]), field.range[2])
end

-- The default of a key.
function LookParts.Default(spec, key)
	local field = spec.fields[key]
	return field and field.default
end

-- A saved part with only the values that are valid and differ from the
-- defaults, or nil when nothing is left: what is saved and shared.
function LookParts.Clean(spec, saved)
	if type(saved) ~= "table" then
		return nil
	end
	local result
	for _, key in ipairs(spec.order) do
		local value = saved[key]
		if value ~= nil and value ~= spec.fields[key].default and LookParts.Valid(spec, key, value) then
			result = result or {}
			result[key] = value
		end
	end
	return result
end

-- Every key of a part with its value: the saved one where it is valid, else
-- the default.
function LookParts.Merge(spec, saved)
	local result = {}
	saved = type(saved) == "table" and saved or {}
	for key, field in pairs(spec.fields) do
		local value = saved[key]
		if field.offered and value ~= nil and LookParts.Valid(spec, key, value) then
			result[key] = value
		else
			result[key] = field.default
		end
	end
	return result
end

-- A colour of a part, "rrggbb", as the numbers 0 to 1 the game takes, with
-- its opacity (0-100) as the fourth.
function LookParts.RGBA(color, opacity)
	local r, g, b = Text.RGB(color)
	return r, g, b, (opacity or 100) / 100
end

-- What greys what in a look window: a key that does nothing with the part's
-- other values as they are. Its controls stay where they are, greyed.
function LookParts.Active(spec, part, key)
	local kind = spec.kind
	if kind == "box" then
		if key == "color" or key == "opacity" then
			return part.fill ~= "none" and (key == "opacity" or part.fill == "color")
		elseif key == "borderColor" or key == "borderWidth" or key == "borderOpacity" then
			return part.border == "line"
		end
	elseif kind == "text" then
		if key == "color" then
			return part.colorMode == "own"
		elseif key == "plateColor" or key == "plateOpacity" then
			return part.plate == true
		end
	elseif kind == "timer" then
		if key == "color" then
			return part.colorMode == "own"
		end
	end
	return true
end
