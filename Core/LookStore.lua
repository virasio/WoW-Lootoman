local _, ns = ...
local Bus, L, Storage, Text = ns.Bus, ns.L, ns.Storage, ns.Text

-- Named looks, one store per kind of look (the loot feed's, the loot rolls',
-- the highlights'): kept account-wide in a section of their own, so every
-- profile can use any of them, and each profile names the looks it uses in
-- its settings. There is always a look Default, shown in the client's
-- language: it cannot be renamed or deleted, and a profile whose look is gone
-- uses it. A store also makes its kind's looks shareable in profile texts,
-- and with store:SharePart(key, label) the look a setting names, a part under
-- its module.
--
--   local store = ns.LookStore.Register({
--       kind = "rolls",                 -- in LookChanged and LookRenamed
--       section = "rollLooks",          -- the account-wide section
--       module = "Rolls",               -- whose settings name looks…
--       settings = { "windowLook", "panelLook" },   -- …in these keys
--       fresh = function() return {} end,           -- a new look's table
--       reset = function(look) end,     -- back to the start; default: emptied
--       clean = function(data) end,     -- a look from a profile text, or nil
--       collection = { name = "rollLooks", label = <localized name> },
--   })
--
-- Functions that can fail return nil and an error code, as Profiles do:
-- "empty", "too_long", "exists", "missing" or "default". LookChanged(kind,
-- name, key) is sent when a look changes (key: its setting, or nil for the
-- whole look), is reset, imported or deleted; LookRenamed(kind, old, new) when
-- it is renamed.
local LookStore = {
	DEFAULT = "Default",
	MAX_NAME_LENGTH = 48,
}
ns.LookStore = LookStore

local stores = {}

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in pairs(value) do
		copy[key] = deepCopy(item)
	end
	return copy
end

local Store = {}
Store.__index = Store

-- The looks of this kind, by name, with Default always there.
function Store:All()
	local looks = Storage:GetGlobalSection(self.section)
	if type(looks[LookStore.DEFAULT]) ~= "table" then
		looks[LookStore.DEFAULT] = self.fresh()
	end
	return looks
end

-- Default first, then the others in alphabetical order.
function Store:List()
	local names = {}
	for name, look in pairs(self:All()) do
		if name ~= LookStore.DEFAULT and type(look) == "table" then
			names[#names + 1] = name
		end
	end
	table.sort(names, function(a, b)
		return Text.FoldCase(a) < Text.FoldCase(b)
	end)
	table.insert(names, 1, LookStore.DEFAULT)
	return names
end

-- A look's table, which its owner changes; nil if there is none.
function Store:Get(name)
	local look = type(name) == "string" and self:All()[name]
	return type(look) == "table" and look or nil
end

-- A look's table, or Default's when it has none.
function Store:Of(name)
	return self:Get(name) or self:All()[LookStore.DEFAULT]
end

function Store:DisplayName(name)
	return name == LookStore.DEFAULT and L["Default"] or name
end

-- The look the current profile names in a setting (the store's first by
-- default); Default when that look is gone.
function Store:Current(key)
	local name = Storage:Get(self.module, key or self.settings[1])
	return self:Get(name) and name or LookStore.DEFAULT
end

-- The current profile names this look in a setting from now on.
function Store:Use(name, key)
	if not self:Get(name) then
		return nil, "missing"
	end
	Storage:Set(self.module, key or self.settings[1], name)
	return true
end

-- Says that a look changed: key, its setting, or nil for the whole look.
function Store:Changed(name, key)
	Bus:Send("LookChanged", self.kind, name, key)
end

-- The name of a look that a name would clash with, if any.
function Store:Taken(name)
	local folded = Text.FoldCase(name)
	if folded == Text.FoldCase(L["Default"]) then
		return LookStore.DEFAULT
	end
	for existing in pairs(self:All()) do
		if Text.FoldCase(existing) == folded then
			return existing
		end
	end
end

-- A free name like the given one: the name itself, or "Name 2", "Name 3", …,
-- with the name shortened so the number fits in the longest name allowed.
function Store:FreeName(name)
	local free, number = name, 1
	while self:Taken(free) do
		number = number + 1
		local suffix = (" %d"):format(number)
		local base = Text.Truncate(name, LookStore.MAX_NAME_LENGTH - #suffix):gsub("%s+$", "")
		free = base .. suffix
	end
	return free
end

function Store:Validate(name, renaming)
	return Text.CheckName(name, self:All(), LookStore.MAX_NAME_LENGTH, renaming)
end

-- A new look, with every setting at its default.
function Store:Create(name)
	local valid, err = self:Validate(name)
	if not valid then
		return nil, err
	end
	self:All()[valid] = self.fresh()
	return valid
end

function Store:Copy(source, name)
	if not self:Get(source) then
		return nil, "missing"
	end
	local valid, err = self:Validate(name)
	if not valid then
		return nil, err
	end
	self:All()[valid] = deepCopy(self:Get(source))
	return valid
end

-- Calls fn(values) for this module's settings in every profile that has them.
function Store:EachProfile(fn)
	for _, profile in pairs(Storage.db.profiles) do
		local values = type(profile) == "table" and type(profile.modules) == "table" and profile.modules[self.module]
		if type(values) == "table" then
			fn(values)
		end
	end
end

-- The settings of the current profile that name a look, with that look.
function Store:CurrentNames()
	local names = {}
	for _, key in ipairs(self.settings) do
		names[key] = self:Current(key)
	end
	return names
end

-- Renames a look in every profile that uses it.
function Store:Rename(old, name)
	if old == LookStore.DEFAULT then
		return nil, "default"
	end
	if not self:Get(old) then
		return nil, "missing"
	end
	local valid, err = self:Validate(name, old)
	if not valid then
		return nil, err
	end
	if valid == old then
		return valid
	end
	local before = self:CurrentNames()
	local looks = self:All()
	looks[valid], looks[old] = looks[old], nil
	self:EachProfile(function(values)
		for _, key in ipairs(self.settings) do
			if values[key] == old then
				values[key] = valid
			end
		end
	end)
	Bus:Send("LookRenamed", self.kind, old, valid)
	for key, current in pairs(before) do
		if current == old then
			Bus:Send("SettingChanged", self.module, key, valid)
		end
	end
	return valid
end

-- Back to the start: every setting at its default.
function Store:Reset(name)
	local look = self:Get(name)
	if not look then
		return nil, "missing"
	end
	if self.reset then
		self.reset(look)
	else
		for key in pairs(look) do
			look[key] = nil
		end
		for key, value in pairs(self.fresh()) do
			look[key] = value
		end
	end
	self:Changed(name, nil)
	return true
end

-- Profiles that used the deleted look move to Default.
function Store:Delete(name)
	if name == LookStore.DEFAULT then
		return nil, "default"
	end
	if not self:Get(name) then
		return nil, "missing"
	end
	local before = self:CurrentNames()
	self:All()[name] = nil
	self:EachProfile(function(values)
		for _, key in ipairs(self.settings) do
			if values[key] == name then
				values[key] = nil
			end
		end
	end)
	self:Changed(name, nil)
	for key, current in pairs(before) do
		if current == name then
			Bus:Send("SettingChanged", self.module, key, LookStore.DEFAULT)
		end
	end
	return true
end

-- Puts a look under a name, a new one or in place of a look's (an import).
function Store:Put(name, look)
	self:All()[name] = deepCopy(look)
	self:Changed(name, nil)
end

-- A look from a profile text, as it may be kept, or nil.
function Store:Clean(data)
	if type(data) ~= "table" then
		return nil
	end
	if self.clean then
		return self.clean(data)
	end
	return deepCopy(data)
end

-- A store for a kind of look; see the top of this file.
function LookStore.Register(options)
	assert(not stores[options.kind], ("the looks %s are already registered"):format(tostring(options.kind)))
	local store = setmetatable({
		kind = options.kind,
		section = options.section,
		module = options.module,
		settings = options.settings,
		fresh = options.fresh or function()
			return {}
		end,
		reset = options.reset,
		clean = options.clean,
		collection = options.collection and options.collection.name or nil,
	}, Store)
	stores[options.kind] = store
	if options.collection and ns.Share then
		ns.Share.RegisterCollection({
			name = options.collection.name,
			label = options.collection.label,
			list = function()
				return store:List()
			end,
			get = function(name)
				return store:Get(name)
			end,
			taken = function(name)
				return store:Taken(name)
			end,
			freeName = function(name)
				return store:FreeName(name)
			end,
			put = function(name, look)
				store:Put(name, look)
			end,
			display = function(name)
				return store:DisplayName(name)
			end,
			clean = function(data)
				return store:Clean(data)
			end,
		})
	end
	return store
end

-- In profile texts (Share): the look the setting key names, a part under the
-- module ("<key>:<module>", { look = <name> }), labelled with label and the
-- look's shown name ("%s"). It needs its look in the text, and on import uses
-- the player's name of it (imported, kept or the one it replaced); without
-- it the profile's look stays.
function Store:SharePart(key, label)
	local store, collection = self, self.collection
	ns.Share.RegisterPart({
		name = key .. ":" .. self.module,
		module = self.module,
		owns = key,
		label = function(data)
			return label:format(store:DisplayName(type(data.look) == "string" and data.look or LookStore.DEFAULT))
		end,
		get = function()
			return { look = store:Current(key) }
		end,
		set = function(profile, data, renamed)
			local name = renamed[collection] and renamed[collection][data.look]
			if name then
				profile.modules = type(profile.modules) == "table" and profile.modules or {}
				local values = type(profile.modules[store.module]) == "table" and profile.modules[store.module] or {}
				values[key] = name ~= LookStore.DEFAULT and name or nil
				profile.modules[store.module] = next(values) and values or nil
			end
		end,
		clean = function(data)
			return type(data.look) == "string" and { look = data.look } or nil
		end,
		needs = function(data)
			return collection, data.look
		end,
	})
end

-- The store of a kind, or nil.
function LookStore.Get(kind)
	return stores[kind]
end
