local _, ns = ...
local LookParts = ns.LookParts

-- Draws the parts of a look (Core/LookParts.lua) on Lootoman's own frames:
-- a box behind a frame, a text's look, an icon's size. Everything is made
-- the first time it is needed and kept on the frame; drawing again with the
-- same values changes nothing.
--
-- A box lies behind its holder's rect:
--   fill "none": nothing; "color": the colour at its opacity; "game": the
--     game's own background, the windows' flat one on a window (where =
--     "window") and the tooltip's dark one elsewhere.
--   border "none"; "game": the game's own edge, the window frame with its
--     title bar on a window and the tooltip's elsewhere; "line": four thin
--     edges in their colour, width and opacity; "soft": the
--     fill reaches past the rect by its margin and fades out there, round at
--     the corners (nine pieces of one texture of Lootoman's own,
--     Art/Fade.tga: white, its alpha falling off smoothly from its centre to
--     its edges; each corner takes a quarter of it and each edge a strip of
--     half of it, stretched to the margin). A soft edge with the game's fill
--     fades in black.
-- options: where ("window" or nil); margin, how far a soft edge reaches
-- past the rect (default 8); pad, how far a fill without a soft edge reaches
-- past it (default 0), and the line or the tooltip's edge with it: they lie
-- inside the edge of the fill, so whatever the rect holds stays inside them;
-- level, the frame level under the holder's content;
-- nineSlice and flat, a window's own NineSlice and flat background to use
-- for its game border and its game fill; onHolder,
-- to draw on the holder itself rather than on a frame behind it (a row,
-- whose own textures then stay over its box).
local LookDraw = {}
ns.LookDraw = LookDraw

LookDraw.FADE = [[Interface\AddOns\Lootoman\Art\Fade]]
LookDraw.MARGIN = 8
-- The game's layouts and atlases (Blizzard_SharedXML's NineSliceLayouts).
LookDraw.WINDOW_LAYOUT = "ButtonFrameTemplateNoPortrait"
LookDraw.TOOLTIP_LAYOUT = "TooltipDefaultLayout"
LookDraw.TOOLTIP_CENTER = "Tooltip-NineSlice-Center"

