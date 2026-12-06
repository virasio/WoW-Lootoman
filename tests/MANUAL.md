# Manual tests

What the unit tests cannot cover: checks in the game, grouped by feature. Together they are the full regression. Before a release, run *Clients and start* and the checks of every feature the release adds or changes; a new feature adds its checks to its feature's section, or a new section.

**Setup for every round:**
- The branch under test checked out into `Interface/AddOns/Lootoman`. After TOC changes (files added or removed), restart the client; `/reload` is enough otherwise. The demos (`/ltm demo`, which lists them) exist only in this version from the repository, not in a released one.
- BugSack and BugGrabber on. After each section, open BugSack (`/bugsack`): no Lootoman errors and no `ADDON_ACTION_BLOCKED` or `ADDON_ACTION_FORBIDDEN` for Lootoman.
- The taint log on: `/console taintLog 1`, then `/reload`.
- On WoW Forever, a character with some gray items and some items above gray in the bags, a few free general slots, gold to buy a few cheap items, and a herb bag.
- At the end, `/reload` or log out, so the SavedVariables, BugGrabber's errors and `Logs/taint.log` are written; the game overwrites the log at the next start. Turn the taint log off with `/console taintLog 0` when done.

## Clients and start

Lootoman declares WoW Forever alone.

- [ ] **Loads.** Start WoW Forever. *Expected:* Lootoman is in the AddOns list, not marked out of date, and loads without errors.
- [ ] **Self-test.** `/ltm debug selftest`, then the full report in *Bug Report* (the minimap icon's menu).
  - *Expected:* in the chat only `All checks passed.` and where the full report is; in the report, every check `OK` (`Encode` included).
  - `Client …, interface 16001`.
  - `Saved data: schema 7`.
  - `Game Camelot` (or `Forever`, if the client renamed it), its own project number, `data set: Forever; locale: …`.
  - A `Bags:` line with every equipped bag (a profession bag shows its family; a herb bag in the reagent slot as `reagent 5 (…, family 32)`).
  - `Auctionator:` and `TSM:`, each `working` or `not installed`.
  - `Loot feed chat formats: 20 of 20`.
  - A `Junk:` line, and `Last sale: none this session`; in the report, `Profile Default` (or `not Default`), never the character's name.
  - A `Module …: on` line for AutoLoot, LootFeed, Junk, Highlights and Rolls.
  - `Compat: … of … functions have what they need`, with no `missing:`; note what `not on this client:` lists.
  - `Edit Mode: LibEditMode …; dialog found, reset button found, hooked yes`.
  - `All checks passed.`, then `After: OK`.
- [ ] **Commands.** `/ltm` and `/lootoman` open the options; `/ltm help` lists `/ltm` or `/lootoman`, `/ltm feed`, `/ltm junk`, `/ltm report` and `/ltm help`, nothing of debug. `/ltm report` opens the bug report window. `/ltm feed` opens the loot feed's look window; `/ltm junk` the junk window (to sell at a merchant, to throw away elsewhere). *Expected:* `/ltm design`, `/ltm toss`, `/ltm sales`, `/ltm selftest` and `/ltm bars` are unknown commands and show the list. `/ltm debug` says to use `/ltm debug help`, which lists `bags`, `help`, `junk`, `log`, `loot`, `selftest` and, on WoW Forever, `target`, in English.
- A saved-data upgrade that fails can't be checked in game without breaking saved data on purpose; the unit tests cover it (the data is kept as it was, the session runs on defaults, a chat message says so).
- [ ] **Saved data with bars.** Log in with saved variables of 0.3 or 0.3.5 that have a bar set and the free-slot bar set up.
  - *Expected:* no errors; no bar frames in Edit Mode and no bar pages in the options.
  - After `/reload`, the saved variables still hold `barSets` and the bars' settings.
- [ ] **Saved data of 0.3.5's feed.** Saved variables of 0.3.5 with a feed of 1 or 2 rows, and with *Owned count* off on the loot feed's options page or the owned count's *Shown* off in the designer. *Expected:* the feed shows 3 rows; the owned count stays hidden, now with *Shown* unticked on the owned count of the look that profile uses.
- [ ] **Saved data of 0.7.** Before updating, note on 0.7: each feed look (a background with and without its fade, a row border, a text with a background), the Loot Rolls window's *Background Opacity* and *Show the Border*, *Track Loot Rolls* and *Hide the Game's Roll Frames* in each profile, and the highlights' *Above the Object* settings, in two or three profiles. Then update.
  - *Expected:* no errors; every feed look looks as before; the Loot Rolls window as before, in a roll look named after the profile (*Default Profile* for Default) where it was not the default; a profile with *Track Loot Rolls* off has every loot rolls option off; one with *Hide the Game's Roll Frames* on rolls in the Loot Rolls window.
  - The sparkles and the label over an object as before, in a highlight look named after the first profile that had them, profiles with the same settings sharing it.
  - The Loot Rolls window opens where 0.7 kept it, now as its place in the Edit Mode layout in use.
- [ ] **Saved data of 0.4.** Log in with saved variables of 0.4: two profiles on the same layout with the same feed settings, one on the same layout with other settings, a layout no profile uses, and junk set to sell on opening with click and Shift-click swapped.
  - *Expected:* no errors; each profile's feed looks and behaves as before (rows, direction, owned count, kept items, warnings).
  - The look menu lists a look named after each layout, "Layout (Profile)" for the profile whose settings differ, and the unused layout as a look of its own.
  - Junk sells on opening; the loot window's button keeps its old style (small, unless it was large); a profile that had junk turned off keeps it off.
  - A new character's profile uses the new defaults.

## Options and profiles

- [ ] **Main page.** Options → AddOns → Lootoman.
  - *Expected:* *Profile* with its dropdown on the same line (no *Reset* beside it), a divider, then the blocks, the same divider between each two:
    - *Enable Fast Autoloot*, a small white hint under it («When enabled, the loot window stays hidden…»), lined up with the switch's label, then its bind-on-pickup option (greyed out while autoloot is off);
    - *Enable Junk Management*, with *Edit the Junk List* right under it (without QuestieDB, a frame with the QuestieDB suggestion and its button above it), then *Loot Window Button*, *Style* under it (greyed out while the button is *Never*), *Bag Window Button*, *At Merchants* and the *Suggestions*, all greyed out while junk is off;
    - *Show the Loot Feed*, with *Feed Look* under it and *Edit* beside it (both greyed out while the feed is off);
    - *Highlight Lootable Objects* with *Highlight Look* and *Edit* right under it, then *Quest Objects*, *Herbs*, *Chests*, *Ore* and *Only What You Can Gather*;
    - the heading *Loot Rolls*, with what is under it (the loot rolls' checks below).
  - Every title on the page is capitalized as the game's own are (short words such as *when*, *at*, *the* lowercase); the dropdowns' choices, the tooltips and the Russian texts stay as they were.
  - Every dropdown but the profile's looks like the ones in Edit Mode dialogs, all of one size and lined up with the profile's; the profile's keeps the options panel's own style.
  - There are no subpages under Lootoman.
  - When the page is taller than the panel (WoW Forever with the Auto Loot box, or a small window), everything under the profile's divider scrolls, with the mouse wheel and the scroll bar, and the last checkbox can be reached; the title, the profile and its divider stay.
  - Hovering a checkbox's row lights the whole row: the checkbox, its label, its hint and the empty space up to the right edge, and nothing else. A click anywhere in that lit area toggles it; outside it, nothing. In the two columns of gathering highlights, each half lights and clicks on its own.
  - The panel's *Defaults* button is hidden on Lootoman's page and back on others.
- [ ] **Profile menu.** New profile, and for a profile: copy, rename, reset, delete. *Expected:* the character switches as each tooltip says; Default cannot be renamed or deleted.
- [ ] **Two characters.** Give two characters different profiles. *Expected:* each keeps its own after relog.
- [ ] **Share.** *Share* in the profile menu; untick some parts.
  - *Expected:* the parts are *Fast autoloot options*, *Junk options* (with *Junk List*), *Gathering highlights options* (with *Use look …*), *Loot feed options* (with *Position* and *Use look …* under it), *Loot roll frames options* (with *Position*) and *Loot rolls options* (with *Use look … for the Roll Panel* and *Use look … for the Loot Rolls window*), then the loot feed looks, the roll looks and the highlight looks (*options*, not *settings*); the looks the profile uses are ticked.
  - The parts under a module's options are ticked only while its options are, and a *Use look* only while its look is.
  - The text changes with the ticks and can be copied.
- [ ] **Import into a new profile.** On another character, *Import*, paste, untick some parts. *Expected:* a new profile with the ticked parts only, and the character uses it.
- [ ] **Import into the current profile.** Tick *Put the parts into the current profile instead*. *Expected:* a confirmation, then only the ticked parts change.
- [ ] **Look name taken.** Import a text with a look whose name exists, once with each choice. *Expected:*
  - keep both adds the look under a free name, and the imported profile uses it;
  - replace overwrites yours;
  - keep mine leaves yours, and the imported profile uses it.
- [ ] **A text of 0.7.** Import a profile text that 0.7 made with the Loot Rolls window's opacity and border changed and the highlights' label settings changed. *Expected:* it reads; a roll look and a highlight look named *Default* come with it, offered as both, replace or keep mine like any look; the imported profile uses them; the window and the label look as they did in 0.7.
- [ ] **Every kind of look.** Share a profile using a feed look, two roll looks (one for the window, one for the panel) and a highlight look of its own, and import it on another character. *Expected:* each look comes in and each is used where it was.
- [ ] **A text of 0.4.** Import a profile text that 0.4 made with its layout, feed settings and junk settings. *Expected:* it reads; its feed settings and layout come in as a look that the profile uses; junk sells as it did (on opening, or with the clicks swapped).
- [ ] **A text of 0.3.5 with bars.** Import a profile text that 0.3.5 made with a bar set in it. *Expected:* it reads; its loot feed and junk parts come in; the bar parts are left out and counted.
- [ ] **Looks alone.** Share and import looks from each look menu (the feed's, the roll looks', the highlight looks'), and *Share* in a look's window (that look ticked).
- [ ] **Bad texts.** Import random text, a cut text and an empty field. *Expected:* a message, nothing imported.
- [ ] **Closing the options and Escape.**
  - Open each look window (the feed's, the roll looks', the highlight looks'), the junk list, and the Share and Import windows, and close each with Escape.
  - Close the options with the *Close* button, with the X and with Escape, after visiting Lootoman's page, using the profile menu, the look menu, the search box and the Keybindings page.
  - Press Escape in the world, also while casting.
  - *Expected:* each window closes on Escape, the game menu opens as usual, and there is no `ADDON_ACTION_FORBIDDEN` (`SpellStopCasting`); if it comes back, keep the taint log.

## Fast autoloot

The game's *Auto Loot* option on, Lootoman's fast autoloot on.

- [ ] **Mobs, chests, herbs, ore, fishing.** Loot each. *Expected:* the loot window never shows; everything is in the bags.
- [ ] **Game auto loot off.** Turn the game's *Auto Loot* off and loot. *Expected:*
  - the normal loot window;
  - holding the auto loot key while looting: fast loot again;
  - with *Auto Loot* on, the key gives the normal window.
- [ ] **Profession bag.** General bags full, a herb bag with free slots; loot herbs together with other items. *Expected:* the herbs go into the herb bag; the window opens with the other items only.
- [ ] **All bags full.** Loot something. *Expected:* the window opens with what is left; the feed shows only what was looted.
- [ ] **One free slot, two new items.** One free general slot; loot a corpse with two items that do not stack with anything you have, and money.
  - *Expected:* the money and one item are looted, the other item stays in the window, and there is no "Inventory is full" error.
  - The same with a stack of 18 of 20 herbs: looting 1–2 more needs no free slot, 3 or more do.
- [ ] **Profession bag first.** One free general slot and one free slot in a herb bag; loot herbs together with an item that is not a herb.
  - *Expected:* both are looted, the herbs go into the herb bag, and there is no "Inventory is full" error.
- [ ] **Herb bag in the reagent slot.** A herb bag in the reagent bag's slot and the general bags full; loot herbs together with cloth or ore. *Expected:* the herbs go into that bag; the cloth or ore stays in the loot window, and there is no "Inventory is full" error.
- [ ] **Large pull.** Area loot of many corpses at once (a dungeon pull). *Expected:* no disconnect, nothing left behind that fits.
- [ ] **In combat.** Loot in combat in the open world and in a dungeon. *Expected:* no errors.
- [ ] **Bind on pickup.**
  - Alone: a bind-on-pickup item is looted without asking.
  - In a group: the window opens and asks.
  - With *Confirm Bind-on-Pickup Items when Alone* off, alone: the game asks.

### The game's Auto Loot box

The box holds, top to bottom: a message; the game's *Auto Loot* checkbox and *Auto Loot Key* choice; a small grey line «These are the game's own options. You can find them in Options > Gameplay > Controls.».

- [ ] **Shown when Auto Loot is off.** Turn the game's *Auto Loot* off (Options → Gameplay → Controls), then open Lootoman's page with fast autoloot on.
  - *Expected:* under fast autoloot, the box with the red message «Auto Loot is off in the game. Fast Autoloot works only together with Auto Loot.», the checkbox unticked, *Auto Loot Key* with the key the game has, and the grey line at the bottom.
  - With *Auto Loot* on when the page opens, there is no box.
- [ ] **Changing the game's settings.** Tick *Auto Loot* in the box, then choose another key.
  - *Expected:* the box stays; the message turns white: «All set. Next time this box will be hidden.»; the key's label becomes *Loot Key*; the grey line stays; the game's Controls page shows the same values.
  - Untick it in the box: the red message and *Auto Loot Key* are back.
  - Tick it again, click another options page (*Controls*) and come back to Lootoman: the box is gone.
  - After closing and opening the options with Auto Loot on, the box is gone.
- [ ] **Shown whenever the page shows Auto Loot off.** `/reload`, open the options on the game's *Controls* page, untick *Auto Loot* there, then click Lootoman. *Expected:* the box is there at once, with the red message.
- [ ] **Only while fast autoloot is on.** Auto Loot off in the game.
  - Untick *Enable Fast Autoloot*. *Expected:* the box is hidden at once; closing and opening the options keeps it hidden.
  - Tick it again. *Expected:* the box is back.
  - Tick *Auto Loot* in the box, untick *Enable Fast Autoloot*, tick it again. *Expected:* no box (Auto Loot is on now).
  - Switch to a profile with fast autoloot off. *Expected:* no box; back to a profile with it on, the box is back while Auto Loot is off.
- [ ] **In combat.** Open the options in a fight and change the box's controls. *Expected:* nothing changes, a chat line says why; no errors.
- [ ] **Taint.** After setting the key, press Escape in the world and cast. *Expected:* no `ADDON_ACTION_FORBIDDEN` or `ADDON_ACTION_BLOCKED`; key bindings still save from the game's own page.
- [ ] **Where an addon may not change it.** If the client keeps *Auto Loot* from addons, the box shows the same message and the grey line, with *Open the Game's Setting* instead of the checkbox and the key, which opens the Controls page at Auto Loot; back with Auto Loot on, the box is gone. (Note whether this ever happens.)
- [ ] **Russian client.** *Expected:* «Включить быстрый автолут», the hint «При включении окно добычи остаётся скрытым…», the red message «Автоматический сбор добычи в игре выключен. Быстрый автолут работает только вместе с автоматическим сбором добычи.», the white «Всё настроено. В следующий раз эта рамка будет скрыта.», the grey line «Это стандартные настройки игры. Их можно найти здесь: …»; nothing cut or overlapping.

## Loot feed

The Default look and default options unless a check says otherwise.

- [ ] **Sources.** Pick up items, currencies, money and reputation; turn *Experience* on and gain experience. *Expected:* each shows a row with its icon, name and amount; money from a merchant, mail or trade does not.
- [ ] **Merging.** Loot the same item from several corpses quickly. *Expected:* one row with the total.
- [ ] **Feed turned on at a merchant.** Turn the loot feed off, talk to a merchant, turn the feed on in the options and sell an item.
  - *Expected:* no money row; after the merchant closes, looted money shows again.
  - The same at a mailbox, at a bank and in a trade with another player.
- [ ] **Settings.** On the look window's tabs, change each:
  - *Content*: what the feed shows, minimum quality, junk in one row;
  - *Appearance*: fill direction, number of rows (3 to 20), gap between rows (or icons), glow for rare items, the background behind the rows (*Background*, its colour and opacity, *Border*);
  - *Timings*: delay between rows, time on screen, fade-out time.

  *Expected:* the feed changes at once, also after `/reload`. A full feed fades its oldest rows out. With a look of rows, *Fill direction* offers only *Bottom to top* and *Top to bottom*.
- [ ] **Tooltips.** Point at an item row, a currency row, money, experience and reputation.
  - *Expected:* the game's tooltip for an item or a currency.
  - "Money" with the sum in coins; "Experience" with "+12,345"; "Reputation with …" with its signed amount.
  - The rows wait while the pointer is over them; clicks and the mouse wheel reach the game world, but on a row of gear in the bags and, while Shift is held, on any item row.
- [ ] **Edit Mode.** Open Edit Mode.
  - *Expected:* the loot feed is listed as *Loot Feed* with sample rows, drawn as the feed draws them: only the look's own background behind them, no dark box of Lootoman's (Edit Mode's own highlight marks the feed). The blue and yellow selection covers the whole background, its line or the game's edge included, and a soft edge as far as it fades, not only the rows inside it. The first place is a stuck quest item with the quest mark and "+1", and after it come an item, a rare item, money, a currency, reputation and experience, as many as the rows allow.
  - It can be moved, and keeps its position per Edit Mode layout and across `/reload`.
  - Clicking it opens the look's window, not a small dialog; it stays picked and can still be dragged. Then pick or drag another frame, Blizzard's and another addon's: the window closes and that frame's own dialog shows. With the window opened with *Edit* on another look than the profile's, a click on the feed keeps the window and that look. Other frames, Blizzard's and other addons', keep their dialogs. Leaving Edit Mode closes the window it opened; a window opened with *Edit* stays.
- [ ] **Looks from 0.5.8.** Before updating, a look with *Size* 14 and one with a background (opacity 60 %). *Expected:* after the update both look as before: the first as big (its row height and texts larger in the *Layout* tab), the second with *Background* *Own Color* at 60 %.
- [ ] **Look.** The Default look. *Expected:* a big icon with its quality border, a glow on rare and better items, no owned count, no background (*Background* is *None* until chosen).

### Feed looks and their window

- [ ] **Look menu.** On the options page and in the look window's dropdown.
  - *+ New look*: type a name and press *Done*; the profile uses it. Then copy, rename, reset and delete (the delete button appears on hover).
  - *Expected:* each dialog closes after *Done*, *Reset* or *Delete*, with no BugSack error.
  - Default cannot be renamed or deleted; a deleted look's profiles switch to Default.
- [ ] **Shared by profiles.** Two profiles use the same look; change it in one. *Expected:* the other shows the change.
- [ ] **Opening the window.** *Edit* in a look's menu, *Edit* beside the feed look on the options page, the feed clicked in Edit Mode, `/ltm feed`, and *Loot Feed Look* in the minimap icon's menu.
  - *Expected:* titled "Feed Look: …"; opened for the first time in a fight, it refuses with a message.
  - While the window is open, the feed shows its sample rows where it stands, as in Edit Mode, also with no loot, and follows each change of the profile's look at once; closing the window (Escape, the close button) puts the feed back as it was, but in Edit Mode, where the samples stay.
  - *Edit* on a look the profile does not use edits that look and leaves the feed alone; renaming it renames the title, deleting it closes the window.
- [ ] **Tabs.** *Expected:* on the left four tabs standing on a frame around their area, each as wide as its title, in English and in Russian; *Content* first: *What the Feed Shows*, *Kept Usable Items* (its kinds under the switch, greyed out while it is off; on WoW Forever without *Appearance Sets* and *Heirlooms*) and *Low-Space Warning*; *Appearance* (with *View* before *Fill direction*); *Timings*; and the designer's tab, *Layout*. Every heading, switch, label and button of the window in title capitals, the choices and tooltips in sentences. The samples on the right. Choosing another *View* asks first, then starts the look's design afresh; with *Icons*, *Number of Rows* and *Gap Between Rows* become *Number of Icons* and *Gap Between Icons*, and back with *Rows*.
- [ ] **Samples.** *Expected:* sample rows of every kind, the experience row with a thousands amount, and the stuck quest item with the quest mark and "+1", centred in their area, drawn exactly as in the feed, with no lighter box behind each row (the gold frame on *Layout* shows the chosen row's edges). With *Background* on, the feed's background behind them as in the feed (its colour, opacity and fade). *Light Backdrop* over them turns their backdrop light and back.
- [ ] **Resizing.** Drag the window's bottom right corner larger, then try to make it smaller than it started. Do it right after opening the window, after dragging a part of a sample, and after picking the background's colour.
  - *Expected:* the corner follows the pointer from where it was grabbed and never jumps; the samples' area fills all the room right of the tabs (the whole width when widened), with the same margins as before, and the samples stay centred in it; the tabs' area grows taller; the window never gets smaller than its first size. At 200 % with a taller window, all the samples fit.
  - Make the window as big as the screen, close it, raise the game's UI scale, and open it again. *Expected:* the window fits the screen, its corner on it, and cannot be dragged past the screen's edge.
- [ ] **Zoom.** Over the samples, choose 150 % and 200 % in the dropdown, then click the maximize button beside it, and click it again.
  - *Expected:* the samples are drawn larger, centred while they fit and from the top left corner when they do not, cut at the area's edge (icons never wrap to a second line); parts are chosen and dragged as before, and a drag moves a part as far on screen as the pointer goes.
  - The maximize button widens the samples over the whole window, the tabs and their panel hidden; clicking again brings them back.
  - Close and reopen the window: the zoom, the width, the window's size and the backdrop are as you left them; after `/reload`, back to 100 %, narrow and dark.
- [ ] **Texts.** On the *Layout* tab, for the name, the amount and the owned count: *Text Size*; *Text Color*, *The Game's Colors* (the default: the item's quality colour for the name) and *Own Color* with its swatch; each *Text Style* (*None*, *Shadow*, *Outline*, *Thick outline*); *Plate* with its swatch and *Opacity* under it.
  - *Expected:* only that text follows, in the feed and in the samples, at once and after `/reload` (the stuck row's waiting count follows the owned count's); *None* and *The Game's Colors* (the defaults) change nothing; the swatch and *Opacity* are greyed until *Own Color* or *Plate* is chosen; the plate is a strip close around the text, as wide as the text, whatever its length. *Appearance* has no *Text Style* and no *Size*.
- [ ] **Layout tab.** Choose each part (Row, Icon, Name, Amount, Owned count) by clicking it and from the *Part* list, and click a row's free space and the space between rows.
  - *Expected:* the *Layout* tab comes up; the clicked part, or the row, is chosen; a thin gold frame marks it (a text shows the most room it may take), and shows on this tab only. With a look of icons, click the amount on the icon: the amount is chosen, not the icon.
  - The first line sits clear of the tab's top edge: *Part* and, for a part but the row, *Shown* to its right with its checkbox first; a divider under it. Make the window low: the controls under the divider scroll, the first line and the divider stay, nothing reaches past the window's edge; another part starts at the top of its list.
  - With *Shown* unticked, no other control shows.
- [ ] **Editing.** Drag parts; change every control by slider and by typing a number (also out of range); tick and untick *Shown*.
  - *Expected:* parts stay inside the row; the feed follows at once and after `/reload`.
  - The owned count also has *Counts*: *Bags and bank* or *Bags only*.
- [ ] **Row background.** The *Row* part: *Background* *None*, *The Game's* (the game's dark tooltip fill) and *Own Color*; with *Own Color*, click the swatch, pick a colour, then *Cancel*; pick again and *OK*; change *Opacity* under it.
  - *Expected:* the swatch is greyed until *Own Color*, *Opacity* until a background is chosen; the default colour is black.
  - The feed follows each colour as it is picked; *Cancel* puts the old one back.
  - The row's background lies behind the whole row, under its icon and texts.
- [ ] **Row border.** A look of rows, the *Row* part: each *Border*: *None*, *The Game's* (the tooltip's edge) and *Line*; with *Line*, pick a colour with its swatch, then move *Border Width* (1 to 4) and its *Opacity*; also with a background.
  - *Expected:* the swatch, *Border Width* and *Opacity* greyed unless *Line*; the line's default is white, 1 pixel, at half opacity.
  - The line: four thin edges along the row's box, inside it, over its own background and under its icon and texts; the game's border: the tooltip's edge around the row. The feed and the samples follow each change at once, and after `/reload`.
  - A look of icons has the same controls on its *Row* part (the box behind each icon); note how they look.
- [ ] **Quality border.** With a rare item, a junk row and the low-space warning in the feed, untick *Quality Border* on the *Icon* part (a look of rows), then on the *Icon* of a look of icons, and tick it again.
  - *Expected:* ticked by default, in every look made before; unticked, the icons lose their borders, the item's quality colour, the junk row's gray and the warning's red one alike, and keep their glow; the warning's name stays red. The feed and the samples follow at once, and after `/reload`.
- [ ] **Owned count per look.** Tick the owned count's *Shown* in one look, and set *Counts* to *Bags only* with some of an item in the bank and some in the bags; loot that item. *Expected:* with *Bags only* the bank's are not counted; the other looks keep their own.
- [ ] **Top row.** *Expected:* the looks' dropdown at the top left with the look menu, the edited look chosen; no *Reset* or *Share* buttons (both are in the menu). Choose another look in it: the window edits it, the feed keeps the profile's look, and *Apply* appears beside the dropdown; *Apply* makes the profile use it and goes away. *Reset Position*, at the far right of the row, puts the feed back at its default place in the current Edit Mode layout.

### Compact view

- [ ] **Icons.** A new look, with *View: Icons* on its *Appearance* tab.
  - *Expected:* square icons, the amount at the bottom right, the owned count hidden (when shown, small at the top right).
  - The part list has *Icon* (its size), *Amount* and *Owned Count*; the gap is *Gap Between Icons* on *Appearance*.
  - The samples stand side by side in one line, centred, cut at the area's edge.
- [ ] **Four directions.** With a look of icons, each *Fill direction*.
  - *Expected:* the oldest icon stays at the edge it fills from, new ones line up away from it.
  - Switching the profile between a look of icons and a look of rows brings back each look's own direction.
- [ ] **Amount.** Move the amount over the icon and beside it (it stops one icon's size away); change its text size; turn its background on with an opacity; untick its *Shown*. *Expected:* the feed follows; hidden, only the owned count shows.
- [ ] **Owned count.** The same for the owned count, and *Counts* set to *Bags only*. *Expected:* the feed follows; untick *Shown*, and only the amount shows.
- [ ] **Numbers.** Loot 78 copper, 1 silver 23 copper, 1 gold 2 silver 45 copper, a few hundred gold and over a thousand gold; gain experience in the thousands; loot a stack of 1,234 of an item if you can.
  - *Expected:* "78" with a copper coin, "1.23" with a silver coin, "1.02" with a gold coin, whole gold, "1.23K" with a gold coin.
  - Experience as "1.23K" or "12.34K", cut, not rounded, without a "+".
  - An item's count without "×".
  - A look of rows keeps "×3" and "+123".
- [ ] **Texts that fit.** A look of icons as it comes (icons of 36). Loot over a thousand gold and an item next to it with a count, and let the low-space warning show a long text (*Warning Text* `{general}+{reagent}+{profession}`); show the owned count of an item you hold thousands of.
  - *Expected:* each text stays on its own icon, smaller where it has to be, money's coin as small as its number; nothing runs over the next icon. Text that fits keeps its size.
- [ ] **Background.** With a look of icons and *Background* on. *Expected:* one background behind all the icons, fading out past them on every side by a third of an icon.

### Usable items

*Keep Usable Items* and all its kinds on (the default).

- [ ] **Quest starter.** With fast autoloot, loot an item that starts a quest.
  - *Expected:* it stays at the start of the feed with the bags' quest mark; others fade in the places after it.
  - Its tooltip ends with "Left-click: dismiss. Right-click: use.".
  - A right click opens the quest's offer, and taking the quest lets the row go.
- [ ] **Kinds.** Loot each where you can:
  - a recipe you can learn and one you know;
  - a container you can open (a clam), and a locked box before and after picking it;
  - a new pet, mount and toy, and one of each you already have.

  *Expected:* the usable ones stay with a pin at the icon's top left; the known recipe, the collected ones and the locked box fade as usual.
- [ ] **Without an icon.** In a look, untick the icon's *Shown*; keep two usable items. *Expected:* the quest mark or the pin just before the row's left edge, and "+1" inside its right edge.
- [ ] **Several.** Two kept items at once. *Expected:* the second waits under the first, with a "+1" badge at the icon's bottom left; letting the first go shows the second.
- [ ] **Stacks.** Loot three clams. *Expected:*
  - right clicks open them one by one, the count going down;
  - a left click hides the row;
  - looting another clam brings it back.
- [ ] **Stacks with some in the bags already.** With ten clams in the bags, loot three. *Expected:* the row shows ×3, counts down as you open them, and goes after three are opened, with ten still in the bags.
- [ ] **Used from the bags.** Keep a recipe, then learn it from the bags. *Expected:* its row fades out like any row. Keep another one and sell it: its row goes at once.
- [ ] **In a fight.** With a kept item showing, start a fight: right-click it, then left-click it, then loot another usable item.
  - *Expected:* no Lua errors and no blocked action.
  - The left click lets the row go.
  - A right click does nothing for the next row until the fight ends, then works; meanwhile its tooltip ends with "Left-click: dismiss. Right-click: use, after the fight.".
- [ ] **Placing.** With a kept item showing, move the feed in Edit Mode, change its row height and its fill direction. *Expected:* right clicks still hit the item where it is, after each change (out of combat).
- [ ] **Switches.** Turn off each kind, then *Keep Usable Items*, then *Items* with a kept item showing. *Expected:* those items fade as usual, and with *Items* off a kept item goes; the kinds sit under the switch on the look window's *Content* tab, greyed out while it is off.
- [ ] **Below the minimum quality.** Set the minimum quality to Uncommon and loot a common usable item. *Expected:* it shows and stays.
- [ ] **WoW Forever's collections.** The kinds on the look window's *Content* tab. *Expected:* only the kinds whose collections the client has (note which).

### Low-space warning

- [ ] **Defaults.** Default options, with a reagent bag.
  - Fill the reagent bag; keep 20 general slots free: no warning.
  - Fill the general bags down to 4 free slots: no warning. Down to 3: a warning row at the feed's bottom edge, the rows above it: the bag icon as big as the rows' icons, with a red border, "Few free bag slots" in red as its name, and "3+0" as its amount (the general slots white, the reagent ones green).
  - Its tooltip lists every kind of bag the character has, free of how many ("General bags: 3 of 16 free", "Reagent bag: 0 of 36 free", and the profession bags on WoW Forever).

  *Expected:* the warning stays while it holds, also with no rows, and goes when slots are freed. With *Fill direction: Top to bottom* it sits at the top edge.
- [ ] **Thresholds.** On the look window's *Content* tab, *Low-space warning*: turn on *Warn when few slots are free in all bags* and *Warn when few reagent slots are free*, turn off the general one, and set each number to 0 and to 5. *Expected:* the warning shows while any threshold that is on is reached, and follows at once; without a reagent bag the reagent threshold never warns.
- [ ] **Text.** Change *Warning text*: `{free} / {total}`, `{general|ff0000}`, and a typo such as `{genral}`. *Expected:* the warning's amount and its sample in the window follow when the field loses the focus or Enter is pressed; the typo shows as typed; a typed `|` shows as itself. Under the field, a grey note names every token in white and what it stands for, and how to add a colour; nothing is cut, in Russian too, and the settings under it are not covered.
- [ ] **Click.** With junk management on, point at the warning and click it. *Expected:* its tooltip ends with "Click: throw away junk."; a left click opens the junk window in the middle of the screen. With junk management off: no such line, and clicks reach the world.
- [ ] **Before a kept item.** A kept item while a warning holds, with rows and with icons filling up or down. *Expected:*
  - the warning at the edge, the kept item after it, then the fading rows;
  - when the warning goes, the kept item moves to the edge, and right clicks still hit it;
  - when a warning comes in a fight, the kept item stays where it is and the warning comes after it until the fight ends; then they swap.
- [ ] **Following the design.** Change the look's design (icon size and place, the name's and the amount's place and size, their backgrounds, the row's background), and check the warning sample in the look window. *Expected:* the warning row follows like any row.
- [ ] **With icons.** With a look of icons, filling up, down and sideways. *Expected:* the warning is a bag icon in the first place, like the other icons, with a red border and its text as its amount; no name.

### Junk, quest items, clicks, timing and the background

- [ ] **Junk in one row.** Loot several gray items and an item you marked as junk. *Expected:* one row, "Junk" in gray with the sell-junk icon and the items' count ("×5"); its tooltip lists each item with its count. A gray item marked not junk, and an item the client has not loaded yet, get rows of their own. Untick *Junk in one row* on *Content*: each item has its own row again.
- [ ] **Usable junk.** Pick a lockbox (a junkbox, gray) and loot it if you can. *Expected:* it leaves the junk row and stays in the feed as a kept item.
- [ ] **Quest items.** Loot a quest item (one a quest asks you to collect). *Expected:* the gold quest border on its icon, as in the bags; an item that starts a quest keeps its "!"; with the icon hidden in the design, no mark.
- [ ] **Shift-click.** Hold Shift and click an item row, with the chat's input box open and closed. *Expected:* the link goes into the chat, as from the bags. Ctrl-click opens the dressing room. Without Shift, clicks on rows that are not gear reach the world.
- [ ] **Right-click to equip.** Loot a piece of gear you can wear. *Expected:* its tooltip ends with "Right-click: equip."; a right click equips it, or swaps it with what you wear; a bind-on-equip piece asks first. In a fight, armour is refused by the game and a weapon swaps. Gear that has left the bags takes no clicks.
- [ ] **One after another.** Loot a corpse or a container with several items at once. *Expected:* the rows come in one after another, a short moment apart, and later leave one after another the same way. *Delay between rows* on *Timings* at 0: all at once; at 0.5: clearly apart. The pointer over the feed holds the rows still waiting.
- [ ] **Background.** On *Appearance*, *Background* *Own Color* (its *Color* and *Opacity* greyed until then), pick a *Color* (and *Cancel* once), keep *Opacity* at 50 %, *Border* at *Soft Edge* (the default). *Expected:* the background in that colour covers the rows and reaches past them on every side by half a row (or half an icon), fading out there over the whole margin, round at the corners; with *Border* *None*, a plain box with sharp edges only 4 pixels past the rows and their icons' quality borders; with *Line* or *The Game's*, that edge on the edge of the box, the fill not reaching past it, with the rows and every icon's border inside it and 4 pixels of fill between them; *Background* *The Game's*: the game's dark fill. No seams where its pieces meet, at a few UI scales; as rows come and go it grows and shrinks smoothly. The same with a look of icons.

### At rest

The feed draws on every frame only while something moves, and a few times a second otherwise.

- [ ] **Looks as before.** Loot several things in a row, with rows and with icons. *Expected:* rows fade in, slide to their places and fade out as smoothly as before; a full feed pushes the oldest out; the pointer over the feed holds the rows, and they go on when it leaves (they may wait a moment longer to notice).
- [ ] **Kept item and warning.** With only a kept item, then only a low-space warning on screen for a minute. *Expected:* they stay put; a right click on the kept item uses it, out of combat and, where allowed, in a fight; a new loot row appears at once.
- [ ] **After a client or library update.** Open Edit Mode and select the loot feed. *Expected:* no small dialog shows, the look's window opens, and the feed can still be dragged; the self-test's `Edit Mode:` line says the dialog was found and hooked.

## Junk

Some gray items and some items above gray in the bags; Auctionator, TradeSkillMaster (TSM) and QuestieDB installed for the checks that name them, and not installed for the others.

- [ ] **Self-test.** `/ltm debug selftest`, and the report in *Bug Report*. *Expected:* an `Auctionator:`, a `TSM:` and a `QuestieDB:` line (`working` with the addon enabled, `not installed` without it), a `Junk:` line with the junk to sell and the marks, and `Last sale: none this session` before any sale.

### The groups and the suggestions

The same groups in all three junk windows.

- [ ] **Groups.** Open any junk window. *Expected:* top to bottom:
  - *Junk*: gray items and items marked as junk; at its bottom, under a highlighted *A quest in your log still wants these*, junk that a quest in your log still names (a gray quest item, say);
  - *Suggested as Junk*, a subgroup per rule, each with its total and a *To Junk* button;
  - *Not Junk*, a subgroup per kind of item in the client's own names (*Armor*, *Consumable*, *Trade Goods*, …; *Other* for the rest);
  - each cheapest first, with the stack's price under it; a subgroup with nothing is not shown; each section scrolls on its own.
- [ ] **Quest Done.** An item that starts a quest you have done; with QuestieDB a quest item whose quests are all done; without it a quest item no quest in your log names. *Expected:* under *Quest Done*, the tooltip saying why.
- [ ] **Leftovers from Quests.** With QuestieDB, an item for quests you have all done; without it, turn in a quest that asked for an item and keep one more of it. *Expected:* under *Leftovers from Quests*, unless the auction pays more than 1.5 times the merchant's price for it.
- [ ] **Your Class Can't Use It.** Soulbound gear your class cannot wear (plate on a mage). *Expected:* suggested; the same gear above your level is not.
- [ ] **Already Known.** A recipe you know, a mount, pet or toy you have. *Expected:* suggested; a tradeable one only when it is not worth the auction.
- [ ] **Outgrown.** Food, a potion or a bandage 20 levels or more below yours. *Expected:* suggested; one closer to your level is not.
- [ ] **Never suggested.** An item with a mark, in an equipment set, refundable, an appearance you have not collected, and an item a quest in your log still wants. *Expected:* none of them under *Suggested as Junk*.
- [ ] **Rules off.** Untick each rule under *Suggestions* on the options page with a window open. *Expected:* its subgroup goes at once, and comes back when ticked.

### Throwing away and the loot window's button

- [ ] **Button, when the bags are full.** Default options (*Loot Window Button: When the bags are full*, *Style: Large, next to the window*).
  - Loot with free general slots: no button.
  - Fill the general bags (a free slot in a herb bag does not count) and loot: a square button with an empty-slot border, as big as the loot window's items, just right of the window's top right corner.
  - With fast autoloot on, also when an item of the loot did not fit.
- [ ] **Always and never.** *Loot Window Button: Always*, then *Never*. *Expected:* with every loot window, then with none; with *Never*, *Style* is greyed out.
- [ ] **Small button.** *Style: Small, in the window's title*. *Expected:* the button on the loot window's title bar, left of the close button, not over the title.
- [ ] **Following the loot window.** Move the loot window in Edit Mode. *Expected:* the button follows; in Edit Mode it shows where it will be and does nothing.
- [ ] **The junk window from the loot.** Click the button.
  - *Expected:* the junk window, titled *Throw Away Junk*, to the right of the loot window (to its left near the right screen edge), with the groups above; also at a merchant.
  - A gear left of its close button (the game's own gear, or an older one on a client without it) switches to *Junk List* and back.
  - It closes with the loot, in whatever mode, with its X and with Escape.
  - `/ltm junk` opens it in the middle of the screen, also without loot and also while a loot window is open; it then stays open when the loot closes.
- [ ] **Cheaper than the loot.** Open it from the loot window with items left in the loot.
  - *Expected:* a line at its top, *In the loot: [item], worth …*, naming the most valuable item left, and a green check on every junk item worth less; their tooltips say so.
  - Take that item from the loot: the line names the next one, and the checks follow.
  - With only money or items without a price left, no line and no checks; opened from the bags or with `/ltm junk`, neither.
- [ ] **Moves for good.** Throwing away:
  - left-click a suggestion: it goes to *Junk*; right-click one: it goes to *Not Junk*; each stays after `/reload` (a mark);
  - left-click a hinted junk item: it goes to *Not Junk*;
  - drag an item from *Junk* to *Not Junk* and back, and a suggestion to either: the same; clicks do not move items between *Junk* and *Not Junk*;
  - *To Junk* on a subgroup sends all of it to *Junk*;
  - let a dragged item go on the window's title or bottom: nothing changes; nothing goes onto the game's cursor during a drag.
- [ ] **Prices.** With Auctionator alone, TSM alone, both, and neither. *Expected:*
  - with neither, merchant prices;
  - with one, an item with an auction price is weighed by it after the 5 % cut, and its tooltip shows *Auction price (Auctionator)* or *Auction price (TSM)*;
  - with both, the source chosen in *Auction Prices* first; an item it has no price for takes the other's, its tooltip naming that one;
  - a soulbound item (an equipped, then removed bind-on-equip piece) is weighed by the merchant's price only.
  - Note whether TSM has prices on WoW Forever without its desktop app (`/tsm`, or the tooltips): if it has none, its items go by Auctionator's or the merchant's.
- [ ] **Tooltips.** Point at items. *Expected:* the game's own tooltip for the bag item (with the comparison while Shift is held, or always with *Always compare items*), then why it is suggested or hinted, and what its clicks and drags do.
- [ ] **Deleting.**
  - Drag a gray stack out of the window and let it go over the game world. *Expected:* it is gone, with a chat line, and no "Interface action failed because of an AddOn" message.
  - Let one go over another window (the bags, the loot window). *Expected:* deleted as well.
  - Drag a white or green item out. *Expected:* a question; *Cancel* keeps it, *Delete* deletes it.
  - Drag a rare or epic item out. *Expected:* the question asks for the game's word (DELETE, or the client's own word), and *Delete* stays off until it is typed; Enter in the field deletes.
  - Pick up an item from the bags and, holding it, drag another item out of the window. *Expected:* nothing is deleted, and a chat line says why.
  - Drag out a quest item no quest wants any more (quest items are listed). *Expected:* deleted after the question.
- [ ] **Never listed.** An item of an equipment set. *Expected:* in no junk window.

### The bag window's button

- [ ] **Small, in the title (the default).** Open the bags, combined, then separate (the bag menu's *Combine bags* option). *Expected:* a small toss button on the bag window's title, left of its close button; with separate bags, on the backpack only. A click opens the junk window in the middle of the screen to throw away (to sell beside a merchant at one), with no loot line; a second click closes it.
- [ ] **Large, above the window.** *Bag Window Button: Large, above the window*. *Expected:* a large button with an empty-slot border above the bag window, over its close button; with separate bags, note whether it covers the bag above the backpack.
- [ ] **Large, on its own.** *Bag Window Button: Large, on its own*. *Expected:* a large button on the screen with the bags closed too. In Edit Mode it is *Throw Away Junk*: it can be moved, its *Size* slider resizes it, and it stays where it was put after `/reload`, per Edit Mode layout. In Edit Mode a click does nothing.
- [ ] **Never.** *Bag Window Button: Never*. *Expected:* no button by the bags and none on its own.
- [ ] **With a bag addon.** With an addon that replaces the game's bags (if one is at hand). *Expected:* no button in its window; *Large, on its own* and `/ltm junk` still open the junk window.

### Selling

- [ ] **Sell-junk button.** Open a merchant with *At Merchants: The sell button opens the junk window* (the default).
  - *Expected:* Lootoman's button in the place of the game's, with the same look, grey without junk; its tooltip lists the junk's count and value, and what a click and Shift-click do.
  - A click only opens the junk window to sell and sells nothing; Shift-click sells the junk (gray and marked items only) without a question, one stack at a time.
  - With *Sell with the sell button*, a click sells the junk and Shift-click opens the window.
  - With a guild repair button, both buttons move together; on the buyback tab it hides.
- [ ] **Selling automatically.** *At Merchants: Sell automatically*. *Expected:* the junk (gray and marked items only) is sold as the window opens, with a chat line «Sold … items for …»; the button still opens the window with a click.
- [ ] **Ignore for junk selling.** Tick the game's *Ignore for junk selling* on a bag (its bag menu) with junk in it. *Expected:* that junk stays, by the button, on opening and with the junk window's *Sell Junk* (it shows darker there).
- [ ] **Selling at a merchant.**
  - *Expected:* titled *Sell Junk*, the junk window opens to the right of the merchant's window and closes with it, in whatever mode; the groups show the merchant's prices; it is as big as when it throws away.
  - Refundable items and items without a sell price are not listed.
  - The upper group is *To Sell* here (its empty hint and the tooltips say *To Sell* too); throwing away it is *Junk*.
  - *Sell Junk* sells only the *To Sell* group and closes the window, and the sale goes on.
  - More than 12 stacks of junk show the buyback warning, and selling them warns in chat.
- [ ] **This sale only.** Selling, left-click a suggestion, right-click another, drag an item from *Not Junk* to *To Sell*, and one from *To Sell* to *Not Junk*. *Expected:* each moves; *Sell Junk* sells what is in *To Sell*, the items moved there for this sale too, and not the one moved out; nothing leaves a mark: close the window and open it again, and they are back where they were.
- [ ] **Stopping.** Close the merchant's window in the middle of a sale. *Expected:* selling stops with a chat line, and no item is used, equipped or opened afterwards. Sell an item you can still trade to your group: the game's question shows and selling stops.
- [ ] **Not everything sold.** With five or more stacks to sell, *Sell Junk*, then close the merchant's window before the last is sold. *Expected:* a dialog like the game's, with OK (Escape closes it too), and a red line in the chat: «Not everything was sold: N left. Back at a merchant within a minute, they are in To Sell.» Open a merchant within the minute: the junk window lists those stacks in *To Sell*, an item that was not junk and was picked for that sale too; the sell button's Shift-click (or click, as set) sells them. Wait over a minute: they are no longer there (the not-junk item back in *Not Junk*). Sell everything: no dialog and no red line.
- [ ] **Sell button away from merchants.** Loot and move items with no merchant open, then open a merchant with junk in the bags, and again with none. *Expected:* the button's icon is coloured with junk and grey without it from the moment the merchant opens; selling by the button, by the junk window and automatically on opening work as before.
- [ ] **Throwing away, then a merchant.** Open the junk window with `/ltm junk` away from a merchant, then talk to a merchant. *Expected:* the window turns to *Sell Junk* where it is; close the merchant: back to *Throw Away Junk*, still open.
- [ ] **No sales log.** Sell junk. *Expected:* the chat line «Sold … items for …» as before; `/ltm sales` shows the list of commands.

### The junk list

- [ ] **Opening.** *Edit the Junk List* on the options page, and the junk window's gear. *Expected:* the junk window titled *Junk List*, as big as in its other modes, with two tabs under it, *Junk* and *Not Junk*; no *Bags* tab. From the options it opens right of the options window, level with its top (over its right edge on a narrow screen or a large UI scale), over the options; with the gear, where the window is, and the gear goes back to the bags (*Sell Junk* at a merchant, *Throw Away Junk* elsewhere). It closes with its X and with Escape, also in a fight. Turning junk management off closes it.
- [ ] **Junk and Not Junk.** *Expected:* every item with that mark, in the bags or not, by name, each with its icon, its tooltip on hover and *Remove*; *None* for an empty list. *Remove* takes one away (it moves in the open junk windows at once).
- [ ] **Adding.** On *Junk*, then on *Not Junk*:
  - drag an item from the bags onto the list: it joins the list and goes back to its slot;
  - click into the field, then Shift-click an item in the bags, a chat link or an item in the loot window: its link goes into the field; *Add* or Enter adds it;
  - paste a link, or type an item ID, and *Add*; a word that is neither says so in chat.
- [ ] **Clear List.** *Expected:* it asks, naming the profile, then empties both lists; another profile has its own lists.
- [ ] **Share.** *Share* at the bottom. *Expected:* the share window with only *Junk List* ticked, and a text to copy.
- [ ] **Import, merged.** On another character with other marks, *Import* and paste the text. *Expected:* only *Junk List*, with *Merge with my list* chosen; *Import* adds the new items without a question. An item marked otherwise here than in the text keeps its mark, and a window *Marked Otherwise* shows each such item, one by one (*1 of 3*), with its icon, its name, its tooltip beside the window, *Here: …* and *In the text: …*; *Keep mine* and *Take theirs* settle it and go to the next; after the last, it closes. Escape keeps the rest as they are.
- [ ] **Import, replaced.** Choose *Replace my list* and *Import*. *Expected:* a question naming the profile; accepted, the list is the text's.
- [ ] **In a profile text.** *Share* in the profile menu. *Expected:* *Junk List* under *Junk options*. Importing a profile text: into a new profile, no choice on its row; with *Put the parts into the current profile instead*, the merge or replace choice on its row.

### Options

- [ ] **Order.** *Expected:* under *Enable Junk Management*: *Edit the Junk List*, *Loot Window Button* with *Style*, *Bag Window Button*, *At Merchants*, *Auction Prices* (with both Auctionator and TSM only), then a heading *Suggestions* with the five rules two to a row: *Quest Done*, *Leftovers from Quests*, *Your Class Can't Use It*, *Already Known*, *Outgrown*; each rule's tooltip says what it finds.
- [ ] **Without QuestieDB.** *Expected:* under the switch, a frame like the game's Auto Loot box (in white, not red): «Suggestions about quests are better with QuestieDB…», and *Copy the QuestieDB Address* under the text, inside the frame; the button opens a small window with the address selected, to copy with Ctrl+C (Cmd+C on a Mac); typing changes nothing; Escape and *Close* close it.
- [ ] **With QuestieDB.** *Expected:* no frame.
- [ ] **Neither Auctionator nor TSM.** *Expected:* under the switch, a frame «Auction prices come with Auctionator, which is not installed.» with *Copy the Auctionator Address*; the button opens the small window with `https://www.curseforge.com/wow/addons/auctionator`. With either addon (and `/reload`): no frame.
- [ ] **Auction Prices.** With both, *Auction Prices* (*Auctionator*) after *At Merchants*, its tooltip saying the other's price and the merchant's come next; choose *TSM*. *Expected:* the junk windows' prices and tooltips follow; kept per profile and in a profile text. With one of them, no such row.

### The switch

- [ ] **Turning junk off.** Untick *Enable Junk Management*. *Expected:* the options under it are greyed out; no button at the loot window or by the bags; at a merchant the game's own sell-junk button works again and nothing is sold on opening; `/ltm junk` says it is off. Tick it again: all is back.

## Gathering highlights

On WoW Forever. Before the first check, note the game settings: `/dump C_CVar.GetCVar("SoftTargetInteract")`, and the same for `SoftTargetInteractRange`, `SoftTargetInteractArc`, `SoftTargetInteractOnlyInRange`, `SoftTargetIconGameObject`, `SoftTargetIconInteract`, `SoftTargetNameplateInteract` and `nameplateGameObjectMaxDistance`. Turn the extended log on (`/ltm debug log on`) to keep each target's line in the journal (`/ltm debug log`).

- [ ] **Self-test.** `/ltm debug selftest`, and the report in *Bug Report*. *Expected:* a `Highlights:` line with every function `yes` (note any `NO`), the settings with Lootoman's values, the cursors found (note how many) and your Herbalism and Mining.
- [ ] **Each kind.** Walk up to a herb, an ore vein, a chest (and a crate or barrel you have looted before), and a quest object. *Expected:* each sparkles gold, in the same style, when it is the object the Interact key would use; at most one at a time.
- [ ] **The look.** *Expected:* only a few small gold stars twinkling around the object, on every kind; no glow, frame or ring.
- [ ] **States.** *Expected:* full sparkles in reach, quieter out of reach, faint on a locked chest or a node that needs more skill; no flicker at the edge of reach.
- [ ] **Where they sit.** *Expected:* on the object, a little below where its name would be; note tall and flat objects where they miss.
- [ ] **The switches.** Turn each kind off and on, without `/reload`. *Expected:* the kinds stand in two columns (quest objects and chests on the left, herbs and ore on the right), hovering one lights only its half, and *Only What You Can Gather* sits a little apart under them; each applies at once; with all off, nothing sparkles; *Only What You Can Gather* greys out while both herbs and ore are off.
- [ ] **Professions.** On a character without Herbalism or Mining. *Expected:* herbs and ore stay dark; with *Only What You Can Gather* off, they sparkle; with Herbs on and Ore off, only herbs.
- [ ] **Never sparkle.** NPCs, players, corpses, a mailbox and the fishing bobber. *Expected:* no sparkles, and no nameplate, bar, name or icon from Lootoman over them; the object under the sparkles shows no bar, name or icon either.
- [ ] **Interact icons.** With *Interact Key Icons* on in the game's options and the highlight look's *What Shows: Nothing*. *Expected:* no herb leaf or pickaxe over a sparkling herb or vein; walk on to an NPC: its icon shows as before. Turn highlights off: `SoftTargetIconInteract` is back at `1`.
- [ ] **No icon without sparkles.** On a character without Mining, with *Only What You Can Gather* on, walk up to an ore vein. *Expected:* no sparkles and no pickaxe over it (unless *Interact Key Icons* was your own setting before).
- [ ] **Self-cast.** With *Enable Interact Key* off before highlights: stand next to an NPC, then next to a player, and cast a friendly spell (a heal) without a target, out of combat and as a fight begins. *Expected:* it lands on you. Note whether soft targeting pauses as a fight begins (debug line, or `SoftTargetInteract` at 0).
- [ ] **Your own interact key.** With *Enable Interact Key* on before highlights. *Expected:* the key keeps working on NPCs; nothing pauses it.
- [ ] **Game settings.** Turn highlights off. *Expected:* every setting noted above is back. Turn them on, change *Enable Interact Key* by hand, turn them off: yours stays. Turn them on and log out: back again after logging in with highlights off.
- [ ] **Other addons.** With a nameplate addon loaded (Platynator), then with Lueur. *Expected:* herbs, ore, chests and quest objects sparkle all the same, with no interact icon over them; what the nameplate addon draws itself (its plate) stays its own. With Lueur, note how both effects look.
- [ ] **The game's loot sparkle.** With `outlineModeShowLootEffectWhenDisabled` on (Forever Loot Sparkles, or by hand), look at a quest object. *Expected:* note how both sparkles look together.
- [ ] **In a fight.** *Expected:* the sparkles keep working; a switch changed in the fight applies at once, game settings after it; no errors and no blocked action.
- [ ] **A quest object's quest changes.** Stand at a quest object until it sparkles; finish the objective it is for (or abandon the quest), and accept a quest that wants an object you stand at. *Expected:* the sparkles follow at once: the object you no longer need stops sparkling as a quest object, the one you now need starts.
- [ ] **Quest objects before the first one.** The extended log on (`/ltm debug log on`). Accept a quest that asks to collect objects from the world, and walk up to one before collecting any. *Expected:* it sparkles at once, as a quest object; the debug line says `quest by game`, `quest by tooltip` or `quest by objective`. Collect them all (or abandon the quest), walk up to another: no sparkles. A mailbox, a vendor and an object the quest does not want: no sparkles. Note the quest and the debug line of any quest object that stays dark.
- [ ] **Corpses to skin.** On a character with Skinning, the extended log on (`/ltm debug log on`). Walk up to a corpse you killed and have not looted, loot it, then walk up to it again; then to corpses others killed, looted and not. *Expected:* a corpse sparkles only once it can be skinned (looted, or with no loot), with its name and the skinning icon over it; faint with too little skill; no empty nameplates over the other corpses. Note each corpse's line in `/ltm debug log` (its cursor, and `no nameplate` if the game gave none). On a character without Skinning: no sparkles, unless *Only What You Can Gather* is off (note whether the skinning cursor shows at all). Untick *Corpses to Skin*: none.
- [ ] **Corpses with a nameplate addon.** With Platynator (or another nameplate addon) enabled, walk up to a corpse that can be skinned. *Expected:* only the sparkles, the skinning icon and the corpse's name: no health bar, name or numbers from the nameplate addon over it. Walk away: other units' plates look as before. A herb or a vein still shows the nameplate addon's own icon, if it draws one.
- [ ] **After a client update.** *Expected:* the object's nameplate still stays hidden under the sparkles (no name, bar or interact icon from the game), and the self-test's `Highlights:` line shows every function `yes`.

### The highlight look

The sparkles and what shows over a sparkling object are a highlight look: named, shared by profiles, each profile using one. Default settings unless the check says otherwise.

- [ ] **The default.** Walk up to a herb, an ore vein, a chest and a quest object. *Expected:* gold stars at full brightness; over them, the object's interaction icon (the herb leaf, the pickaxe, the hand) and its name under it, in white with an outline, fully opaque, about the size of the game's normal text; one icon only, ours (the game's own stays off); NPCs keep the game's icon.
- [ ] **On the options page.** Right under *Highlight Lootable Objects*: *Highlight Look* (*Default*) with *Edit* beside it; a bigger gap, then the heading *What to Highlight* (in the checkbox labels' font) with the four kinds in two columns and *Only What You Can Gather*. No other setting of the stars or the label there. Turn highlights off: the look, *Edit*, the heading and every setting greyed.
- [ ] **The look menu.** In *Highlight Look*'s dropdown: *+ New look*, then for a look *Edit*, *Copy*, *Rename*, *Reset* and delete, *Import* and *Share*. *Expected:* as the feed's look menu (*Feed looks and their window*); the profile uses a new look or a copy; a deleted look's profiles go back to Default.
- [ ] **The window.** *Edit*. *Expected:* *Highlight Look: Default*, the tabs *Sparkles* and *Icon and Name*, a sample on the right: still gold stars around a herb with its icon (the herb leaf) and *Peacebloom* over them, a grey line under it saying the stars twinkle in the game; the zoom, the light backdrop and the widening as in the feed's window. Escape closes it; the first time in a fight it refuses with a chat line.
- [ ] **Sparkles.** *Intensity* to 10 % and back, *Sparkle Color* another colour, then again with *Cancel*. *Expected:* the sample and the real stars follow at once; Cancel puts the colour before back; out of reach and locked they are fainter by the same share; the icon and the name keep theirs.
- [ ] **What shows.** *What Shows*: *Icon*, then *Nothing*, then *Icon and name*; *Opacity* to 10 % and back. *Expected:* with *Icon*, the icon alone at the centre, the *Name* and *Text* controls greyed; with *Nothing*, nothing over the object, *Opacity* and the whole *Icon and Name* tab greyed; the opacity on the icon and the name only, not the stars.
- [ ] **The icon.** *Icon Size* 12 and 48; *Height Above the Sparkles* −40 and 40. *Expected:* the icon follows, and the label moves down and up over the stars.
- [ ] **The name's place.** *Place*: *Under the Icon*, *Above the Icon*, *Left of the Icon*, *Right of the Icon*; *Gap* 0 and 20. *Expected:* the name moves around the icon, its gap away; the icon stays in the middle with the name beside it, the name in the middle with the icon over or under it.
- [ ] **The name's text.** *Text Size* 8 and 24; *Color* with its swatch (and *Cancel* once); each *Text Style*; *Plate* with its colour and *Opacity*, over grass, snow, stone and water. *Expected:* the name follows at once; the plate is a strip just around the name; note which reads best.
- [ ] **The plate under both.** On *Background and Border*: *Background* *Own Color* with a colour and an opacity, *Border* *The Game's*, then *Line* with its colour, width and opacity. *Expected:* one box under the icon and the name together, around both at every place of the name; with both *None*, no box.
- [ ] **Per profile.** A second look used by another profile; switch profiles near a herb. *Expected:* the stars and the label change at once. *Apply* in the window, on a look the profile does not use, makes it use that look.
- [ ] **In a fight.** *Expected:* the icon and the name keep showing (the name may be one the game hides from addons: it still shows); no errors.
- [ ] **A nameplate addon.** With Platynator. *Expected:* our icon and name over the stars; the addon's own plate stays its own; no second icon from the game.
- [ ] **Kept.** `/reload`, and a profile text with the look shared and imported. *Expected:* the look kept and used; a new character gets the Default look.
- [ ] **Russian client.** *Expected:* «Вид подсветки», «Искры» with «Яркость искр» and «Цвет искр», «Над объектом» with «Что показывать», «Ничего», «Иконка», «Иконка и название», «Иконка и название» (the tab) with «Высота над искрами», «Положение» («Под иконкой», «Над иконкой», «Слева от иконки», «Справа от иконки»), «Отступ», «Мироцвет»; «Что подсвечивать» with «Трупы для свежевания» and «Только то, что можно собрать»; nothing cut.

## Loot rolls

Rolls need a group with group loot (a dungeon); the demo needs none. Before the first check, `/ltm debug selftest` and the report in *Bug Report*. *Expected:* a `Loot rolls:` line with 4 of the game's roll frames found and their container found (note any other count).

### On the options page

- [ ] **The block.** *Expected:* the heading *Loot Rolls* (no switch), then:
  - *Roll In* (*The Game's Roll Frames*), its tooltip saying that going back to the game's frames needs a reload; under it, indented: *Move the Loot Roll Frames in Edit Mode* (on) with *Edit*, *Show Who Rolled What* (on) and *Open the Loot Rolls Window After Your Choice* (on), each with its note;
  - *Roll Panel Look* and *Loot Rolls Window Look*, each with its dropdown and *Edit*;
  - with no addon to give the advice on whether to need, a white frame (*Whether to need* below);
  - *Keep the Roll History* (on), its note, *Roll History* at the right end of its row;
  - *Detect Ninja Looters (Beta)* (off), *Edit Rules* right after its label.
  - No demo. Hovering a checkbox lights only its row, a button takes its own click. In English and in Russian, no label runs into its button.
- [ ] **What greys what.** *Roll In: The Loot Rolls Window*. *Expected:* the three options under *Roll In* and *Roll Panel Look* grey (keeping their values), *Loot Rolls Window Look* stays. Back to *The Game's Roll Frames* with *Open the Loot Rolls Window After Your Choice* off: *Loot Rolls Window Look* greys. *Edit Rules* is greyed until *Detect Ninja Looters (Beta)* is ticked; *Roll History* until *Keep the Roll History* is.
- [ ] **All off.** Untick *Show Who Rolled What*, *Open the Loot Rolls Window After Your Choice*, *Keep the Roll History*, *Move the Loot Roll Frames in Edit Mode* and the detection. *Expected:* no panels, no window, nothing goes into the history; nothing of the roll frames in Edit Mode, and the game's roll frames where the game puts them, even if they were moved. Tick them again: all back, the moved frames on their place at the next roll.
- [ ] **The history off.** Untick *Keep the Roll History* with a roll going. *Expected:* nothing more kept; the panels and the window still work. `/ltm rolls` and the minimap menu's *Roll History* show the game's dialog asking to turn on “Keep the Roll History”, with *Options*. With the detection on, a grey line under it: «Without the roll history, only the item's stats and type are judged; with it, also what a player needed in the group and last time.»; marks by the class rules still show, no *Needed 4 of 4* or *Last time*.

### The panel beside the game's roll frames

- [ ] **A roll in a group.** An item to roll on. *Expected:* beside the game's roll frame, at its right, a dark panel with a thin gold edge: *Waiting for the rolls…*, then a line per player in the game's order: the choice's icon (the dice, the coin, the cross; a dot while undecided), the name in class colour, the roll once there is one, the leader brighter, your own line faintly lit, the winner's checkmark at the end. The game's frame works as before: its buttons, the bind question, the timer. Hover a line: the name, the choice and the roll.
- [ ] **Several items.** Two or more items at once, more than four if a boss gives them. *Expected:* a panel beside each frame, none touching the next; a fifth item waits for a free frame as in the game, and its panel comes with it.
- [ ] **The screen's edge.** With the roll frames moved near the right edge (Edit Mode below). *Expected:* the panels stand at the frames' left.
- [ ] **After a /reload.** `/reload` during a roll. *Expected:* the game shows its frame again, with its panel.
- [ ] **Two copies of one item.** If a boss drops two of the same, choose differently on each. *Expected:* each panel shows the choices of its own copy; your line shows what you chose there.
- [ ] **A raid.** Or a group of more than five where possible. *Expected:* short lines: the leading roll and name, *Need: N*, greed and pass as the game's icons with counts, *Not chosen: N*; each line's tooltip names its players; never taller than the room the game leaves per frame.
- [ ] **The loot history's own.** After a roll, the game's loot history (its button, or the loot history window). *Expected:* the panel's choices and rolls match it.
- [ ] **Trash.** Roll on an item from trash, not a boss. *Expected:* the panel fills too; if it stays on *Waiting for the rolls…* for more than two seconds, then fills from the chat's lines, note it (the loot history did not have the drop).
- [ ] **Off.** Untick *Show Who Rolled What*. *Expected:* no panels, at once; the game's frames as before; the *Loot Rolls* window and the history still work. Tick it with a roll open: its panel comes back at once.

### The demo

- [ ] **A dungeon's roll.** Out of a group, *Roll In: The Game's Roll Frames*: `/ltm demo roll dung` (it is on no menu and not on the options page). *Expected:* a look-alike of the game's roll frame where the game's frames stand, looking as the game's own (the loot toast's border, the item's icon in its quality border, the name in its quality colour, need, greed and pass, the yellow timer running for a minute), on a purple ring (Band of the Better Half), with its panel: Varian, Tyrande, Jaina, Shaw and Player, your own line, lit, in your class colour. Within about twelve seconds the four choose and roll one by one, the leader changes. No real character's name anywhere (it is for the store's pictures). The first time in a session the item may take a moment.
- [ ] **Your choice.** Choose on it. *Expected:* the look-alike goes at once; half a second later the *Loot Rolls* window opens with the item on top, lit, its panel filling as the others choose, then the winner. With *Open the Loot Rolls Window After Your Choice* off: no window. With *Show Who Rolled What* off: the look-alike without its panel. Nothing goes to the game: `/ltm rolls` shows nothing of it.
- [ ] **You choose last.** `/ltm demo roll dung`, wait until the four have chosen, then choose. *Expected:* the roll ends at once, and the window opens with the item and its winner, never empty. With the window open already: the next run's item joins its top at once.
- [ ] **Untouched.** Let the timer run out. *Expected:* the look-alike goes; you pass; no window.
- [ ] **A raid's roll.** `/ltm demo roll raid`. *Expected:* four look-alikes stacked upwards (Vis'kag the Bloodletter, Deathbringer, Ring of Binding, Netherwind Crown); the fifth, Helm of Wrath, comes when you choose on one. Their panels in short lines: twenty-six passes and more counted, the Test players named only in the line's tooltip.
- [ ] **Items of your own.** `/ltm demo roll dung 5191,6460` (IDs split by commas, no spaces). *Expected:* those two items. An ID the game does not have is named in the chat and left out; `/ltm demo roll` alone gives the command's lines.
- [ ] **Rolling in the window.** *Roll In: The Loot Rolls Window*, `/ltm demo roll raid`. *Expected:* no look-alikes; the *Loot Rolls* window opens at once with the five items on top, newest first, our buttons and timers; a choice moves a row under the line, its timer going on; closing while one waits asks first; untouched, they end as a pass.
- [ ] **With the detection on.** *Detect Ninja Looters (Beta)* on, `/ltm demo roll dung`, then choose. *Expected:* the warrior or the rogue who needs the ring (it has intellect) gets the skull mark, the reasons in the tooltip; when the item fits all four, one who needs it carries *Last time: …*. Right-click the mark in the *Loot Rolls* window: *Exception: Agreed in the Chat* turns it into the tick, in the demo only. In the raid: the squares, one more marked for needing nearly everything. No *Suspicious Needs* window at the end.
- [ ] **Not during a roll, not in a fight.** `/ltm demo roll dung` while a real roll is open, then in a fight. *Expected:* a chat line each time, no demo.

### Ninja detection

With *Detect Ninja Looters (Beta)* on, in a group with group loot. Where the group cannot be made to need, the demo shows the marks.

- [ ] **Armor not their own.** A cloth wearer needs mail, a plate wearer needs cloth (on WoW Forever a warrior's leather is his own up to 40). *Expected:* the skull after the name, the reason in the tooltip (*Mail: not a Mage's armor*); on a BoE item *(BoE)* after it.
- [ ] **Past the level.** On WoW Forever, a warrior past level 40 needs mail. *Expected:* *Mail: not a Warrior's armor past level 40*. Note whether Forever lets warriors wear plate only from 40 (the rule the defaults follow).
- [ ] **Stats.** A warrior needs a ring or a dagger with Intellect. *Expected:* *Intellect: not a Warrior's stat*; a dagger without Intellect: no mark.
- [ ] **BoE after a greed.** A player greeds a BoE item that fits him, then needs a BoE item that does not. *Expected:* *Greed on a fitting BoE ([item]), need on this one*.
- [ ] **Needs nearly everything.** A player needs four items of four. *Expected:* *Needed 4 of 4 items in this group*, on each of his needs.
- [ ] **Last time.** Leave the group with that player marked, join another with him (or the same one again later). *Expected:* his first need there carries *Last time: needed … (the day, the place)*; after four fair choices, it goes.
- [ ] **Friends.** A friend or a guild member needs against the rules. *Expected:* no mark; untick *Never Mark Friends and Guild Members*: the mark shows.
- [ ] **The raid's squares.** In a raid, several ninjas. *Expected:* *Need: N, ninja: M*; under it, a little indented, a square in class colour per ninja, their names and reasons in the squares' tooltips; *+N* for those that do not fit; no squares' line without a ninja.

### The Ninja Rules window

- [ ] **Opening.** With *Detect Ninja Looters (Beta)* ticked: `/ltm ninja`, *Edit Rules* on the options page, the minimap menu's *Ninja Rules*. *Expected:* *Ninja Rules* with two tabs, *Classes* first, on your own class; Escape closes it; the first time in a fight it refuses with a chat line. With the detection off: `/ltm ninja` and the menu's entry show the game's dialog «To use this, turn on “Detect Ninja Looters (Beta)” in the addon's options.» with *Options* (opens the options) and *Cancel*.
- [ ] **Classes.** *Expected:* the client's classes in their colours (nine on WoW Forever); for each, *Armor* with the game's names of the types and *up to level* boxes beside cloth, leather, mail and plate; *Weapons* in three columns; *Primary Stats* (Spirit only on WoW Forever); what the class cannot equip greyed. Tick a type, untick another, type a level and press Enter, empty a box, type 99. *Expected:* each kept at once (the demo's marks follow); 99 refused; an empty box means any level; *Reset Class* and *Reset All* bring the defaults back.
- [ ] **The defaults.** On WoW Forever, look at each class. *Expected:* as they were agreed (paladin cloth, druid cloth and leather, warrior and paladin mail and leather up to 40, hunter and shaman leather up to 40). Note any that look wrong.
- [ ] **Checks.** *Expected:* no *Detect Ninja Looters (Beta)* here (it is on the options page); each check, *Strictness* (*Normal*), *Lowest Quality Judged* (the game's *Uncommon*), the friends' and the summary's checkboxes; the others greyed while the detection is off. Each applies at once to open panels; kept per profile.

### Exceptions

- [ ] **On the panel.** Right-click a marked name, then a raid's square. *Expected:* *Exception: Agreed in the Chat*; chosen, the skull becomes a green tick and the need counts no more (a *Needed 4 of 4* mark may go); right-click again: *Undo the Exception*. No menu on an unmarked name.
- [ ] **On leaving a group.** Leave a group with marked needs. *Expected:* the *Suspicious Needs* window: each need with the player in class colour, the item, the reasons and an *Exception* checkbox; ticked, it is excused (*Excused*), also in the next group's *Last time*. Left in a fight, it opens after the fight. No window without marked needs, or with its checkbox off in *Checks*.

### Moving the game's roll frames

- [ ] **On the options page.** In the loot rolls' block, first under *Roll In*: *Move the Loot Roll Frames in Edit Mode* (on) with *Edit* right after its label, not over it, and a note under it on where Edit Mode is. *Expected:* *Edit* greyed while the checkbox is off, and both with *Roll In: The Loot Rolls Window*. Off: nothing of ours in Edit Mode, and the game's roll frames where the game puts them.
- [ ] **Edit.** Tick the checkbox, press *Edit*. *Expected:* Edit Mode opens (note whether the options window closes or stays over it) with *Loot Roll Frames* picked. On WoW Forever note whether `/editmode` works at all: if not, the note's way (the game menu, Edit Mode) still does. No errors, no blocked action, nothing in the taint log about Edit Mode or the action bars.
- [ ] **In Edit Mode.** *Expected:* *Loot Roll Frames* to pick and drag, with two look-alikes on it (the demo's items, or worn gear for one the game has not loaded) and, while *Show Who Rolled What* is on, their panels at their right; Edit Mode's blue and yellow selection over all of them, covering them, picked or not. Untick *Show Who Rolled What*: no panels, the selection over the look-alikes only. Drag it, close Edit Mode; at the next roll, the game's frames stand there, stacked upwards as the game stacks them, the panels beside them.
- [ ] **Layouts.** Another Edit Mode layout. *Expected:* the game's place there until moved in that layout too.
- [ ] **Reset.** *Reset To Default* in Edit Mode. *Expected:* the game's own place again.
- [ ] **In a fight.** A roll in a fight with the frames moved. *Expected:* the frames on our place; no errors, no blocked action.
- [ ] **The rest stays.** With the frames moved, an extra action button shown (a quest or a boss that gives one) and an achievement or loot alert. *Expected:* both where the game puts them.
- [ ] **Off.** Untick *Move the Loot Roll Frames in Edit Mode* with the frames moved. *Expected:* the game's place again.

### The roll looks

The Loot Rolls window and the Roll Panel (beside the game's roll frames) each draw with a roll look: named, shared by profiles. `/ltm demo roll dung` shows both in use.

- [ ] **The window.** *Edit* beside *Loot Rolls Window Look*, then beside *Roll Panel Look*. *Expected:* *Loot Rolls Window Look: Default*, then *Roll Panel Look: Default*; the tabs *Window*, *Panel*, *Texts* and *Lines*; on the right a Loot Rolls window with a group's made-up roll to choose on (its buttons, its timer), then the thin line, a chosen one and a raid's (its short lines); and two look-alikes of the game's roll frame one over the other, a group's (a line per player) and a raid's (short lines), each with its panel beside it on the look's side. The look window opens wider than the feed's, and the look-alikes stand right of the Loot Rolls window, with *Offset* at 30 too; made narrower from its corner (or zoomed in), they go under it; widened over the tabs, beside it again. One look for both: changing it changes the group's and the raid's alike. *Reset Position* puts the Loot Rolls window back at its default place. Escape closes it; the first time in a fight it refuses with a chat line.
- [ ] **Window.** *Background and Border*: *Background* *None*, *The Game's*, *Own Color* with its *Opacity*; *Border* *None*, *The Game's*, *Line* (colour, width, opacity), *Soft Edge*. *Place and Size*: untick *Move with the Mouse*, *Scale* 50 % and 200 %. *Rows*: *New Rows* *At the Bottom*, *Gap Between Rows*. *Timer*: *Seconds*, *Timer Color* *By Time Left*, a colour of its own. *Expected:* the sample and the real window follow at once (open one with the demo); without *Move with the Mouse* the window moves only in Edit Mode; at 0.7's defaults (the game's background and border) it looks as in 0.7; the timer goes from green to red, or counts the seconds.
- [ ] **Panel.** *Background and Border* as above, without *Soft Edge* (the dark panel with the thin gold line by default). *Beside the Game's Roll Frame*: *Side* *Left*, *Right*, *Where There Is Room*; *Offset* 0 and 30; *Frame Scale* 50 % and 200 %. *Expected:* the panels follow at once; at 200 % the game's moved frames are larger, stacked without covering each other, their panels beside them; with the frames not moved (*Move the Loot Roll Frames in Edit Mode* off), the game's own size.
- [ ] **Texts.** For *Item*, *Names*, *Rolls*, *How the Roll Stands* and *Whether to Need*: *Text Size*, *Text Color* (*The Game's Colors*: the quality and the class colours; *Own Color*), *Text Style*, *Plate*. *Expected:* the panels and the window follow at once, only the text changed.
- [ ] **Lines.** Untick *Whether to Need* and *Squares in a Raid*; *A Raid From* 2 and 6 players. *Expected:* no advice line on the window's rows; no squares in a raid's panel; a group of that many players or more gets the raid's short lines.
- [ ] **Two looks.** A new look *Raid* with another background; *Loot Rolls Window Look: Raid*, *Roll Panel Look: Default*. *Expected:* the window in *Raid*, the panels in Default; *Apply* in the window, opened on another look, makes the profile use it for the element it was opened for; renaming *Raid* keeps both uses.
- [ ] **In a fight.** A roll in a fight with both looks changed. *Expected:* no errors, no blocked action.

### The Loot Rolls window

WoW Forever has a loot history window (`GroupLootHistoryFrame`) but never shows it; in a dungeon with group loot.

- [ ] **On the options page.** Under *Roll In*: *Open the Loot Rolls Window After Your Choice* (on), with its note and tooltip.
- [ ] **After your choice.** An item to roll on; choose need, greed or pass. *Expected:* the game's frame goes as always; half a second later Lootoman's *Loot Rolls* window opens at the screen's left, vertically centred, about 40 pixels from the edge (the first time in an Edit Mode layout; a place it has there wins), narrow (about 250 pixels wide), the roll at its top, lit for a moment, with the other rolls still going under it. Each row: the item (its icon, its name in its quality colour, its tooltip on hover, Shift-click links it), under it *Rolling…*, then the winner in class colour with their button's icon and roll, or *All passed*; under it, a little indented, the panel's lines as beside the game's frames, filling as the others choose.
- [ ] **You chose last.** Wait until everyone else has chosen, then choose. *Expected:* the window opens with that item and its winner, never empty; every item rolled on after it joins it.
- [ ] **It keeps them.** Leave it open through the next pulls. *Expected:* every item rolled on joins it at the top, also those you had no frame for; past three rows of five it scrolls. Drag it by its title: it stays there, also after a `/reload` and in the next session, in this Edit Mode layout, for every character using it; another layout has its own place.
- [ ] **A whole dungeon.** Keep it open from the first boss to the last, rolling on every drop, the roll history on and its window (`/ltm rolls`) open for a few of the rolls. *Expected:* no freeze when a roll ends, at the last boss no more than at the first; each item once in the window, never a second row with only the item; the roll history window fills in as the rolls end.
- [ ] **Closed.** Close it (its X, or Escape), then choose on the next roll. *Expected:* it opens again with that roll only, and any other roll still going.
- [ ] **Leaving.** With it open, leave the dungeon. *Expected:* its rows stay as they were (note any row that empties). After a `/reload` it is closed.
- [ ] **In a fight.** Choose on a roll during a fight. *Expected:* it opens and fills; no errors, no blocked action.
- [ ] **Exceptions on its rows.** With the detection on, right-click a marked name in it. *Expected:* as on the panels.
- [ ] **Its height.** Drag the corner at the window's bottom right, down, then up as far as it goes. *Expected:* the cursor of the game's resize corners; the window grows and shrinks in height only, never lower than a whole row (an item to choose on, with its buttons, timer and panel) and the next item's line, never past the screen; the rows scroll within it; the corner covers neither the scroll bar nor a row's buttons. After a `/reload` and in the next session it opens as high as you left it.
- [ ] **In Edit Mode.** Open Edit Mode. *Expected:* *Loot Rolls* listed, the window shown with two made-up rows (one to choose on, one chosen), Edit Mode's blue and yellow selection over the whole window, its rows and title included, picked or not; picked and dragged by any point of it, and its height still changed by its corner, over the selection; it keeps its place per layout; *Reset To Default* in Edit Mode, and *Reset Position* in its look window, put it back at the left. Clicking it opens the roll look window on the window's look, not a small dialog; picking another frame closes it; leaving Edit Mode hides the window and the made-up rows.
- [ ] **Off.** Untick *Open the Loot Rolls Window After Your Choice*. *Expected:* no window at your choice.

### Rolling in the Loot Rolls window

With *Roll In: The Loot Rolls Window*, in a dungeon with group loot. Note before each round whether ForeverLootRoll or another addon that replaces the game's roll frames is on: turn it off for these checks.

- [ ] **Turning it on.** *Roll In: The Loot Rolls Window*. *Expected:* nothing else happens until a roll; no dialog. On a client where it cannot work, a chat line says the game's frames stay.
- [ ] **A roll starts.** An item to roll on. *Expected:* no game roll frame; the *Loot Rolls* window opens at once (in its place), the roll on top, lit for a moment: the item, *Rolling…*, under it our buttons (need, greed, pass), 24 pixels each, the game's look, then a thin yellow timer the row's width, running down, then the panel's lines filling as the others choose.
- [ ] **The buttons.** Hover each. *Expected:* the game's word for it; a greyed need or greed (an item your class may not need) gives the game's reason in its tooltip, and takes no click. Click greed. *Expected:* a moment later the row goes under a thin line at the bottom part, the same row without its buttons, its timer still running while the others choose; the panel shows your greed as on the game's frame. No second click possible.
- [ ] **An item that binds.** Need on a bind-on-pickup item. *Expected:* the game's own question; *Cancel* leaves the row on top with its buttons, to choose again; *Okay* takes it under the line.
- [ ] **Several rolls.** A boss with two or more items. *Expected:* each on top with its buttons, newest first; chosen ones go under the line, newest first there too. Move the pointer onto a button as a new roll comes in on top: the click right after the rows moved does nothing (half a second); the next one works.
- [ ] **Untouched.** Let a roll's timer run out. *Expected:* the game passes for you; the row goes under the line.
- [ ] **Closing while a roll waits.** With a roll still on top, the window's X. *Expected:* the game's dialog *Rolls are waiting for your choice; untouched, they end as a pass. Close the window?* with *Close* and *Cancel*: *Cancel* keeps it, *Close* closes it. Escape: the window comes back at once with the same dialog. With no roll waiting, both close it at once.
- [ ] **Closed, a roll comes.** Close it (after *Close*), then the next roll. *Expected:* it opens with the new roll and every roll still waiting on top.
- [ ] **In a fight.** A roll during a fight; choose with our buttons. *Expected:* it works; no errors, no blocked action.
- [ ] **After a /reload.** `/reload` during a roll. *Expected:* the game's frame for that roll shows as well as our row; either works.
- [ ] **Turning it off.** *Roll In: The Game's Roll Frames*. *Expected:* the game's dialog *The game's roll frames come back after a reload. Reload now?*; *Reload* reloads, and the game's frames are back; *Cancel* keeps the choice, the game's frames back at the next reload.
- [ ] **Hidden interface.** Alt+Z with the window open, then again. *Expected:* the window comes back with its rows.

### Whether to need

On the Loot Rolls window's rows, with Forever Leveling BiS (WoW Forever) or Pawn installed; with neither, no line.

- [ ] **On the options page.** With neither addon. *Expected:* under the two looks, a white frame: «Advice on whether to need comes with Forever Leveling BiS, which is not installed.» and *Copy the Forever Leveling BiS Address*, Pawn not named. The button opens the small window with the address to copy. With either addon installed (and `/reload`), no frame, whether or not it answers.
- [ ] **Forever Leveling BiS.** A roll on gear you can wear. *Expected:* under *Rolling…*, *Main spec: +12.3 (Forever Leveling BiS)* in green for an upgrade, the same with a minus in grey for one that is not; nothing for an item you wear, can not wear, or that is not gear. The number matches the one in its own tooltip line for the main spec. Its off spec lines show in the item's tooltip only.
- [ ] **Pawn.** Without Forever Leveling BiS, with Pawn and a scale for your spec (and one for an off spec, if you like). *Expected:* *Upgrade: +15% (Pawn: <scale>)* in green, the best of the scales shown, or *Not an upgrade (Pawn)* in grey; the same numbers as Pawn's tooltip.
- [ ] **Both.** *Expected:* only Forever Leveling BiS's line.
- [ ] **Not loaded yet.** The first roll after a login on an item you have never seen. *Expected:* the line comes a moment later.
- [ ] **Self-test.** `/ltm debug selftest`. *Expected:* *Forever Leveling BiS: working* or *not installed*, *Pawn: working* or *not installed*; with Pawn installed, *working*, never *loaded, but without its API or not ready*.

### The roll history

- [ ] **Opening.** `/ltm rolls`, *Roll History* at the right end of *Keep the Roll History*'s row on the options page (greyed while it is off), *Roll History* in the minimap menu after *Ninja Rules*. *Expected:* the *Roll History* window; Escape closes it; the first time in a fight it refuses with a chat line. With the history off, the command and the menu ask to turn on “Keep the Roll History”.
- [ ] **Empty.** On a character with no rolls kept. *Expected:* a line saying so; *Clear the History* greyed.
- [ ] **The groups.** After two dungeon runs. *Expected:* on the left, newest first, each with its day, its places, how many drops and players, and a skull where needs were marked (detection on); the newest shown on the right.
- [ ] **A group.** *Expected:* its players in class colours with *Need, greed, pass, won* and, with marks, the skull and how many; then its drops in time order, each with its time and place under the item, the winner with their button and roll, and the choices beside it as on the panels.
- [ ] **A player.** Click a name, in the players or on a drop's line. *Expected:* *Back* appears; their counts over every group with them, then each group, newest first, with the drops they chose on, their choice and roll under each item. *Back* returns to the group.
- [ ] **The search.** Type part of a name in another case (on the Russian client, a Cyrillic name too). *Expected:* only the groups with such a player; Enter shows that player; the box's clear button brings every group back.
- [ ] **Filters.** *Lowest Quality*: *Rare*. *Expected:* the green items go, and it is kept per profile. *Only Marked Needs* (greyed while the detection is off): only the drops with a marked need; in a player's view, those where theirs was marked.
- [ ] **Exceptions.** With the detection on, a marked need has an *Exception* checkbox beside its line (beside the drop in a player's view). Tick it. *Expected:* the skull becomes the green tick; the group's skull and counts follow; a *Last time* mark it caused in a later group may go; an open *Suspicious Needs* window and the panels follow. Untick: marked again. In a raid's drop: the right click on its square, as on the panels.
- [ ] **Deleting.** Right-click a group, *Delete This Group*. *Expected:* the game's dialog says it cannot be undone; *Cancel* keeps the group, *Delete* removes it. *Clear the History*: the same for every group. Delete the open group while still in it: the next drop starts a new one.
- [ ] **Items not loaded.** After a login, open a group from days ago. *Expected:* the items' names at once, their icons a moment later.

### The made-up history

- [ ] **The demo.** `/ltm demo rollhistory`. *Expected:* *Roll History (Demo)* on three made-up groups, the roll demo's: two runs of Varian, Tyrande, Jaina, Shaw and Player on dungeon items, and a raid of forty on Onyxia's items, where the Test players pass on everything (the first time some items may take a moment; one the client lacks is left out). Player's lines are lit as your own. With the detection on: Shaw marked for needing everything in the first run, one of those needs excused, *Last time* on his need in the second; three heroes of the raid marked. Exceptions and *Clear the History* there touch only it; `/ltm rolls` afterwards shows your own history. No real character's name (it is for pictures).
- [ ] **The Suspicious Needs window's demo.** *Detect Ninja Looters (Beta)* on: `/ltm demo exceptions dung`, then `/ltm demo exceptions raid`. *Expected:* the *Suspicious Needs* window, as after leaving a group: Shaw's needs of the first run, one ticked already; then the raid's three who needed everything, each need with its reasons. Ticking one touches only the made-up group. With the detection off: a chat line, no window.
- [ ] **Full.** `/ltm demo rollhistory full`. *Expected:* 30 groups, 400 drops; opening, scrolling and choosing groups stay quick (note any stutter).

### The history and debugging

- [ ] **Kept by group.** Run a dungeon, `/ltm debug rolls` in the middle and after leaving. *Expected:* the open rolls and their drops; the group with the day it began and its last drops (place, players, winner). `/reload` in the middle: the same group goes on.
- [ ] **In the bug report.** *Expected:* under the options, `Loot rolls: on; detection …, strictness …; classes with changed rules …; history … groups, … drops; live window …`, then the roll frames' line.
- [ ] **The game's strings.** `/dump LOOT_ROLL_NEED`, `/dump LOOT_ROLL_ROLLED_NEED`, `/dump LOOT_ROLL_WON`, `/dump LOOT_ROLL_ALL_PASSED`. *Expected:* note the texts (the chat fallback reads them).
- [ ] **Names in the chat.** On WoW Forever, after a roll, the chat's roll lines. *Expected:* note how a name of two words is written there.

## The journal and bug reports

- [ ] **Errors kept.** Make an error Lootoman catches, if one is at hand (otherwise skip). *Expected:* `/ltm debug log` prints it with its time even while the extended log is off, then «The extended log is off: /ltm debug log on»; it is in *Bug Report* under *Errors this session*, with the start of its stack; BugSack has it too.
- [ ] **Extended log.** `/ltm debug log on`, loot a few things, `/ltm debug log`. *Expected:* nothing in the chat while looting; the last 20 lines, each with its session time; `/ltm debug log 50` prints 50; `/ltm debug log off` says errors are still kept; `/ltm debug log maybe` says what it takes.
- [ ] **Cleared.** `/ltm debug log clear`, then `/reload`. *Expected:* a chat line says the journal is cleared; the saved log and errors are empty and no self-test is kept (`LootomanDB.sections.diagnostics`).
- [ ] **Self-test in the chat.** `/ltm debug selftest`. *Expected:* only `All checks passed.` and «The full report is in the bug report window: /ltm report»; every line is in the saved self-test.
- [ ] **The bug report window.** *Bug Report* in the minimap icon's menu, then in the addon compartment, then `/ltm report` with the icon hidden.
  - *Expected:* titled *Bug Report*: what to do, *Extended Log* (ticked while the log is on; its tooltip says it records for every character), *Where to send it* with the issues address, the report in a scrolling box, *Select All*, *Refresh*, *Clear the Log*, and the line about BugSack at the bottom.
  - Click the address: it is selected; typing in it or in the report changes nothing. *Select All*, Ctrl+C, paste elsewhere: the whole report.
  - The report's first line names the addon's version, the client, the game, the locale and the date; then *Self-test*, *Errors this session*, *Extended log*, *Options that differ from the defaults* (with the feed look's), *Related addons loaded*. Search it for your character's name and realm: neither is there.
  - Tick *Extended Log*: the report shows the log's lines; *Refresh* builds it again; *Clear the Log* empties it.
  - Escape closes it. Opened for the first time in a fight, it refuses with a chat line.

## Debug commands

- [ ] **demo loot.** `/ltm demo loot` alone. *Expected:* the pieces it takes, in English. Then each set below; *Expected:* the rows come as for real loot (merged, the junk row, the minimum quality, the delay between rows), and a piece it cannot read is named in the chat:
  - every kind of row: `/ltm demo loot 2589x5 2592 exp+12345 rep["Stormwind"]+250 rep["Stormwind"]-25 gold+1.2345`, and a faction with a space in its name (`/ltm demo loot rep["Steamwheedle Cartel"]+50`);
  - junk in one row: `/ltm demo loot 4865x3 2589` (a gray pelt, a cloth), and a Shift-clicked link of a gray item from the bags with `x2`;
  - the delay between rows: `/ltm demo loot 2589 2592 4306 4338 14047 2770 2771 2772`;
  - an item the client has not seen this session: it comes a moment later; `/ltm demo loot 999999` names it as not existing;
  - a bad piece: `/ltm demo loot dance 2589x0 gold+0.00001`;
  - with the loot feed off: one line says so.
- [ ] **debug junk.** `/ltm debug junk` with a gray item's link, a marked one, a suggested one (soulbound gear your class cannot use) and an ID you do not hold. *Expected:* the decision and why (gray, marked junk, marked not junk), the mark, the stacks in the bags, the suggestion rule or *no*, whether a quest wants it, the usable kind, and the prices; the same with junk management off.
- [ ] **debug bags.** With a full reagent bag, `/ltm debug bags`. *Expected:* each bag with its kind, family and free slots; the totals; the look's three thresholds, the reagent one *reached* if it is on; the warning's text as the feed shows it.
- [ ] **The demos.** `/ltm demo`. *Expected:* the demos listed, `exceptions`, `loot`, `roll` and `rollhistory`; neither `/ltm help` nor `/ltm debug help` names them. `/ltm demo roll dung` out of a group: the loot rolls' demo plays (the checks under *The demo*).
- [ ] **debug target.** Point at a herb you can gather, one you cannot, a chest and nothing. *Expected:* the target's facts, its kind and why it sparkles or not, and the game settings the highlights hold (*held*); *no soft target* with nothing.

## Minimap icon

- [ ] **The icon.** Log in. *Expected:* a round icon with Lootoman's picture (a bag of coins and a purple gem) at the minimap's bottom left, sharp, its corners hidden under the round border; its tooltip *Lootoman* and the version, *Click: options*, *Right-click: menu*, *Drag: move*. A click opens the options.
- [ ] **The menu.** Right-click it. *Expected:* *Options*, *Loot Feed Look*, *Highlight Look* (on WoW Forever only), *Loot Rolls Look* (the roll look window on the profile's *Loot Rolls Window Look*, with either *Roll In*), *Junk*, *Ninja Rules*, *Roll History*, *Bug Report*, each opening its window, and no demo. Turn junk management off and choose *Junk*, turn the loot feed off and choose *Loot Feed Look*, on WoW Forever untick *Highlight Lootable Objects* and choose *Highlight Look*, untick *Detect Ninja Looters (Beta)* and choose *Ninja Rules*. *Expected:* each time the game's dialog «To use this, turn on “…” in the addon's options.» naming the option, with *Options* and *Cancel*; the same from `/ltm junk`, `/ltm feed` and `/ltm ninja`.
- [ ] **Dragging.** Drag it round the minimap, `/reload`. *Expected:* it follows the edge and stays where it was put; another character has it at the bottom left. In Edit Mode, make the minimap bigger and smaller: the icon stays on its edge.
- [ ] **Square minimap.** With a minimap addon that makes the map square (if one is at hand). *Expected:* the icon goes along the square's edge.
- [ ] **The checkbox.** At the top right of the options page, on the title's line: *Show the Minimap Icon* in small letters with its checkbox right of it; only the two light on hover. Untick it. *Expected:* the icon goes at once, also in a fight; another character still has it; its tooltip says *For this character.*
- [ ] **The addon compartment.** The game's addon compartment button by the minimap. *Expected:* *Lootoman* with its picture, also with the minimap icon hidden: a click opens the options, a right click the menu, its tooltip as the icon's. On WoW Forever, only if there is no compartment button: `/dump AddonCompartmentFrame ~= nil`; `false`, the client has no compartment and there is nothing to check; `true`, it has one that is hidden: note it.
- [ ] **The addon list.** The game's AddOns list, at character selection and from the game menu. *Expected:* Lootoman with its picture beside its name.
- [ ] **Buttons collectors.** With a minimap button collector (if one is at hand). *Expected:* it finds *LootomanMinimapButton*.

## Taint

- [ ] **Taint log.** After the rounds above, `/reload` and look at `Logs/taint.log`. *Expected:* no lines blaming Lootoman for the loot window, the merchant frame, the game menu, a protected action of the loot feed's use button, the game's roll frames or the bottom frames beside them (the extra action button).

## Russian client

- [ ] **Strings.** Game language Russian. *Expected:* every option, menu, window and message in Russian, the new ones too: *Розыгрыши добычи* with *Где роллить*, *Вид таблички розыгрыша*, *Вид окна «Розыгрыши добычи»*, *Вести историю розыгрышей*, *Определять ниндзя-лутеров (бета)*, the look windows' tabs and parts (*Фон*, *Рамка*, *Мягкий край*, *Подложка*), *Вид подсветки*, *Цены аукциона*; *Вид ленты*, *Лента* and *Оформление* in the look window, *С фоном*, *Кнопка у окна добычи*, *Кнопка у сумок*, *У торговца*, *Выбросить хлам*, *Продать хлам*, *Список хлама*, *Отчёт об ошибке*, *Иконка у мини-карты*, *Расширенный журнал*, *Предложения*, *Изменить список хлама*, and the Auto Loot box's header with the game's own names; on WoW Forever *Подсвечивать объекты с добычей* with *Травы*, *Руда*, *Сундуки*, *Объекты заданий* and *Только травы и руду, которые можно собрать*. Nothing is cut off in the main page's dropdowns. The loot rolls: *Показывать, кто что выбрал*, *Определять ниндзя-лутеров*, *Правила ниндзя* with *Классы* and *Проверки*, *Показать демо*, *Подозрительные ниды*, *Ждём бросков…*, *Нид: …*, *Не выбрали: …*; the reasons read without broken grammar; nothing cut in the panels or the window.
- [ ] **Feed messages.** Loot items and gain reputation. *Expected:* rows like «Репутация Штормграда +250» («Фракция «…»» for a faction name the message does not decline); the self-test still shows `20 of 20`.
- [ ] **Numbers.** With a look of icons, loot money and gain experience in the thousands; point at the experience row. *Expected:* note the decimal point the client gives ("1.23" or "1,23"), the K and M, and the thousands separator in the tooltip.
