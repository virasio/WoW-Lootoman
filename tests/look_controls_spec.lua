local Loader = require("tests.helpers.loader")

-- The controls of a look window's tab, the same in every look window.
describe("look controls", function()
	local ns, LookControls, LookParts, L

	before_each(function()
		ns = Loader.LoadAddon()
		LookControls, LookParts, L = ns.LookControls, ns.LookParts, ns.L
	end)

	local function byKey(settings)
		local found = {}
		for _, setting in ipairs(settings) do
			found[setting.key] = setting
		end
		return found
	end

	it("list a box's controls in their order, with their labels and kinds", function()
		local settings = LookControls.Settings(LookParts.Spec("box"))
		local keys, kinds = {}, {}
		for _, setting in ipairs(settings) do
			keys[#keys + 1], kinds[#kinds + 1] = setting.key, setting.kind
		end
		assert.same({ "fill", "color", "opacity", "border", "borderColor", "borderWidth", "borderOpacity" }, keys)
		assert.same({ "dropdown", "color", "slider", "dropdown", "color", "slider", "slider" }, kinds)
		local found = byKey(settings)
		assert.equals(L["Background"], found.fill.label)
		assert.same({ { "none", L["None"] }, { "game", L["The Game's"] }, { "color", L["Own Color"] } }, found.fill.choices)
		assert.same({ { "none", L["None"] }, { "game", L["The Game's"] }, { "line", L["Line"] }, { "soft", L["Soft Edge"] } },
			found.border.choices)
		assert.same({ 0, 100, 5, L["%d %%"] }, { found.opacity.min, found.opacity.max, found.opacity.step, found.opacity.format })
		assert.same({ 1, 4, 1 }, { found.borderWidth.min, found.borderWidth.max, found.borderWidth.step })
		assert.is_false(found.fill.sub)
		assert.is_true(found.color.sub)
		assert.is_true(found.borderWidth.sub)
	end)

	it("name the colour choices of a text and of a timer each in their own words", function()
		local text = byKey(LookControls.Settings(LookParts.Spec("text")))
		assert.same({ { "game", L["The Game's Colors"] }, { "own", L["Own Color"] } }, text.colorMode.choices)
		assert.equals("checkbox", text.plate.kind)
		local timer = byKey(LookControls.Settings(LookParts.Spec("timer")))
		assert.same({ { "own", L["Own Color"] }, { "time", L["By Time Left"] } }, timer.colorMode.choices)
		assert.same({ { "bar", L["Bar"] }, { "seconds", L["Seconds"] } }, timer.kind.choices)
		local list = byKey(LookControls.Settings(LookParts.Spec("list")))
		assert.same({ { "down", L["At the Top"] }, { "up", L["At the Bottom"] } }, list.direction.choices)
		assert.same({ 0, 5, 0.1, L["%.1f s"] }, { list.fade.min, list.fade.max, list.fade.step, list.fade.format })
	end)

	it("take an element's own ranges, keys, labels, steps and formats", function()
		local spec = LookParts.Spec("text", { ranges = { size = { 8, 20 } }, only = { "size", "style" } })
		local settings = LookControls.Settings(spec, { labels = { size = "Name Size" }, steps = { size = 2 }, formats = { size = "%d px" },
			skip = { style = true } })
		assert.equals(1, #settings)
		assert.same({ "Name Size", 8, 20, 2, "%d px" },
			{ settings[1].label, settings[1].min, settings[1].max, settings[1].step, settings[1].format })
	end)

	it("grey a control that does nothing with the part as it is", function()
		local found = byKey(LookControls.Settings(LookParts.Spec("box")))
		assert.is_false(found.color.active({ fill = "game", border = "none" }))
		assert.is_true(found.color.active({ fill = "color", border = "none" }))
		assert.is_false(found.borderOpacity.active({ fill = "color", border = "soft" }))
	end)

	describe("built", function()
		local parent, part, saved, controls, updating

		before_each(function()
			parent = _G.CreateFrame("Frame")
			part = { fill = "none", color = "000000", opacity = 60, border = "none", borderColor = "ffffff", borderWidth = 1, borderOpacity = 50 }
			saved = {}
			updating = false
			local y
			controls, y = LookControls.Build(parent, LookControls.Settings(LookParts.Spec("box")), -4, {
				get = function(setting)
					return part[setting.key]
				end,
				set = function(setting, value)
					part[setting.key] = value
					saved[#saved + 1] = setting.key .. "=" .. tostring(value)
				end,
				updating = function()
					return updating
				end,
				part = function()
					return part
				end,
			})
			assert.equals(-4 - 50 - 30 - 46 - 50 - 30 - 46 - 46, y)
			for _, control in ipairs(controls) do
				control.update()
			end
		end)

		local function control(key)
			for _, item in ipairs(controls) do
				if item.setting.key == key then
					return item
				end
			end
		end

		it("place each one under the one before, the ones under another further in", function()
			assert.same({ "TOPLEFT", 4, -4 }, control("fill").label.points[1])
			assert.same({ "TOPLEFT", 24, -60 }, control("color").label.points[1])
		end)

		it("save a choice, a number on its step and a colour", function()
			Loader.ui.OpenMenu(control("fill").choice).entries[3].setSelected("color")
			control("opacity").slider.callbacks.OnValueChanged[1](nil, 42.4)
			control("color").swatch.scripts.OnClick()
			Loader.ui.colorPicker:Pick(1, 0, 0)
			assert.same({ "fill=color", "opacity=40", "color=ff0000" }, saved)
			Loader.ui.colorPicker:Cancel()
			assert.equals("000000", part.color)
		end)

		it("save nothing while the window fills its controls", function()
			updating = true
			control("opacity").slider.callbacks.OnValueChanged[1](nil, 80)
			assert.same({}, saved)
		end)

		it("show the values, greyed where they do nothing", function()
			local slider = control("opacity").slider
			assert.same({ 60, 0, 100, 20 }, { slider.value, slider.range[1], slider.range[2], slider.range[3] })
			assert.equals("60 %", control("opacity").value.text)
			assert.equals("GameFontDisable", control("opacity").label.fontObject)
			assert.is_false(control("color").swatch.enabled)
			part.fill = "color"
			for _, item in ipairs(controls) do
				item.update()
			end
			assert.equals("GameFontHighlight", control("opacity").label.fontObject)
			assert.is_true(control("color").swatch.enabled)
		end)
	end)

	it("make a checkbox, a header and a text box, with a setting's own get, set and label", function()
		local parent = _G.CreateFrame("Frame")
		local value, label = true, "First"
		local access = {
			get = function()
				return "unused"
			end,
			set = function() end,
			updating = function()
				return false
			end,
			enabled = function()
				return true
			end,
		}
		local check = LookControls.Create(parent, {
			kind = "checkbox", key = "on",
			label = function()
				return label
			end,
			get = function()
				return value
			end,
			set = function(new)
				value = new
			end,
		}, -4, access)
		check.update()
		assert.equals("First", check.label.text)
		assert.is_true(check.check.checked)
		check.check:SetChecked(false)
		check.check.scripts.OnClick(check.check)
		assert.is_false(value)
		label = "Second"
		check.update()
		assert.equals("Second", check.label.text)
		local header = LookControls.Create(parent, { kind = "header", label = "Group" }, -40, access)
		assert.equals("Group", header.text.text)
		local box = LookControls.Create(parent, { kind = "text", key = "template", label = "Text", maxLetters = 10, note = "{a}: one" },
			-80, access)
		assert.equals("|cffffffff{a}|r: one", box.note.text)
		assert.is_true(box.height > LookControls.HEIGHT.text)
	end)
end)
