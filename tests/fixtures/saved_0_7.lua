-- Saved data as version 0.7 writes it: LootomanDB at account schema 4 and
-- LootomanCharDB at character schema 2.
--
-- - Profiles: Default; Raid (the Glass look, the loot rolls turned off, the
--   highlights' name larger with a backdrop); Solo (rolling in the Loot
--   Rolls window, its background at 40 % without its border, the same
--   highlights as Raid); Party (the same window as Solo; the icon alone above
--   a sparkling object, quieter green stars).
-- - Feed looks: Default untouched; Glass, rows, its rows with a background
--   and a border, a larger outlined name, the amount with a background, the
--   background behind the rows on at 40 % in a blue, without its fade; Plain,
--   icons, the owned count shown smaller with a background, filling to the
--   left.
-- - The character kept the Loot Rolls window's place and height.
--
-- Made-up names. Every later version must load it: never change it, add a
-- fixture for each new schema. Returns fresh tables on each call.
return function()
	return {
		LootomanDB = {
			schema = 4,
			profiles = {
				Default = {},
				Raid = {
					modules = {
						LootFeed = { look = "Glass" },
						Rolls = { enabled = false },
						Highlights = { textSize = 14, textStyle = "backdrop" },
					},
				},
				Solo = {
					modules = {
						Rolls = { hideGameFrames = true, windowOpacity = 40, windowBorder = false },
						Highlights = { textSize = 14, textStyle = "backdrop" },
					},
				},
				Party = {
					modules = {
						Rolls = { windowOpacity = 40, windowBorder = false, ninja = true },
						Highlights = { label = "icon", intensity = 60, starColor = "00ff00" },
					},
				},
			},
			profileKeys = { ["Tester-Realm"] = "Raid", ["Healer-Realm"] = "Solo" },
			global = { debug = false },
			sections = {
				feedLooks = {
					Default = { schema = 1, base = "large" },
					Glass = {
						schema = 1,
						base = "large",
						changes = {
							row = { background = true, color = "112233", opacity = 30, border = true, borderColor = "ff0000", borderWidth = 2 },
							name = { fontSize = 14, style = "outline" },
							amount = { background = true, color = "222222", opacity = 80 },
						},
						values = { background = true, backgroundColor = "336699", backgroundOpacity = 40, backgroundFade = false, maxRows = 8 },
					},
					Plain = {
						schema = 1,
						base = "icons",
						changes = { owned = { shown = true, fontSize = 9, background = true } },
						values = { direction = "left" },
					},
				},
				needRules = { schema = 1, classes = {} },
			},
		},
		LootomanCharDB = {
			schema = 2,
			sections = {
				minimap = { shown = true, angle = 200 },
				lootRolls = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 120, y = -300, height = 420 },
				rollHistory = { schema = 1, groups = {} },
			},
		},
	}
end
