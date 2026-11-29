-- The loot rolls have no switch: they run while any of their options is on.
-- Off turns every option off, so the module stops; On turns the history back
-- on, which starts it again.
local Rolls = {}

function Rolls.Off(ns)
	for _, key in ipairs({ "history", "panels", "liveWindow", "ninja" }) do
		ns.Storage:Set("Rolls", key, false)
	end
	ns.Storage:Set("Rolls", "rollIn", "game")
	ns.Modules:SetEnabled("RollFrames", false)
end

function Rolls.On(ns)
	ns.Storage:Set("Rolls", "history", true)
	ns.Storage:Set("Rolls", "panels", true)
	ns.Storage:Set("Rolls", "liveWindow", true)
	ns.Modules:SetEnabled("RollFrames", true)
end

return Rolls
