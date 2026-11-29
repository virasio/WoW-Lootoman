local _, ns = ...
local Bus, Compat, Storage = ns.Bus, ns.Compat, ns.Storage

-- User-facing features register here. Each module has an
-- "enabled" setting in the profile, and the registry turns modules on and off
-- to match it: on Ready, on a profile change and on a toggle, without /reload.
-- A disabled module has no listeners on the bus.
--
-- Modules change state only out of combat, because frames cannot be created
-- or reparented in combat; changes made in combat wait for its end.
--
--   local Feed = ns.Modules:Register({
--       name = "LootFeed",
--       title = <localized name>,
--       switchLabel = <localized "Enable …">,     -- the switch on the options' main page
--       defaults = { enabled = true, rows = 5 },
--       mainSettings = { { kind = "checkbox", key = …, label = …, tooltip = … } },  -- under the switch
--       requires = "Rolls",                         -- works only while that module is on too,
--                                                   -- and stands in its block on the options page
--       wanted = function() return … end,           -- instead of its switch (switchLabel = false):
--       wantedBy = { "history", … },                -- on while it says so, asked again when one of
--                                                   -- these settings changes
--       settings = function() return { { kind = "slider", key = "rows", min = 1, max = 20, step = 1, … } } end,
--                                                   -- what profile texts may hold (Validate)
--       OnEnable = function(self) self:OnEvent("CHAT_MSG_LOOT", ...) end,
--       OnDisable = function(self) hide frames (also after a failed OnEnable) end,
--   })
local Modules = {
	list = {},
	byName = {},
}
ns.Modules = Modules

local ModuleMixin = {}
-- For a module that adds its own checks to Validate and then asks the shared one.
Modules.Mixin = ModuleMixin

function ModuleMixin:Get(key)
	return Storage:Get(self.name, key)
end

function ModuleMixin:Set(key, value)
	Storage:Set(self.name, key, value)
end

function ModuleMixin:On(message, fn)
	Bus:On(message, self, fn)
end

function ModuleMixin:OnEvent(event, fn)
	Bus:OnEvent(event, self, fn)
end

function ModuleMixin:IsActive()
	return self.active
end

-- The settings of the module's own page and Edit Mode dialog, in groups.
function ModuleMixin:Settings()
	return self.settings and self.settings() or {}
end

local function allows(setting, value)
	if setting.kind == "slider" then
		return value >= setting.min and value <= setting.max
			and Storage.OnStep(value, setting.min, setting.max, setting.step) == value
	elseif setting.kind == "dropdown" or setting.kind == "choice" then
		for _, choice in ipairs(setting.choices) do
			if choice[1] == value then
				return true
			end
		end
		return false
	end
	return true
end

-- Whether a value is one the module's controls can set, from its declared
-- settings (mainSettings and Settings()): a slider's value lies in its range
-- and on its step (1.5 rows would break the loot feed), a dropdown's or a
-- choice's is one of its choices. Profile texts read every module's values with it (Share). The
-- value already has the default's type.
function ModuleMixin:Validate(key, value)
	for _, list in ipairs({ self.mainSettings or {}, self:Settings() }) do
		for _, setting in ipairs(list) do
			if setting.key == key then
				return allows(setting, value)
			end
			-- Checkboxes in columns hold their settings in items.
			for _, item in ipairs(setting.items or {}) do
				if item.key == key then
					return allows(item, value)
				end
			end
		end
	end
	return true
end

function Modules:Register(definition)
	local name = definition.name
	assert(type(name) == "string" and name ~= "", "a module needs a name")
	assert(not self.byName[name], ("module %s is already registered"):format(name))
	assert(type(definition.defaults) == "table" and type(definition.defaults.enabled) == "boolean",
		("module %s needs a boolean enabled default"):format(name))

	local module = setmetatable(definition, { __index = ModuleMixin })
	module.title = module.title or name
	module.active = false
	Storage:RegisterDefaults(name, module.defaults)
	self.list[#self.list + 1] = module
	self.byName[name] = module
	return module
end

function Modules:Get(name)
	return self.byName[name]
end

function Modules:List()
	local list = {}
	for index, module in ipairs(self.list) do
		list[index] = module
	end
	return list
end

function Modules:SetEnabled(name, enabled)
	Storage:Set(name, "enabled", enabled)
end

local function tearDown(module)
	xpcall(function()
		if module.OnDisable then
			module:OnDisable()
		end
	end, Compat.ReportError)
	Bus:OffAll(module)
end

-- A failing OnEnable is undone with OnDisable, so OnDisable must also handle a
-- module that started only halfway (frames not created yet, for example).
local function setActive(module, active)
	if active then
		local ok = xpcall(function()
			if module.OnEnable then
				module:OnEnable()
			end
		end, Compat.ReportError)
		if not ok then
			tearDown(module)
		end
		module.active = ok
	else
		tearDown(module)
		module.active = false
	end
	Bus:Send("ModuleToggled", module.name, module.active)
end

local MAX_PASSES = 10

local ready, applying, again = false, false, false

-- Whether a module should be on: its switch, or what it says itself (a
-- module without a switch), and whether the module it requires should be.
function Modules:Wanted(module)
	local own
	if module.wanted then
		own = module.wanted() == true
	else
		own = Storage:Get(module.name, "enabled") == true
	end
	local required = module.requires and Modules.byName[module.requires]
	return own and (module.requires == nil or (required ~= nil and Modules:Wanted(required)))
end

local function reconcile()
	for _, module in ipairs(Modules.list) do
		local wanted = Modules:Wanted(module)
		if wanted ~= module.active then
			setActive(module, wanted)
		end
	end
end

function Modules:Apply()
	if not ready then
		return
	end
	if Compat.InCombat() then
		Bus:OnEvent("PLAYER_REGEN_ENABLED", Modules, function()
			Bus:OffEvent("PLAYER_REGEN_ENABLED", Modules)
			Modules:Apply()
		end)
		return
	end
	-- A module may change settings or the profile while it starts or stops,
	-- which calls Apply again. Finish the current pass, then run another.
	if applying then
		again = true
		return
	end
	applying = true
	local passes = 0
	repeat
		again = false
		passes = passes + 1
		local ok, err = pcall(reconcile)
		if not ok then
			Compat.ReportError(err)
		end
	until not again or passes >= MAX_PASSES
	applying = false
	if again then
		again = false
		Compat.ReportError(("Lootoman: modules kept changing their enabled setting; stopped after %d passes"):format(MAX_PASSES))
	end
end

Bus:On("Ready", Modules, function()
	ready = true
	Modules:Apply()
end)

Bus:On("ProfileChanged", Modules, function()
	Modules:Apply()
end)

Bus:On("SettingChanged", Modules, function(_, name, key)
	local module = Modules.byName[name]
	if not module then
		return
	end
	local asks = key == "enabled"
	for _, wantedKey in ipairs(module.wantedBy or {}) do
		asks = asks or key == wantedKey
	end
	if asks then
		Modules:Apply()
	end
end)
