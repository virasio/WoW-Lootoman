local _, ns = ...
local Compat = ns.Compat

-- The sparkles of gathering highlights: one look for every kind of object, in
-- the default UI's gold or the player's colour, and light: six small stars that light up at random
-- points around the object and fade, nothing else. The game's own art, the
-- cooldown "bling" star, blended additively.
--
-- The effect is one frame, made when highlights start. While an object
-- sparkles it hangs on the object's nameplate, a little below it, where the
-- object is (the distance is the one Forever Loot Sparkles - Herbs & Ores
-- found); it follows the plate and its scale, keeps its own alpha, and our
-- frame is not protected, so this is allowed in combat too. The plate's own
-- frame stays invisible under it, so an object shows no bar or name from the
-- game, and is shown again when the sparkles leave. On a corpse's plate
-- (whole) everything else on it goes invisible too: a nameplate addon draws a
-- unit's whole plate there, its health bar and name over our label; what is
-- protected is left alone. Each frame gets back the alpha its owner last gave
-- it.
--
-- How bright: in reach the player's intensity, out of reach about 60 % of
-- it, not usable yet about 30 %. A new state shows only once it has held for a moment,
-- so the sparkles don't flicker at the edge of reach (Lueur's lesson), and
-- the brightness fades to it.
--
-- Above the stars, at the plate's centre, a label may show the object's
-- icon (the cursor the game would show over it) and its name beside it, as
-- Lueur does: our own, as the game's icon stays off over a sparkling object
-- (GameSettings) and the plate's own frame, which holds the game's name, is
-- invisible. The label is a child of the effect, so it shows and goes with
-- the stars, but its alpha is its own (the look's opacity for it), not the
-- stars' intensity or state. The name may be a secret value: it goes only to
-- SetText, and the plates are anchored to the text's edges, not sized from
-- its width.
--
-- On an object's plate, what other addons hang there is not looked at: a
-- nameplate addon draws at most an icon on an object's plate, and another
-- addon that lights objects simply shows beside the stars.
ns.Highlights = ns.Highlights or {}
local Sparkles = {}
ns.Highlights.Sparkles = Sparkles

Sparkles.GOLD = { 1, 0.82, 0 }
Sparkles.STAR = [[Interface\Cooldown\star4]]
Sparkles.SIZE = 72
Sparkles.OFFSET = -45
Sparkles.STARS = 6
Sparkles.ALPHA = { ready = 1, far = 0.6, locked = 0.3 }
Sparkles.HOLD = 0.15
Sparkles.FADE = 0.25
-- The label's icon, about the size of the game's own.
Sparkles.ICON = 24

local effect
-- The frames hidden under the sparkles, each with the alpha to give back,
-- and whether we are setting an alpha ourselves.
local veiled, ours = {}, false
local hooked = setmetatable({}, { __mode = "k" })

-- The owner sets the alpha again (the game's nameplate code, a nameplate
-- addon): it is kept for later, and the frame stays hidden.
local function keepVeiled(frame, alpha)
	if veiled[frame] ~= nil and not ours then
		veiled[frame] = alpha
		if alpha ~= 0 then
			ours = true
			frame:SetAlpha(0)
			ours = false
		end
	end
end

local function unveil()
	local frames = veiled
	veiled = {}
	for frame, alpha in pairs(frames) do
		frame:SetAlpha(alpha)
	end
end

local function hide(frame)
	if veiled[frame] ~= nil then
		return
	end
	if not hooked[frame] then
		hooked[frame] = true
		hooksecurefunc(frame, "SetAlpha", keepVeiled)
	end
	veiled[frame] = frame:GetAlpha() or 1
	ours = true
	frame:SetAlpha(0)
	ours = false
end

-- The plate's own frame, and with whole every other frame on it but ours
-- and the protected ones.
local function veil(plate, whole)
	unveil()
	if type(plate) ~= "table" then
		return
	end
	local unitFrame = plate.UnitFrame
	if type(unitFrame) == "table" and unitFrame.SetAlpha then
		hide(unitFrame)
	end
	if whole and plate.GetChildren then
		for _, child in ipairs({ plate:GetChildren() }) do
			if child ~= effect and type(child) == "table" and child.SetAlpha and not child:IsProtected() then
				hide(child)
			end
		end
	end
end

local random = math.random

-- A star starts again somewhere around the centre, faster when in reach.
local function respawn(star, state)
	local radius = Sparkles.SIZE * 0.4
	local angle = random() * 2 * math.pi
	local distance = radius * math.sqrt(random())
	star.x, star.y = math.cos(angle) * distance, math.sin(angle) * distance
	star.age = -random() * 0.6
	star.life = (0.7 + random() * 0.6) * (state == "ready" and 0.8 or 1)
	star.size = 10 + random() * 10
end

local function animate(frame, elapsed)
	-- A new state, once it has held.
	if frame.pending then
		frame.pendingFor = frame.pendingFor + elapsed
		if frame.pendingFor >= Sparkles.HOLD then
			frame.state, frame.pending = frame.pending, nil
		end
	end
	local target = Sparkles.ALPHA[frame.state] or 1
	local step = elapsed / Sparkles.FADE
	frame.level = frame.level + math.max(-step, math.min(step, target - frame.level))
	frame:SetAlpha(frame.level * (frame.intensity or 1))

	for _, star in ipairs(frame.stars) do
		star.age = star.age + elapsed
		if star.age >= star.life then
			respawn(star, frame.state)
		end
		local t = math.max(0, star.age) / star.life
		local size = star.size * (0.5 + t * 0.7)
		star:SetSize(size, size)
		star:ClearAllPoints()
		star:SetPoint("CENTER", frame, "CENTER", star.x, star.y)
		star:SetAlpha(star.age > 0 and math.sin(math.pi * t) or 0)
	end
end

-- The label over the stars, at the plate's centre: the plate under the icon
-- and the name together, a frame laid around both by anchors (the name may
-- be a secret value, so nothing is measured); over it, the name in the
-- game's normal font and the icon, on a frame of their own, so the plate
-- never covers them.
function Sparkles.CreateLabel(frame)
	local label = CreateFrame("Frame", nil, frame)
	label:SetSize(1, 1)
	label:SetPoint("CENTER", frame, "CENTER", 0, -Sparkles.OFFSET)
	label:SetIgnoreParentAlpha(true)
	label.plate = CreateFrame("Frame", nil, label)
	label.plate:SetFrameLevel(label:GetFrameLevel() + 1)
	local front = CreateFrame("Frame", nil, label)
	front:SetAllPoints(label)
	front:SetFrameLevel(label:GetFrameLevel() + 2)
	label.front = front
	label.name = front:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	label.icon = front:CreateTexture(nil, "OVERLAY")
	label.icon:SetSize(Sparkles.ICON, Sparkles.ICON)
	label:Hide()
	frame.label = label
	return label
end

-- The plate under the label: around the icon and the name together, as far
-- as the wider (above or below the icon) or the taller (beside it) of the
-- two reaches. The name's width is read only when the client lets it read
-- it: in a fight it may keep the target's name secret, and then the plate
-- goes by the name. Returns whether it went by the icon's width.
local function placePlate(label, look, hasIcon, hasName)
	local plate, icon, name = label.plate, label.icon, label.name
	plate:ClearAllPoints()
	if hasName and hasIcon then
		local place = look.name.place
		if place == "below" or place == "above" then
			local width = name:GetStringWidth()
			local iconWider = not Compat.IsSecret(width) and look.icon.size + 8 > width + 12
			if place == "below" then
				plate:SetPoint("TOP", icon, "TOP", 0, 4)
				plate:SetPoint("BOTTOM", name, "BOTTOM", 0, -4)
			else
				plate:SetPoint("TOP", name, "TOP", 0, 4)
				plate:SetPoint("BOTTOM", icon, "BOTTOM", 0, -4)
			end
			if iconWider then
				plate:SetPoint("LEFT", icon, "LEFT", -4, 0)
				plate:SetPoint("RIGHT", icon, "RIGHT", 4, 0)
			else
				plate:SetPoint("LEFT", name, "LEFT", -6, 0)
				plate:SetPoint("RIGHT", name, "RIGHT", 6, 0)
			end
			return iconWider
		end
		if place == "left" then
			plate:SetPoint("LEFT", name, "LEFT", -6, 0)
			plate:SetPoint("RIGHT", icon, "RIGHT", 4, 0)
		else
			plate:SetPoint("LEFT", icon, "LEFT", -4, 0)
			plate:SetPoint("RIGHT", name, "RIGHT", 6, 0)
		end
		-- The text's size is its height: a plain number, never secret.
		local tallest = look.text.size > look.icon.size and name or icon
		plate:SetPoint("TOP", tallest, "TOP", 0, 4)
		plate:SetPoint("BOTTOM", tallest, "BOTTOM", 0, -4)
	elseif hasName then
		plate:SetPoint("TOPLEFT", name, "TOPLEFT", -6, 4)
		plate:SetPoint("BOTTOMRIGHT", name, "BOTTOMRIGHT", 6, -4)
	else
		plate:SetPoint("TOPLEFT", icon, "TOPLEFT", -4, 4)
		plate:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 4, -4)
	end
	return nil
