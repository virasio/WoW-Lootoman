local Loader = require("tests.helpers.loader")

-- A look window, as every kind of look uses it, on a kind of the test's own.
describe("a look window", function()
	local ns, store, window, built, refreshed, opened, hidden, menus

	before_each(function()
		ns = Loader.LoadAddon()
		ns.Modules:Register({ name = "LookTest", defaults = { enabled = false, look = "Default" } })
		Loader.Start(ns)
		store = ns.LookStore.Register({ kind = "test", section = "testLooks", module = "LookTest", settings = { "look" } })
		built, refreshed, opened, hidden, menus = {}, 0, 0, 0, nil
		window = ns.LookWindow.New({
			name = "LootomanTestLookWindow",
			store = store,
			key = "look",
			title = function(display)
				return "Test Look: " .. display
			end,
			menu = function(callbacks)
				menus = callbacks
				return function() end
			end,
			use = function(name)
				store:Use(name, "look")
			end,
			tabs = {
				{ title = "First", build = function(panel)
					built[#built + 1] = panel
				end },
				{ title = "Second", build = function(panel)
					built[#built + 1] = panel
				end },
			},
			buildSamples = function(win)
				built.stage = win.frame.stage
			end,
			refresh = function()
				refreshed = refreshed + 1
			end,
			hint = "A hint.",
			onOpen = function()
				opened = opened + 1
			end,
			onHide = function()
				hidden = hidden + 1
			end,
		})
	end)

	it("build the first time it opens: the top row, the tabs with their panels, the samples' stage", function()
		assert.is_nil(window.frame)
		assert.is_true(window:Open())
		local frame = window.frame
		assert.equals("DefaultPanelFlatTemplate", frame.template)
		assert.equals("Test Look: " .. ns.L["Default"], frame.title)
		assert.equals(2, #built)
		assert.equals(frame.stage, built.stage)
		assert.same({ "First", "Second" }, { frame.tab1.text, frame.tab2.text })
		assert.is_true(built[1].shown)
		assert.is_false(built[2].shown)
		assert.is_nil(frame.resetPosition)
		assert.is_true(opened == 1 and refreshed > 0)
		assert.is_true(frame.shown)
	end)

	it("close with Escape, as the game's windows do", function()
		window:Open()
		local found = false
		for _, name in ipairs(_G.UISpecialFrames) do
			found = found or name == "LootomanTestLookWindow"
		end
		assert.is_true(found)
	end)

	it("refuse to be built in a fight", function()
		ns.Compat.Test.SetCombat(true)
		assert.is_false(window:Open())
		assert.is_nil(window.frame)
		ns.Compat.Test.SetCombat(false)
		assert.is_true(window:Open())
	end)

	it("edit another look, with Apply until the profile uses it", function()
		store:Create("Raid")
		window:Open()
		assert.is_false(window.frame.apply.shown)
		menus.select("Raid")
		assert.equals("Raid", window:Edited())
		assert.equals("Test Look: Raid", window.frame.title)
		assert.is_true(window.frame.apply.shown)
		window:Apply()
		assert.equals("Raid", store:Current("look"))
		assert.is_false(window.frame.apply.shown)
		assert.is_true(menus.isSelected("Raid"))
	end)

	it("follow a rename and close when its look is deleted", function()
		store:Create("Raid")
		window:Open("Raid")
		store:Rename("Raid", "Dungeon")
		assert.equals("Dungeon", window:Edited())
		assert.equals("Test Look: Dungeon", window.frame.title)
		store:Delete("Dungeon")
		assert.is_false(window.frame.shown)
		assert.equals(1, hidden)
	end)

	it("refresh when its kind's look changes, not another kind's", function()
		window:Open()
		local before = refreshed
		ns.Bus:Send("LookChanged", "feed", "Default", nil)
		assert.equals(before, refreshed)
		store:Changed("Default", nil)
		assert.equals(before + 1, refreshed)
	end)

	it("show one tab at a time", function()
		window:Open()
		window:ShowTab(2)
		assert.is_false(built[1].shown)
		assert.is_true(built[2].shown)
		assert.equals(2, window.frame.tab)
	end)

	it("zoom, widen and light the samples, and size the stage by them", function()
		window:Open()
		local frame = window.frame
		window:SetZoom(2)
		assert.equals(2, window:Zoom())
		assert.equals(2, frame.stage.scale)
		assert.same({ frame.previewWidth / 2, frame.previewHeight / 2 }, { frame.stage.width, frame.stage.height })
		window:SetWide(true)
		assert.is_false(frame.panel.shown)
		assert.is_false(frame.tab1.shown)
		window:SetWide(false)
		assert.is_true(frame.panel.shown)
		window:SetLightBackdrop(true)
		assert.same(ns.LookWindow.BACKDROPS.light, frame.backdrop.colorTexture)
	end)

	it("never get smaller than it starts", function()
		window:Open()
		window:Resize(100, 100)
		assert.same({ ns.LookWindow.WIDTH, ns.LookWindow.HEIGHT }, { window.frame.width, window.frame.height })
	end)

	it("close with Edit Mode only when Edit Mode opened it", function()
		window:Open()
		window:CloseFromEditMode()
		assert.is_true(window.frame.shown)
		window.frame:Hide()
		window:OpenFromEditMode()
		assert.is_true(window.frame.shown)
		window:CloseFromEditMode()
		assert.is_false(window.frame.shown)
	end)

	it("offer Reset Position where the element has a place", function()
		local clicked = 0
		local placed = ns.LookWindow.New({
			name = "LootomanPlacedLookWindow", store = store, key = "look",
			title = tostring, menu = function()
				return function() end
			end, use = function() end, tabs = {},
			resetPosition = {
				enabled = function()
					return true
				end,
				click = function()
					clicked = clicked + 1
				end,
				tooltip = "Back to its place.",
			},
		})
		placed:Open()
		assert.is_true(placed.frame.resetPosition.enabled)
		placed.frame.resetPosition.scripts.OnClick()
		assert.equals(1, clicked)
	end)
end)
