local Loader = require("tests.helpers.loader")
local SettingsAPI = require("tests.mocks.SettingsAPI")

-- Roll In: The Loot Rolls Window (Modules/Rolls/Rolls.lua): the game's roll
-- frames kept away, the rolls in the Loot Rolls window.

describe("hiding the game's roll frames", function()
	local ns, Test, settings

	local function start(saved, before)
		settings = SettingsAPI.Install()
		ns = Loader.LoadAddon({ gameType = "camelot", skip = {} })
		Test = ns.Compat.Test
		if before then
			before()
		end
		Loader.Start(ns, saved)
	end

	before_each(function()
		start()
	end)

	local function item(text)
		for _, found in ipairs(ns.SettingsPanel.main.items) do
			if found.text == text then
				return found
			end
		end
	end

	-- Every option of the loot rolls off, so the module stops.
	local function allOff()
		for _, key in ipairs({ "history", "panels", "liveWindow", "ninja" }) do
			ns.Storage:Set("Rolls", key, false)
		end
		ns.Modules:SetEnabled("RollFrames", false)
	end

	it("is a choice under the loot rolls' heading, the game's frames by default", function()
		local found = item("Roll In")
		assert.is_table(found)
		assert.equals("game", ns.Storage:Get("Rolls", "rollIn"))
		assert.is_nil(Test.state.gameFramesAway)
		assert.is_table(item("Loot Rolls"))
	end)

	it("keeps the game's roll frames away once, as the window is chosen and at the next start", function()
		ns.Storage:Set("Rolls", "rollIn", "window")
		assert.same({ 1, true }, { Test.state.gameFramesAway, ns.Rolls.Module.GameFramesAway() })
		ns.Storage:Set("Rolls", "rollIn", "window")
		ns.Rolls.Module.RedrawAll()
		assert.equals(1, Test.state.gameFramesAway)
		start({ LootomanDB = Test.state.saved.LootomanDB })
		assert.equals(1, Test.state.gameFramesAway)
	end)

	it("keeps the loot rolls on while the rolls are in the window, every other option off", function()
		ns.Storage:Set("Rolls", "rollIn", "window")
		allOff()
		assert.is_true(ns.Rolls.Module:IsActive())
	end)

	it("offers a reload when the game's frames are chosen again, after they went", function()
		ns.Storage:Set("Rolls", "rollIn", "window")
		ns.Storage:Set("Rolls", "rollIn", "game")
		local popup = settings.popups[#settings.popups]
		assert.same({ "GENERIC_CONFIRMATION", "The game's roll frames come back after a reload. Reload now?", "Reload" },
			{ popup.which, popup.data.text, popup.data.acceptText })
		popup.data.callback()
		assert.equals(1, Test.state.reloaded)
	end)

	it("greys the game frames' own options and hides the panels beside them while the rolls are in the window", function()
		local panels, after, move = item("Show Who Rolled What"), item("Open the Loot Rolls Window After Your Choice"),
			item("Move the Loot Roll Frames in Edit Mode")
		-- Under Roll In, further in.
		assert.same({ 48, 48, 48 }, { panels.indent, after.indent, move.indent })
		assert.same({ true, true, true }, { panels.region.enabled, after.region.enabled, move.region.enabled })
		ns.Storage:Set("Rolls", "rollIn", "window")
		assert.same({ false, false, false }, { panels.region.enabled, after.region.enabled, move.region.enabled })
		-- No frames to move: moving them stops.
		assert.is_false(ns.Modules:Get("RollFrames"):IsActive())
	end)

	it("asks for nothing when the frames never went", function()
		ns.Storage:Set("Rolls", "rollIn", "game")
		allOff()
		assert.is_false(ns.Rolls.Module:IsActive())
		assert.same({}, settings.popups)
	end)

	it("says so on a client whose roll frames it cannot hold back, and they stay", function()
		start(nil, function()
			Test.state.gameEvent = false
		end)
		ns.Storage:Set("Rolls", "rollIn", "window")
		assert.is_false(ns.Rolls.Module.GameFramesAway())
		assert.matches("cannot hold back", Test.state.printed[#Test.state.printed], 1, true)
	end)
end)