end

-- How a label is laid out in a highlights' look (Looks.lua, as it is drawn):
-- the icon's size and its height above the stars; the name under the icon
-- (or above it, at the label's centre), or beside it (the icon at the
-- centre), its gap away; the name's text, with a plate close around it when
-- it asks; the plate under both. hasIcon, hasName: what shows.
function Sparkles.Layout(label, look, hasIcon, hasName)
	local LookDraw = ns.LookDraw
	label:ClearAllPoints()
	label:SetPoint("CENTER", label:GetParent(), "CENTER", 0, -Sparkles.OFFSET + look.icon.height)
	label.icon:SetSize(look.icon.size, look.icon.size)
	label.icon:ClearAllPoints()
	label.name:ClearAllPoints()
	LookDraw.Text(label.name, look.text, nil, { platePad = { 4, 2 } })
	local place, gap = look.name.place, look.name.gap
	if hasName and hasIcon then
		if place == "below" or place == "above" then
			label.name:SetPoint("CENTER", label, "CENTER", 0, 0)
			if place == "below" then
				label.icon:SetPoint("BOTTOM", label.name, "TOP", 0, gap)
			else
				label.icon:SetPoint("TOP", label.name, "BOTTOM", 0, -gap)
			end
		else
			label.icon:SetPoint("CENTER", label, "CENTER", 0, 0)
			if place == "left" then
				label.name:SetPoint("RIGHT", label.icon, "LEFT", -gap, 0)
			else
				label.name:SetPoint("LEFT", label.icon, "RIGHT", gap, 0)
			end
		end
	elseif hasName then
		label.name:SetPoint("CENTER", label, "CENTER", 0, 0)
	else
		label.icon:SetPoint("CENTER", label, "CENTER", 0, 0)
	end
	label.iconWider = placePlate(label, look, hasIcon, hasName)
	LookDraw.Box(label.plate, look.plate, { onHolder = true })
	label.plate:SetShown(look.plate.fill ~= "none" or look.plate.border ~= "none")
	LookDraw.TextShown(label.name, hasName)
	label.icon:SetShown(hasIcon)
	label:SetAlpha(look.label.opacity / 100)
