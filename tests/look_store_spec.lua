local Loader = require("tests.helpers.loader")

-- The store of named looks, which every kind of look keeps its looks in.
describe("the look store", function()
	local ns, LookStore, Storage, store, changed, renamed, settings

	before_each(function()
		ns = Loader.LoadAddon()
		-- A module of the test whose two settings name looks.
		ns.Modules:Register({ name = "LookTest", defaults = { enabled = false, look = "Default", second = "Default" } })
		Loader.Start(ns)
		LookStore, Storage = ns.LookStore, ns.Storage
		store = LookStore.Register({
			kind = "test",
			section = "testLooks",
			module = "LookTest",
			settings = { "look", "second" },
			fresh = function()
				return { shade = "plain" }
			end,
			collection = { name = "testLooks", label = "Test looks" },
		})
		changed, renamed, settings = {}, {}, {}
		ns.Bus:On("LookChanged", changed, function(_, kind, name, key)
			if kind == "test" then
				changed[#changed + 1] = name .. ":" .. tostring(key)
			end
		end)
		ns.Bus:On("LookRenamed", renamed, function(_, kind, old, new)
			renamed[#renamed + 1] = kind .. ":" .. old .. ">" .. new
		end)
		ns.Bus:On("SettingChanged", settings, function(_, module, key, value)
			settings[#settings + 1] = module .. "." .. key .. "=" .. tostring(value)
		end)
	end)

	it("always have Default, made fresh, shown in the client's language", function()
		assert.same({ "Default" }, store:List())
		assert.same({ shade = "plain" }, Storage:GetGlobalSection("testLooks").Default)
		assert.equals(ns.L["Default"], store:DisplayName("Default"))
		assert.equals("Default", store:Current())
		assert.is_nil(store:Get("Nothing"))
		assert.same({ shade = "plain" }, store:Of("Nothing"))
		assert.equals(store, LookStore.Get("test"))
	end)

	it("refuse a second store of the same kind", function()
		assert.has_error(function()
			LookStore.Register({ kind = "test", section = "other", module = "LookTest", settings = { "look" } })
		end)
	end)

	it("make, copy and list looks by their names' rules", function()
		assert.equals("Raid", store:Create("Raid"))
		store:Get("Raid").shade = "dark"
		assert.equals("raid copy", store:Copy("Raid", "raid copy"))
		assert.same({ shade = "dark" }, store:Get("raid copy"))
		assert.same({ "Default", "Raid", "raid copy" }, store:List())
		assert.same({ nil, "exists" }, { store:Create("RAID") })
		assert.same({ nil, "exists" }, { store:Create(ns.L["Default"]) })
		assert.same({ nil, "empty" }, { store:Create("  ") })
		assert.same({ nil, "too_long" }, { store:Create(("x"):rep(49)) })
		assert.same({ nil, "missing" }, { store:Copy("Nothing", "New") })
		assert.equals("raid 2", store:FreeName("raid"))
		assert.equals("Raid", store:Taken("rAiD"))
		assert.equals("Default", store:Taken(ns.L["Default"]))
	end)

	it("let the profile use a look, and fall back to Default when it is gone", function()
		store:Create("Raid")
		assert.is_true(store:Use("Raid"))
		assert.equals("Raid", store:Current("look"))
		assert.same({ nil, "missing" }, { store:Use("Nothing") })
		Storage:GetGlobalSection("testLooks").Raid = nil
		assert.equals("Default", store:Current("look"))
	end)

	it("rename a look in every key of every profile that names it", function()
		store:Create("Raid")
		store:Use("Raid")
		local profiles = Storage.db.profiles
		profiles.Other = { modules = { LookTest = { look = "Raid", second = "Raid" } } }
		store:Use("Raid", "second")
		for i = #settings, 1, -1 do
			settings[i] = nil
		end
		assert.equals("Dungeon", store:Rename("Raid", "Dungeon"))
		assert.same({ look = "Dungeon", second = "Dungeon" }, profiles.Other.modules.LookTest)
		assert.equals("Dungeon", store:Current("second"))
		assert.equals("Dungeon", store:Current("look"))
		assert.same({ "test:Raid>Dungeon" }, renamed)
		assert.same({ "LookTest.look=Dungeon", "LookTest.second=Dungeon" }, (function()
			table.sort(settings)
			return settings
		end)())
		assert.same({ nil, "default" }, { store:Rename("Default", "Main") })
		assert.same({ nil, "missing" }, { store:Rename("Raid", "Main") })
		assert.equals("Dungeon", store:Rename("Dungeon", "Dungeon"))
	end)

	it("reset a look to a fresh one, or by its kind's own reset", function()
		store:Create("Raid")
		store:Get("Raid").shade, store:Get("Raid").extra = "dark", 1
		assert.is_true(store:Reset("Raid"))
		assert.same({ shade = "plain" }, store:Get("Raid"))
		assert.same({ "Raid:nil" }, changed)
		assert.same({ nil, "missing" }, { store:Reset("Nothing") })
	end)

	it("delete a look, and its profiles use Default", function()
		store:Create("Raid")
		store:Use("Raid")
		Storage.db.profiles.Other = { modules = { LookTest = { look = "Raid", second = "Raid" } } }
		assert.is_true(store:Delete("Raid"))
		assert.is_nil(store:Get("Raid"))
		assert.same({}, Storage.db.profiles.Other.modules.LookTest)
		assert.equals("Default", store:Current())
		assert.same({ "Raid:nil" }, changed)
		-- The setting is told only where the profile used the deleted look.
		local told = {}
		for _, line in ipairs(settings) do
			if line:match("=Default$") then
				told[#told + 1] = line
			end
		end
		assert.same({ "LookTest.look=Default" }, told)
		assert.same({ nil, "default" }, { store:Delete("Default") })
	end)

	it("share its looks in profile texts as a collection", function()
		local collection
		for _, item in ipairs(ns.Share.Collections()) do
			if item.name == "testLooks" then
				collection = item
			end
		end
		assert.is_table(collection)
		store:Create("Raid")
		assert.same({ "Default", "Raid" }, collection.list())
		assert.same({ shade = "plain" }, collection.get("Raid"))
		assert.equals("Raid", collection.taken("raid"))
		assert.equals("Raid 2", collection.freeName("Raid"))
		collection.put("Imported", { shade = "dark" })
		assert.same({ shade = "dark" }, store:Get("Imported"))
		assert.same({ "Imported:nil" }, changed)
		assert.equals(ns.L["Default"], collection.display("Default"))
		assert.same({ shade = "dark" }, collection.clean({ shade = "dark" }))
		assert.is_nil(collection.clean("text"))
	end)
end)
