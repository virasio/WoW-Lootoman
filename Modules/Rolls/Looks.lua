local _, ns = ...
local L, LookParts = ns.L, ns.LookParts

-- The loot rolls' looks: named, shared by every profile, kept by the store of
-- named looks (Core/LookStore.lua, kind "rolls"). The Loot Rolls window
-- (windowLook) and the Roll Panel beside the game's roll frames (panelLook)
-- each draw with the look their profile names, the same one or two. A look:
--
--   { window = { box, place, timer, list },  -- the Loot Rolls window
--     panel = { box, side, offset, frameScale },  -- the Roll Panel; in the
--                                            -- window's rows too, its box
--     texts = { item, names, rolls, status, advice },
--     lines = { advice, squares, raidFrom } }
--
-- Each part keeps only the values that differ from its defaults, which draw
-- the loot rolls as 0.7 did. A path names a part: "window.box", "panel.box",
-- "panel" (its own side, offset and the game frame's scale), "texts.item",
-- "lines".
ns.Rolls = ns.Rolls or {}
local RollLooks = {}
ns.Rolls.Looks = RollLooks

-- A part of its own, not one every look has: its fields as LookParts takes
-- them, every one offered.
local function ownSpec(kind, order, fields)
	local spec = { kind = kind, fields = {}, order = order }
	for key, field in pairs(fields) do
		field.offered = true
		spec.fields[key] = field
	end
	return spec
end

RollLooks.SPECS = {
	["window.box"] = LookParts.Spec("box", { defaults = { fill = "game", opacity = 100, border = "game" } }),
	["window.place"] = LookParts.Spec("place"),
	["window.timer"] = LookParts.Spec("timer"),
	["window.list"] = LookParts.Spec("list", { only = { "direction", "gap" }, defaults = { gap = 4 }, ranges = { gap = { 0, 20 } } }),
	-- The dark panel with a thin edge in the gold of the game's loot toasts. A
	-- soft edge would reach into the next panel.
	["panel.box"] = LookParts.Spec("box", { choices = { border = { "none", "game", "line" } },
		defaults = { fill = "color", color = "000000", opacity = 75, border = "line", borderColor = "998040", borderOpacity = 80 } }),
	["panel"] = ownSpec("rollPanel", { "side", "offset", "frameScale" }, {
		side = { choices = { "auto", "left", "right" }, default = "auto" },
		offset = { range = { 0, 30 }, default = 4 },
		frameScale = { range = { 50, 200 }, default = 100 },
	}),
	["texts.item"] = LookParts.Spec("text", { defaults = { size = 12 }, ranges = { size = { 8, 20 } } }),
	["texts.names"] = LookParts.Spec("text", { defaults = { size = 10 }, ranges = { size = { 8, 18 } } }),
	["texts.rolls"] = LookParts.Spec("text", { defaults = { size = 10 }, ranges = { size = { 8, 18 } } }),
	["texts.status"] = LookParts.Spec("text", { defaults = { size = 10 }, ranges = { size = { 8, 18 } } }),
	["texts.advice"] = LookParts.Spec("text", { defaults = { size = 10 }, ranges = { size = { 8, 18 } } }),
	["lines"] = ownSpec("rollLines", { "advice", "squares", "raidFrom" }, {
		advice = { flag = true, default = true },
		squares = { flag = true, default = true },
		-- A panel has a line for each of five players at most.
		raidFrom = { range = { 2, 6 }, default = 6 },
	}),
}
-- The paths in the order a look window lists them.
RollLooks.PATHS = { "window.box", "window.place", "window.timer", "window.list", "panel.box", "panel", "texts.item", "texts.names",
	"texts.rolls", "texts.status", "texts.advice", "lines" }

-- A path's place in a look: its group and, below it, its part (or nil).
local function split(path)
	local group, part = path:match("^(%w+)%.(%w+)$")
	return group or path, part
end

-- A look's saved values of a path, or nil.
local function savedOf(look, path)
	local group, part = split(path)
	local values = type(look) == "table" and type(look[group]) == "table" and look[group] or nil
	if part then
		values = values and type(values[part]) == "table" and values[part] or nil
	end
	if not part and values then
		-- The panel's own keys sit beside its box.
		local own = {}
		for key in pairs(RollLooks.SPECS[path].fields) do
			own[key] = values[key]
		end
		return own
	end
	return values
end

-- A look as it is drawn: every path's every key, the saved value where it
-- is valid, else the default.
function RollLooks.Resolve(look)
	local resolved = { window = {}, panel = {}, texts = {} }
	for _, path in ipairs(RollLooks.PATHS) do
		local values = LookParts.Merge(RollLooks.SPECS[path], savedOf(look, path))
		local group, part = split(path)
		if part then
			resolved[group][part] = values
		elseif group == "panel" then
			for key, value in pairs(values) do
				resolved.panel[key] = value
			end
		else
			resolved[group] = values
		end
	end
	return resolved
end

-- A look from a profile text, or a saved one, as it may be kept: only valid
-- values that differ from the defaults.
function RollLooks.Clean(data)
	local look = {}
	for _, path in ipairs(RollLooks.PATHS) do
		local clean = LookParts.Clean(RollLooks.SPECS[path], savedOf(data, path))
		if clean then
			local group, part = split(path)
			look[group] = look[group] or {}
			if part then
				look[group][part] = clean
			else
				for key, value in pairs(clean) do
					look[group][key] = value
				end
			end
		end
	end
	return look
end

-- Looks as they are drawn, by name, made again when a look changes: every
-- panel and row draws with them.
local resolved = {}

local store = ns.LookStore.Register({
	kind = "rolls",
	section = "rollLooks",
	module = "Rolls",
	settings = { "windowLook", "panelLook" },
	fresh = function()
		return {}
	end,
	clean = RollLooks.Clean,
	collection = { name = "rollLooks", label = L["Roll looks"] },
})
RollLooks.store = store

-- The look of a name, as it is drawn (Default's when it is gone); the same
-- table until the look changes.
function RollLooks.Get(name)
	local key = store:Get(name) and name or ns.LookStore.DEFAULT
	if not resolved[key] then
		resolved[key] = RollLooks.Resolve(store:Of(key))
	end
	return resolved[key]
end

-- Every look as 0.7 drew the loot rolls: for a row of a window that has no
-- look of its own (the roll history).
RollLooks.DEFAULT = RollLooks.Resolve({})

-- A look changed, was renamed or deleted, or another profile names other
-- looks: they are made again, and the window and the panels drawn again.
function RollLooks.Changed()
	resolved = {}
	if ns.Rolls.LiveWindow then
		ns.Rolls.LiveWindow.ApplyLook()
	end
	if ns.Rolls.Module and ns.Rolls.Module:IsActive() then
		ns.Rolls.Module.RedrawAll()
	end
	-- The moved game frames' scale; in Edit Mode, their look-alikes and the
	-- panels beside them.
	if ns.RollFrames and ns.RollFrames:IsActive() then
		ns.RollFrames.Apply()
		ns.RollFrames.RefreshPreview()
	end
end
ns.Bus:On("LookChanged", RollLooks, function(_, kind)
	if kind == "rolls" then
		RollLooks.Changed()
	end
end)
ns.Bus:On("LookRenamed", RollLooks, function(_, kind)
	if kind == "rolls" then
		RollLooks.Changed()
	end
end)
ns.Bus:On("ProfileChanged", RollLooks, function()
	RollLooks.Changed()
end)

-- The looks the current profile's window and panel use, as they are drawn.
function RollLooks.Window()
	return RollLooks.Get(store:Current("windowLook"))
end

function RollLooks.Panel()
	return RollLooks.Get(store:Current("panelLook"))
end

-- A value of a look's path, as it is drawn.
function RollLooks.Value(name, path, key)
	return LookParts.Merge(RollLooks.SPECS[path], savedOf(store:Of(name), path))[key]
end

-- Changes a value of a look's path; a number is brought into its range, a
-- value the path cannot hold is refused (nil and "value"). A look keeps only
-- values that differ from the defaults.
function RollLooks.Set(name, path, key, value)
	local look = store:Get(name)
	local spec = RollLooks.SPECS[path]
	if not look then
		return nil, "missing"
	elseif not spec or not spec.fields[key] then
		return nil, "value"
	end
	if type(value) == "number" and spec.fields[key].range then
		value = LookParts.Clamp(spec, key, value)
	end
	if not LookParts.Valid(spec, key, value) then
		return nil, "value"
	end
	local group, part = split(path)
	look[group] = type(look[group]) == "table" and look[group] or {}
	local values = look[group]
	if part then
		values[part] = type(values[part]) == "table" and values[part] or {}
		values = values[part]
	end
	if value == spec.fields[key].default then
		values[key] = nil
	else
		values[key] = value
	end
	if part and next(values) == nil then
		look[group][part] = nil
	end
	if next(look[group]) == nil then
		look[group] = nil
	end
	store:Changed(name, path)
	return value
end