-- Each soft piece and its texture coordinates (left, right, top, bottom).
local PIECES = {
	center = { 0.49, 0.51, 0.49, 0.51 },
	top = { 0.49, 0.51, 0, 0.5 },
	bottom = { 0.49, 0.51, 0.5, 1 },
	left = { 0, 0.5, 0.49, 0.51 },
	right = { 0.5, 1, 0.49, 0.51 },
	topLeft = { 0, 0.5, 0, 0.5 },
	topRight = { 0.5, 1, 0, 0.5 },
	bottomLeft = { 0, 0.5, 0.5, 1 },
	bottomRight = { 0.5, 1, 0.5, 1 },
}
LookDraw.PIECES = PIECES
local CORNERS = { "topLeft", "topRight", "bottomLeft", "bottomRight" }
local EDGES = { { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }

-- The frame that holds a box's pieces, under the holder's content.
local function boxFrame(holder, options)
	if options.onHolder then
		return holder
	end
	local box = holder.lookBox
	if box then
		return box
	end
	box = CreateFrame("Frame", nil, holder)
	box:SetAllPoints(holder)
	box:SetFrameLevel(options.level or holder:GetFrameLevel())
	holder.lookBox = box
	return box
end

-- The nine soft pieces, around the box frame's rect.
local function softPieces(box)
	if box.pieces then
		return box.pieces
	end
	local pieces = {}
	for name, coords in pairs(PIECES) do
		local piece = box:CreateTexture(nil, "BACKGROUND", nil, -2)
		piece:SetTexture(LookDraw.FADE)
		piece:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
		pieces[name] = piece
	end
	pieces.center:SetAllPoints(box)
	pieces.top:SetPoint("BOTTOMLEFT", box, "TOPLEFT")
	pieces.top:SetPoint("BOTTOMRIGHT", box, "TOPRIGHT")
	pieces.bottom:SetPoint("TOPLEFT", box, "BOTTOMLEFT")
	pieces.bottom:SetPoint("TOPRIGHT", box, "BOTTOMRIGHT")
	pieces.left:SetPoint("TOPRIGHT", box, "TOPLEFT")
	pieces.left:SetPoint("BOTTOMRIGHT", box, "BOTTOMLEFT")
	pieces.right:SetPoint("TOPLEFT", box, "TOPRIGHT")
	pieces.right:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT")
	pieces.topLeft:SetPoint("BOTTOMRIGHT", box, "TOPLEFT")
	pieces.topRight:SetPoint("BOTTOMLEFT", box, "TOPRIGHT")
	pieces.bottomLeft:SetPoint("TOPRIGHT", box, "BOTTOMLEFT")
	pieces.bottomRight:SetPoint("TOPLEFT", box, "BOTTOMRIGHT")
	box.pieces = pieces
	return pieces
end

local function showPieces(box, shown)
	for _, piece in pairs(box.pieces or {}) do
		piece:SetShown(shown)
	end
end

-- The plain fill: one texture over the rect, reaching past it by pad.
local function plainFill(box, pad)
	if not box.plain then
		box.plain = box:CreateTexture(nil, "BACKGROUND", nil, -2)
	end
	box.plain:ClearAllPoints()
	box.plain:SetPoint("TOPLEFT", box, "TOPLEFT", -pad, pad)
	box.plain:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", pad, -pad)
	return box.plain
end

-- The game's flat background of its windows.
local function windowFill(box)
	if not box.flat then
		box.flat = CreateFrame("Frame", nil, box, "FlatPanelBackgroundTemplate")
		box.flat:SetAllPoints(box)
		box.flat:SetFrameLevel(box:GetFrameLevel())
	end
	return box.flat
end

-- A NineSlice frame with one of the game's layouts.
local function nineSlice(box, layout)
	if not box.edge then
		box.edge = CreateFrame("Frame", nil, box, "NineSlicePanelTemplate")
	end
	if box.edgeLayout ~= layout then
		NineSliceUtil.ApplyLayoutByName(box.edge, layout)
		box.edgeLayout = layout
	end
	return box.edge
end

-- How far each corner lies from the rect's own when it reaches pad past it.
local OUT = { TOPLEFT = { -1, 1 }, TOPRIGHT = { 1, 1 }, BOTTOMLEFT = { -1, -1 }, BOTTOMRIGHT = { 1, -1 } }

-- The four thin edges of a line border, inside the rect reaching pad past
-- the holder's.
local function lineEdges(box, pad)
	if not box.lines then
		box.lines = {}
		for index in ipairs(EDGES) do
			local edge = box:CreateTexture(nil, "BORDER")
			edge.horizontal = index <= 2
			box.lines[index] = edge
		end
	end
	for index, side in ipairs(EDGES) do
		local edge = box.lines[index]
		edge:ClearAllPoints()
		for _, point in ipairs(side) do
			edge:SetPoint(point, box, point, OUT[point][1] * pad, OUT[point][2] * pad)
		end
	end
	return box.lines
end

-- Draws a box (a part of the kind "box", every key filled: LookParts.Merge)
-- behind holder. Returns the frame that holds its pieces.
function LookDraw.Box(holder, part, options)
	options = options or {}
	local box = boxFrame(holder, options)
	local window = options.where == "window"
	local soft = part.border == "soft" and part.fill ~= "none"
	local alpha = part.opacity / 100
	local pad = options.pad or 0
	-- The fill.
	local color = part.fill == "color" and part.color or "000000"
	if soft then
		local pieces = softPieces(box)
		local margin = options.margin or LookDraw.MARGIN
		pieces.top:SetHeight(margin)
		pieces.bottom:SetHeight(margin)
		pieces.left:SetWidth(margin)
		pieces.right:SetWidth(margin)
		for _, name in ipairs(CORNERS) do
			pieces[name]:SetSize(margin, margin)
		end
		local r, g, b = LookParts.RGBA(color)
		for _, piece in pairs(pieces) do
			piece:SetVertexColor(r, g, b)
			piece:SetAlpha(alpha)
		end
		showPieces(box, true)
	else
		showPieces(box, false)
	end
	if part.fill == "color" and not soft then
		local plain = plainFill(box, pad)
		plain:SetColorTexture(LookParts.RGBA(part.color, part.opacity))
		plain:SetAlpha(1)
		plain:Show()
	elseif part.fill == "game" and not soft and not window then
		local plain = plainFill(box, pad)
		plain:SetAtlas(LookDraw.TOOLTIP_CENTER)
		plain:SetVertexColor(1, 1, 1)
		plain:SetAlpha(alpha)
		plain:Show()
	elseif box.plain then
		box.plain:Hide()
	end
	if part.fill == "game" and window and not soft then
		local flat = options.flat or windowFill(box)
		flat:SetAlpha(alpha)
		flat:Show()
	elseif options.flat then
		options.flat:Hide()
	elseif box.flat then
		box.flat:Hide()
	end
	-- The border.
	local edge = options.nineSlice
	if part.border == "game" then
		if not edge then
			edge = nineSlice(box, window and LookDraw.WINDOW_LAYOUT or LookDraw.TOOLTIP_LAYOUT)
			-- The tooltip's layout has a centre of its own: the fill above
			-- draws the background.
			if type(edge.Center) == "table" then
				edge.Center:Hide()
			end
			edge:ClearAllPoints()
			edge:SetPoint("TOPLEFT", box, "TOPLEFT", -pad, pad)
			edge:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", pad, -pad)
		end
		edge:Show()
	elseif edge then
		edge:Hide()
	end
	if box.edge and box.edge ~= edge then
		box.edge:Hide()
	end
	if part.border == "line" then
		local r, g, b = LookParts.RGBA(part.borderColor)
		for _, line in ipairs(lineEdges(box, pad)) do
			line:SetColorTexture(r, g, b, part.borderOpacity / 100)
			if line.horizontal then
				line:SetHeight(part.borderWidth)
			else
				line:SetWidth(part.borderWidth)
			end
			line:Show()
		end
	elseif box.lines then
		for _, line in ipairs(box.lines) do
			line:Hide()
		end
	end
	if not options.onHolder then
		box:Show()
	end
	return box
end

-- How far a box's drawing reaches past its holder's rect: the soft edge's
-- margin, a plain fill's pad, or nothing.
function LookDraw.Reach(part, options)
	options = options or {}
	if part.fill == "none" then
		return 0
	elseif part.border == "soft" then
		return options.margin or LookDraw.MARGIN
	end
	return options.pad or 0
end

-- Draws a text's look (a part of the kind "text", every key filled) on a
-- font string. gameColor: { r, g, b }, the colour the game gives it (an
-- item's quality, a class), used with colorMode "game"; without one the text
-- keeps the colour it has. options.platePad: the plate's room around the
-- text, { x, y } (default { 3, 1 }).
function LookDraw.Text(fontString, part, gameColor, options)
	options = options or {}
	if not fontString.lookFont then
		fontString.lookFont = fontString:GetFont()
		-- Its own colour, for the game's colours again after one of the look's.
		fontString.lookColor = { fontString:GetTextColor() }
	end
	local style = LookParts.STYLES[part.style] or LookParts.STYLES.none
	if fontString.lookFont then
		fontString:SetFont(fontString.lookFont, part.size, style.flags)
	end
	if style.shadow then
		fontString:SetShadowOffset(1, -1)
		fontString:SetShadowColor(0, 0, 0, 1)
	else
		fontString:SetShadowOffset(0, 0)
	end
	if part.colorMode == "own" then
		fontString:SetTextColor(LookParts.RGBA(part.color))
	elseif gameColor then
		fontString:SetTextColor(gameColor[1], gameColor[2], gameColor[3])
	elseif fontString.lookColor and fontString.lookColor[1] then
		fontString:SetTextColor(fontString.lookColor[1], fontString.lookColor[2], fontString.lookColor[3])
	end
	fontString.lookPlateOn = part.plate
	if part.plate then
		local plate = fontString.lookPlate
		if not plate then
			plate = fontString:GetParent():CreateTexture(nil, "BACKGROUND", nil, 1)
			fontString.lookPlate = plate
		end
		local pad = options.platePad or { 3, 1 }
		plate:ClearAllPoints()
		plate:SetPoint("TOPLEFT", fontString, "TOPLEFT", -pad[1], pad[2])
		plate:SetPoint("BOTTOMRIGHT", fontString, "BOTTOMRIGHT", pad[1], -pad[2])
		plate:SetColorTexture(LookParts.RGBA(part.plateColor, part.plateOpacity))
		plate:SetShown(fontString:IsShown())
	elseif fontString.lookPlate then
		fontString.lookPlate:Hide()
	end
end

-- A text's plate follows its text: shown with it, hidden with it.
function LookDraw.TextShown(fontString, shown)
	fontString:SetShown(shown)
	if fontString.lookPlate then
		fontString.lookPlate:SetShown(shown and fontString.lookPlateOn == true)
	end
end

-- An icon's size (a part of the kind "icon"), for a texture of it.
function LookDraw.Icon(texture, part)
	texture:SetSize(part.size, part.size)
end
