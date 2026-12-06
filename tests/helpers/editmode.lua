local UI = require("tests.mocks.UI")

-- A stand-in for LibEditMode 18 for frames of the loot rolls: it records
-- frames, fires its callbacks like the library (a "layout" callback runs at
-- once when the layout is already known), and gives each frame a selection
-- that is clicked to pick it. Drag(frame, point, x, y) is the library
-- dropping a frame; SetLayout, Fire("enter"), Fire("exit") play Edit Mode.
local EditModeHelper = {}

function EditModeHelper.New()
	local lib = { frames = {}, callbacks = {}, editing = false }
	-- Each frame gets its selection, as the library makes it: a child of the
	-- frame whose click picks the frame.
	lib.frameSelections = {}
	function lib:AddFrame(frame, callback, default, name)
		self.frames[frame] = { callback = callback, default = default, name = name }
		local selection = UI.NewFake(frame)
		-- As the game's template: its own strata and a high level.
		selection:SetFrameStrata("MEDIUM")
		selection:SetFrameLevel(1000)
		selection:SetScript("OnMouseDown", function(picked) picked.picked = true end)
		self.frameSelections[frame] = selection
	end
	function lib:RegisterCallback(event, callback)
		self.callbacks[event] = self.callbacks[event] or {}
		table.insert(self.callbacks[event], callback)
		if event == "layout" and self.layout then
			callback(self.layout, 1)
		end
	end
	function lib:IsInEditMode()
		return self.editing
	end
	function lib.Fire(event, ...)
		if event == "enter" or event == "exit" then
			lib.editing = event == "enter"
		end
		for _, callback in ipairs(lib.callbacks[event] or {}) do
			callback(...)
		end
	end
	function lib.SetLayout(name)
		lib.layout = name
		lib.Fire("layout", name, 1)
	end
	function lib.Drag(frame, point, x, y)
		frame:ClearAllPoints()
		frame:SetPoint(point, x, y)
		lib.frames[frame].callback(frame, lib.layout, point, x, y)
	end
	return lib
end

-- Installs it as LibStub's LibEditMode; returns it.
function EditModeHelper.Install()
	local lib = EditModeHelper.New()
	rawset(_G, "LibStub", function(name) return name == "LibEditMode" and lib or nil end)
	return lib
end

return EditModeHelper
