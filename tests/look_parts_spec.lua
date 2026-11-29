local Loader = require("tests.helpers.loader")

describe("look parts", function()
	local LookParts

	before_each(function()
		LookParts = Loader.LoadAddon().LookParts
	end)

	it("give each kind's keys in their order, with a default for every one", function()
		for kind, order in pairs(LookParts.ORDER) do
			local spec = LookParts.Spec(kind)
			assert.same(order, spec.order)
			for _, key in ipairs(order) do
				assert.is_not_nil(LookParts.Default(spec, key), kind .. "." .. key)
				assert.is_true(LookParts.Valid(spec, key, LookParts.Default(spec, key)), kind .. "." .. key)
			end
		end
	end)

	it("take an element's own defaults, ranges, choices and keys", function()
		local spec = LookParts.Spec("text", {
			defaults = { size = 13, style = "outline" },
			ranges = { size = { 8, 20 } },
			only = { "size", "style" },
		})
		assert.same({ "size", "style" }, spec.order)
		assert.equals(13, LookParts.Default(spec, "size"))
		assert.equals("outline", LookParts.Default(spec, "style"))
		assert.is_true(LookParts.Valid(spec, "size", 20))
		assert.is_false(LookParts.Valid(spec, "size", 21))
		assert.is_false(LookParts.Valid(spec, "size", 7))
		-- A key the element does not offer is never valid: it keeps its default.
		assert.is_false(LookParts.Valid(spec, "plate", true))
		assert.equals(false, LookParts.Merge(spec, { plate = true }).plate)
		local box = LookParts.Spec("box", { choices = { border = { "none", "line" } } })
		assert.is_true(LookParts.Valid(box, "border", "line"))
		assert.is_false(LookParts.Valid(box, "border", "soft"))
	end)

	it("refuse what is not a kind's key or choice", function()
		assert.has_error(function()
			LookParts.Spec("ribbon")
		end)
		assert.has_error(function()
			LookParts.Spec("box", { only = { "shine" } })
		end)
		assert.has_error(function()
			LookParts.Spec("box", { choices = { border = { "dotted" } } })
		end)
	end)

	it("check each kind of value", function()
		local box = LookParts.Spec("box")
		assert.is_true(LookParts.Valid(box, "color", "1a2B3c"))
		assert.is_false(LookParts.Valid(box, "color", "1a2b3"))
		assert.is_false(LookParts.Valid(box, "color", 123456))
		assert.is_true(LookParts.Valid(box, "opacity", 0))
		assert.is_false(LookParts.Valid(box, "opacity", 101))
		assert.is_false(LookParts.Valid(box, "opacity", 0 / 0))
		assert.is_false(LookParts.Valid(box, "opacity", "50"))
		assert.is_true(LookParts.Valid(box, "fill", "game"))
		assert.is_false(LookParts.Valid(box, "fill", "GAME"))
		local text = LookParts.Spec("text")
		assert.is_true(LookParts.Valid(text, "plate", false))
		assert.is_false(LookParts.Valid(text, "plate", 1))
		assert.is_false(LookParts.Valid(text, "nothing", 1))
	end)

	it("keep only valid values that differ from the defaults", function()
		local spec = LookParts.Spec("box", { defaults = { fill = "game" } })
		assert.same({ opacity = 40, border = "line" },
			LookParts.Clean(spec, { fill = "game", opacity = 40, border = "line", borderWidth = 9, glitter = true, color = "zz0000" }))
		assert.is_nil(LookParts.Clean(spec, { fill = "game" }))
		assert.is_nil(LookParts.Clean(spec, "box"))
	end)

	it("fill a part's every key from its saved values and defaults", function()
		local spec = LookParts.Spec("timer")
		assert.same({ kind = "seconds", colorMode = "own", color = "ffd100" }, LookParts.Merge(spec, { kind = "seconds", colorMode = "rainbow" }))
		assert.same({ kind = "bar", colorMode = "own", color = "ffd100" }, LookParts.Merge(spec, nil))
	end)

	it("bring a typed number into its range", function()
		local spec = LookParts.Spec("place")
		assert.equals(200, LookParts.Clamp(spec, "scale", 400))
		assert.equals(50, LookParts.Clamp(spec, "scale", 10))
		assert.equals(120, LookParts.Clamp(spec, "scale", 120))
		assert.is_nil(LookParts.Clamp(spec, "drag", 1))
		assert.is_nil(LookParts.Clamp(spec, "scale", 0 / 0))
	end)

	it("say which keys do nothing with the others as they are", function()
		local box = LookParts.Spec("box")
		assert.is_false(LookParts.Active(box, { fill = "none", border = "none" }, "opacity"))
		assert.is_true(LookParts.Active(box, { fill = "game", border = "none" }, "opacity"))
		assert.is_false(LookParts.Active(box, { fill = "game", border = "none" }, "color"))
		assert.is_true(LookParts.Active(box, { fill = "color", border = "none" }, "color"))
		assert.is_false(LookParts.Active(box, { fill = "color", border = "soft" }, "borderWidth"))
		assert.is_true(LookParts.Active(box, { fill = "color", border = "line" }, "borderColor"))
		local text = LookParts.Spec("text")
		assert.is_false(LookParts.Active(text, { colorMode = "game", plate = false }, "color"))
		assert.is_true(LookParts.Active(text, { colorMode = "own", plate = false }, "color"))
		assert.is_false(LookParts.Active(text, { colorMode = "own", plate = false }, "plateOpacity"))
		assert.is_true(LookParts.Active(text, { colorMode = "own", plate = true }, "plateColor"))
		local timer = LookParts.Spec("timer")
		assert.is_false(LookParts.Active(timer, { colorMode = "time" }, "color"))
	end)

	it("give a colour with its opacity as the game takes it", function()
		local r, g, b, a = LookParts.RGBA("ff8000", 50)
		assert.same({ 1, 128 / 255, 0, 0.5 }, { r, g, b, a })
	end)
end)