end

-- The effect frame, made once, out of combat (the module's start).
function Sparkles.Create()
	if effect then
		return effect
	end
	local gold = Sparkles.GOLD
	effect = CreateFrame("Frame", nil, UIParent)
	effect:SetSize(Sparkles.SIZE, Sparkles.SIZE)
	effect:Hide()
	effect.stars = {}
	for index = 1, Sparkles.STARS do
		local star = effect:CreateTexture(nil, "ARTWORK")
		star:SetTexture(Sparkles.STAR)
		star:SetBlendMode("ADD")
		star:SetVertexColor(gold[1], gold[2], gold[3])
		respawn(star, "ready")
		effect.stars[index] = star
	end
	effect.state, effect.level, effect.pendingFor = "ready", 0, 0
	Sparkles.CreateLabel(effect)
	effect:SetScript("OnUpdate", animate)
	return effect
end

-- What the label shows. shown: nil for nothing, else { look = a highlights'
-- look as it is drawn, name, hasName }: the icon when the target has a
-- cursor; the name, when the look asks for it and the target has one; laid
-- out as the look says (Sparkles.Layout). The sparkles are shown again on
-- every tick: the label is laid out again only when the look (the same
-- table until a look changes) or what shows has changed.
function Sparkles.Label(shown)
	local label = Sparkles.Create().label
	if not shown then
		label:Hide()
		return
	end
	local hasIcon = Compat.SetSoftInteractCursor(label.icon) == true
	local hasName = shown.hasName == true
	if hasName then
		label.name:SetText(shown.name)
	end
	if label.laidLook ~= shown.look or label.laidIcon ~= hasIcon or label.laidName ~= hasName then
		Sparkles.Layout(label, shown.look, hasIcon, hasName)
		label.laidLook, label.laidIcon, label.laidName = shown.look, hasIcon, hasName
	elseif label.iconWider ~= nil then
		-- Another name under or over the icon: the plate as wide as the wider
		-- of the two, placed again only when that changes.
		local width = label.name:GetStringWidth()
		local iconWider = not Compat.IsSecret(width) and shown.look.icon.size + 8 > width + 12
		if iconWider ~= label.iconWider then
			label.iconWider = placePlate(label, shown.look, hasIcon, hasName)
		end
	end
	label:SetShown(hasIcon or hasName)
end

-- The sparkles on this plate, in this state ("ready", "far", "locked"), with
-- the label look gives (Sparkles.Label). stars: { intensity (0 to 1), color
-- = { r, g, b } }, full and gold without it. whole: a corpse's plate, where
-- everything else on it is hidden too. A new plate starts faint and
-- brightens; a new state waits until it has held.
function Sparkles.Show(plate, state, look, stars, whole)
	local frame = Sparkles.Create()
	frame.intensity = stars and stars.intensity or 1
	local color = stars and stars.color or Sparkles.GOLD
	for _, star in ipairs(frame.stars) do
		star:SetVertexColor(color[1], color[2], color[3])
	end
	if frame.plate ~= plate or frame.whole ~= (whole == true) then
		Sparkles.Hide()
		frame.plate, frame.whole = plate, whole == true
		frame:SetParent(plate)
		frame:ClearAllPoints()
		frame:SetPoint("CENTER", plate, "CENTER", 0, Sparkles.OFFSET)
		frame:SetIgnoreParentAlpha(true)
		veil(plate, whole)
		frame.state, frame.pending, frame.level = state, nil, 0
		frame:Show()
	elseif state ~= frame.state then
		if frame.pending ~= state then
			frame.pending, frame.pendingFor = state, 0
		end
	else
		frame.pending = nil
	end
	Sparkles.Label(look)
end

-- The sparkles leave, and the plate's own frame shows again.
function Sparkles.Hide()
	unveil()
	if effect and effect.plate then
		effect:Hide()
		effect:ClearAllPoints()
		effect:SetParent(UIParent)
		effect.plate, effect.whole = nil, nil
	end
end

-- The plate the sparkles hang on now, and their state, for tests.
function Sparkles.Current()
	return effect and effect.plate, effect and effect.state
end
