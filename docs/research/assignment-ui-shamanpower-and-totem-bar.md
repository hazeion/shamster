# How ShamanPower and the game's totem bar handle assigning totems

Research ticket for Shamster. Written 2026-12-04. Nothing here was tested in a running game: every UI description is a reading of source code or documentation, and is marked as such.

**Tags.** CONFIRMED = I read it on the cited source. UNVERIFIED = inferred, taken from a page summary only, or not checkable here.

**Sources used (short names used below).**

| Short name | What | Where |
|---|---|---|
| `B-lua` | Blizzard totem bar code, Forever branch, build 1.60.1.71139 | `<research-downloads>/dl-messaging/uisrc-forever-full/wow-ui-source-forever/Interface/AddOns/Blizzard_ActionBar/Shared/MultiCastActionBarFrame.lua` = https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ActionBar/Shared/MultiCastActionBarFrame.lua |
| `B-xml` | Its layout file | same folder, `MultiCastActionBarFrame.xml` |
| `B-ovr` | Forever override | `.../Blizzard_ActionBar/Camelot/MultiCastActionBarOverrides.lua` |
| `B-btn` | Generic action button code the totem buttons inherit | `.../Blizzard_ActionBar/Shared/ActionButton.lua`, `.../Blizzard_ActionBar/Mainline/ActionButtonTemplate.xml` |
| `B-const` | Totem constants | `.../Blizzard_FrameXMLBase/Constants.lua` lines 224-248 |
| `SP` | ShamanPower v3.0.9.21, commit 34d1ae0 (2026-11-29), All Rights Reserved | `<research-downloads>/dl/shamanpower/repo/` = https://github.com/taubut/ShamanPower |
| `SP-assign` | The assignment window | `SP` + `ShamanPower_Config/Assign.lua` (1,469 lines, read in full) |
| `SP-core` | The assignment engine | `SP` + `ShamanPower.lua` |
| `SP-sets` | Call preset sync | `SP` + `ShamanPowerTotemSets.lua` |
| `PP` | PallyPower (Forever build), All Rights Reserved | `<research-downloads>/dl-assignui/pallypower/` = https://github.com/AznamirWoW/PallyPower |

The local Blizzard files in `scratchpad/dl/uisrc/` are byte-identical to the full-tree copies (checked with `diff`).

---

## Answer

- **The game's bar is "hover, click the small arrow, pick an icon".** Each of the four element slots shows the totem stored for the current Call. Hovering a slot shows a small arrow tab above it; clicking the arrow opens a vertical column of icons (an "empty" entry first, then the totems valid for that element); clicking an icon stores it in that slot of the current Call and closes the column. The Call button on the left has the same arrow, and its column lists the Call spells the player knows; picking one switches which preset the four slots show. Clicking a filled slot casts that one totem. There is no right-click behaviour of its own.
- **ShamanPower's window is a grid you cycle through.** One row per shaman who runs ShamanPower, four element cells per row. Left-click or wheel-down steps a cell to the next totem, right-click or wheel-up to the previous one. There is no list to pick from in the cells. Leaders and assistants can change every row; anyone else only their own row, unless the target switched on "Free Assignment". The change reaches the other shaman's bar and their Call of the Elements preset silently.
- **Where it is hard to follow.** The strongest evidence: cycling instead of picking (source, plus the author's own later features that avoid it), clearing a slot (a user complaint on GitHub, issue 5), the Call-sync switch being hard to find (the author records a Discord report), and shamans without the addon being invisible (the addon's own tour text). The rest of the list in section 3 is my reading of the code: no sign of which totems a shaman knows, no notice to the assigned shaman, one "assignment" doing four jobs at once, unexplained name colours, and a window that has grown three extra strips on Forever.
- **External complaints are thin.** CurseForge comments (197) could not be loaded, Reddit is blocked to this tool, and the project's Discord is not readable. Only GitHub issues and the author's own notes were available.

---

## 1. The game's totem bar (Blizzard `MultiCastActionBarFrame`)

Everything in this section is CONFIRMED as a reading of `B-lua` / `B-xml` unless marked. None of it was observed on screen.

### 1.1 What the bar shows

| Claim | Status | Source |
|---|---|---|
| The bar loads on Forever: the TOC loads the shared file for game types `camelot, wrath, cata` plus a `camelot`-only override. "Camelot" is Forever's game-type name. | CONFIRMED | `.../Blizzard_ActionBar/Blizzard_ActionBar.toc` lines 53-55 |
| Three pages of four buttons: `NUM_MULTI_CAST_PAGES = 3`, `NUM_MULTI_CAST_BUTTONS_PER_PAGE = 4`. | CONFIRMED | `B-lua` 5-6 |
| Left to right: one Call button (`MultiCastSummonSpellButton`), up to four element slots, then one Totemic Recall button (`MultiCastRecallSpellButton`). Buttons are 30x30, 8 px apart, in a 230x38 frame. | CONFIRMED | `B-xml` (frame and button definitions); `B-lua` 975-984, 1056-1060 |
| Slot order is **Earth, Fire, Water, Air** (`SHAMAN_TOTEM_PRIORITIES`). The game's internal slot numbers are Fire 1, Earth 2, Water 3, Air 4. | CONFIRMED | `B-const` 226-238; `B-lua` 273-274. ShamanPower's changelog also says "Blizzard's order (Earth, Fire, Water, Air)": `SP` `CHANGELOG.md` line 790 |
| A slot is only shown when `GetTotemInfo(slot)` and `GetMultiCastTotemSpells(slot)` both return something. Hidden slots are packed out, so a low-level shaman sees fewer than four. | CONFIRMED | `B-lua` 273-309 |
| The whole bar is shown when at least one slot is active (or in Edit Mode) and the main action bar is not overridden. It is an Edit Mode system ("Totem Action Bar"). | CONFIRMED | `B-lua` 332-338; `B-xml` (`EditModeTotemActionBarSystemTemplate`) |
| The Call button is shown only when the Call spell for the current page is in the spellbook. Without it, the slots shift left into its place. So the slots exist before the first Call is learned. | CONFIRMED | `B-lua` 945-1006. ShamanPower says the same: `SP-sets` 83-85 |
| The Call spells are 66842, 66843, 66844 (Elements, Ancestors, Spirits); recall is 36936. | CONFIRMED | `B-const` 240-248 |
| Each slot is two stacked widgets: a slot button underneath (element-coloured border plus "empty" art from `Interface\Buttons\UI-TotemBar`) and, per page, an action button on top that shows the stored totem's icon. Only the current page's four action buttons are visible. | CONFIRMED | `B-xml` (`MultiCastSlotButtonTemplate`, `MultiCastActionPage1..3`); `B-lua` 14-65, 396-409, 467-483 |

### 1.2 Filling a slot, step by step

1. **Hover a slot.** A small arrow tab (28x18, element-coloured) appears directly above the slot. It is one shared button (`MultiCastFlyoutFrameOpenButton`) re-parented to whichever slot is hovered. It hides again when the mouse leaves both the slot and the tab. CONFIRMED: `B-lua` 378-394, 452-460, 807-830; `B-xml` (open button anchored bottom-to-top of its parent).
2. **Click the arrow.** `MultiCastFlyoutFrame_ToggleFlyout` opens a vertical column anchored above the slot. Clicking the arrow again closes it. CONFIRMED: `B-lua` 799-801, 615-648.
3. **What the column lists.** Bottom entry: an "empty" icon (spell 0) drawn with that element's empty-slot art; its tooltip is the string `MULTI_CAST_TOOLTIP_NO_TOTEM`. Above it: one 24x24 icon per spell returned by `GetMultiCastTotemSpells(slot)`, in the order the game returns them, each with the normal spell tooltip. A close arrow sits at the top. No names, only icons. CONFIRMED: `B-lua` 715-783, 537-560; `B-xml` (`MultiCastFlyoutButtonTemplate`, `MultiCastFlyoutFrameCloseButton`).
4. **Which totems appear.** The list is whatever the game says is valid for that slot. Addon authors report this is the totems the player has learned (an empty list means "knows no totem for that slot yet"; "Searing not listed yet" for a new shaman). CONFIRMED as addon-author statements: `SP-sets` 156-158 and 21-23. The wiki page for the function does not say "known only": UNVERIFIED there (https://warcraft.wiki.gg/wiki/API_GetMultiCastTotemSpells, read via summary).
5. **Click an icon.** The handler calls `SetMultiCastSpell(<action slot of the current page's button>, spellId)` and closes the column. The column's buttons register for any mouse button, so left and right click do the same thing. Picking the "empty" entry writes spell 0, which clears the slot. CONFIRMED: `B-lua` 507-527.
6. **Closing.** The column closes on a pick, on its close arrow, on a second click of the open arrow, or when a slot's totem is cast. The three-second auto-close and the close-on-mouse-out code are commented out, so it otherwise stays open. CONFIRMED: `B-lua` 462-465, 576-613, 790-792.

ShamanPower's setup tour describes the same sequence for Blizzard's bar as "arrow, pick, close". CONFIRMED: `SP` `CHANGELOG.md` line 724.

### 1.3 Switching between the three Call presets

- Hovering the Call button shows the same arrow tab above it; clicking it opens a column listing the Call spells the player has in the spellbook (icons, Elements at the bottom). CONFIRMED: `B-lua` 926-938, 650-713, 945-951.
- Clicking one calls `ChangeMultiCastActionPage(page)`: it hides the old page's four action buttons, shows the new page's, and re-points the Call button so its icon and its cast become that Call. CONFIRMED: `B-lua` 353-362, 514-521.
- The page is plain UI state, set to 1 when the frame loads. So after a login or reload the bar shows Call of the Elements again. The stored totems themselves live in action slots and are not affected. CONFIRMED (code reading): `B-lua` 213-218. A 2009 Wrath review reports shamans "seeing the Totem Bar reset on logging": https://www.engadget.com/2009/08/09/totem-talk-four-totems-for-the-price-of-one/ (via summary).
- The preset slots are ordinary action slots: `action = buttonID + (multiCastBarIndex - 1) * 12`, with `buttonID = (page - 1) * 4 + game slot`. CONFIRMED: `.../Blizzard_FrameXML/SecureTemplates.lua` 666-685; `SP-sets` 89-97.

### 1.4 Clicks, right-clicks, drag

| Gesture | What the code does | Status |
|---|---|---|
| Left-click the Call button | `CastSpellByID` of the current page's Call spell. | CONFIRMED: `B-lua` 922-924, 1008-1010 |
| Right-click the Call button | Same as left-click: the button registers `AnyUp` and has one handler. | CONFIRMED (code reading): `B-lua` 837-838 |
| Left-click a filled slot | The action button is a normal secure action button (`type = "action"`), so it casts that one totem. Afterwards the flyout is force-closed. | CONFIRMED (code reading): `B-btn` `ActionButton.lua` 454-470; `B-lua` 462-465 |
| Right-click a filled slot | No totem-bar-specific handler exists. The generic action button treats a right-click as a click (its only right-click special case is pet autocast), so it should also cast. | CONFIRMED that no special handler exists; resulting behaviour UNVERIFIED in game. `B-btn` `ActionButton.lua` 1396-1427 |
| Click an empty slot | Nothing to cast. The only way to fill it from the bar is hover, arrow, pick. | CONFIRMED (code reading) |
| Drag | The buttons inherit generic drag handlers (`PickupAction` when bars are unlocked or the pickup modifier is held; `PlaceAction` on drop). Whether the game accepts dragging a totem from the spellbook onto a slot, or off it, is not shown by this code. | Handlers CONFIRMED: `B-btn` `ActionButton.lua` 1429-1445. Behaviour UNVERIFIED |
| Totemic Recall button | Casts spell 36936. No flyout. | CONFIRMED: `B-lua` 1022-1078 |
| ALT while hovering | A modified-click named `SHOWMULTICASTFLYOUT` (default ALT) exists, but the code that would open the flyout on it is commented out. | CONFIRMED: `.../Blizzard_FrameXML/Bindings_Camelot.xml` line 1552; `B-lua` 382-388, 932-937. Net effect UNVERIFIED |

### 1.5 How an empty slot looks

- The slot button under each action button draws element-specific "empty" art (`SLOT_EMPTY_TCOORDS`) and an element-coloured border; the same art is the "empty" entry in the flyout. When the action slot holds nothing the action button hides its icon. CONFIRMED: `B-lua` 14-65, 396-409, 758-763; `B-btn` `ActionButton.lua` 632-640.
- Whether the modern action-button frame art (`SlotBackground` / `SlotArt` in the Mainline template that Forever uses) draws over that totem art is UNVERIFIED. The Forever override only resizes four highlight textures. `B-ovr`; `B-btn` `ActionButtonTemplate.xml` 32-33.

### 1.6 What the wiki adds

- The wiki's "Totem Bar" page describes the 2009 feature in general terms ("could be changed via drop menu", "Clicking the respective button will drop that totem") and does not cover Forever or the arrow mechanism. It lists the element order as Air, Water, Earth, Fire, which conflicts with the Forever source above; the source is the better authority. CONFIRMED (via summary): https://warcraft.wiki.gg/wiki/Totem_Bar
- `SetMultiCastSpell(actionID, spellID)` and `GetMultiCastTotemSpells(slot)` are listed for Forever 1.60.1. The wiki gives action IDs 133-144 for both; Blizzard's own bar calls `GetMultiCastTotemSpells` with slot 1-4. CONFIRMED (via summary) for the wiki; CONFIRMED for the code: `B-lua` 275, 623-625. https://warcraft.wiki.gg/wiki/API_SetMultiCastSpell , https://warcraft.wiki.gg/wiki/API_GetMultiCastTotemSpells

---

## 2. ShamanPower's assignment window

Version read: 3.0.9.21. The window was rebuilt from scratch in v2.0.0 (2026-08-28), replacing an XML window ported from PallyPower (`SP` `CHANGELOG.md` lines 940, 955). I did not read the old window.

### 2.1 Opening it

- `/sp totems`, `/spa`, `/spassign`; left-click the minimap icon; right-click the totem bar's drag handle; a keybind; a button on a settings page; the minimap right-click menu. CONFIRMED: `SP` `README.md` 47, 52; `SP-assign` 1421-1426, 1465-1467; `SP` `ShamanPowerValues.lua` 71; `SP` `ShamanPowerMinimapMenu.lua` 243.
- Opening it rescans your spells and, in a group, broadcasts your own data and asks everyone else for theirs. CONFIRMED: `SP-assign` 1312-1326.

### 2.2 What the window shows

Screenshot read: `SP` `screenshots/07-totem-assignments-window.png` (a TBC-client capture with one shaman). It shows a header "ShamanPower / TOTEM ASSIGNMENTS", a "Free Assignment" switch and a close button; column heads SHAMAN, ES, EARTH, FIRE, WATER, AIR; one row with the name, a "Twist" tick and one icon per column; and a footer with Tools, Refresh, Clear, Auto-Assign. CONFIRMED (viewed).

| Per shaman | Shown? | Detail | Source |
|---|---|---|---|
| Name | Yes | Plain text. Colour encodes permission: normal = you can change this row; a green-ish "on" colour = that shaman is a leader you cannot change; warning colour = you cannot change it. No legend. An accent bar marks your own row. | CONFIRMED: `SP-assign` 475-479, 561-590 |
| Class | No | Every row is a shaman. | CONFIRMED |
| Spec | Forever only | "Ele" / "Enh" / "Resto" in small text under the name, guessed from talents and sent as its own message. | CONFIRMED: `SP-assign` 122-131, 572-583; `SP-core` 19115-19123 |
| Raid group | Forever only, raid only | "group N" in the same small line. Rows are sorted by name, not by group. | CONFIRMED: `SP-assign` 112-120, 579-581; `SP-core` 20588-20602 |
| Which totems they know | **No** | The data exists (each client broadcasts its known totems) but the rows do not show it. | CONFIRMED: `SP-core` 19328-19347 (sent), `SP-assign` 561-647 (not drawn) |
| Four assignments | Yes | One 84x50 cell per element in the order Earth, Fire, Water, Air: totem icon only, or a dash when empty. The totem's name is only in the tooltip. | CONFIRMED: `SP-assign` 44-49, 376-432, 618-631 |
| RAID / CLASH tag | Forever only | A small tag on a cell whose totem reaches the whole raid; CLASH when Windfury and Flametongue are both assigned. | CONFIRMED: `SP-assign` 76-82, 400-413, 634-644 |
| Earth Shield target | Not on Forever | A column with a member picker (click opens a list of group members with class colour and group number; right-click clears). Width is zero where Earth Shield does not exist. | CONFIRMED: `SP-assign` 28-29, 290-301, 455-468 |
| Twist | Not on Forever | A tick under the name. | CONFIRMED: `SP-assign` 496-501; `SP-core` 2075 |

Other parts of the window:

- **Free Assignment** switch in the header. It is your own setting ("Let anyone in the group change your assignments"). CONFIRMED: `SP-assign` 1074-1097.
- **Raid Buffs strip** (Forever, in a raid only): four chips, Strength of Earth, Grace of Air, Windfury, Flametongue, each naming who is assigned it ("no one yet", "Name +1"). Clicking a chip opens a list of the shamans who know that totem; picking one assigns it directly. This is the one place the window uses a pick-list for totems, and it goes totem-to-shaman rather than shaman-to-totem. CONFIRMED: `SP-assign` 811-966; `SP` `CHANGELOG.md` line 418.
- **Raid Resistance strip** (Forever): three ticks, "Need Fire / Frost / Nature Resistance". A tick is a request: the addon picks one shaman, whose client shows Accept / Pass (or applies at once with Free Assign or auto-accept). CONFIRMED: `SP-assign` 650-808; `SP` `CHANGELOG.md` line 751.
- **Footer**: Tools (menu: Totem Range, Raid CDs, ES Tracker, Options), Refresh, Clear, Auto-Assign, and a "Locked in combat" label. CONFIRMED: `SP-assign` 1165-1224.
- Up to 10 rows before the body scrolls. Empty state: "No shamans in your group". CONFIRMED: `SP-assign` 38, 1298-1300.

### 2.3 How someone is assigned

| Step | Behaviour | Source |
|---|---|---|
| Change a cell | **Left-click or wheel-down: next totem. Right-click or wheel-up: previous totem.** The sequence is a fixed list per element, ending in "none" and wrapping. No list, no drag. | CONFIRMED: `SP-assign` 313-340 |
| Optional right-click | A setting (Settings > Bars > Totem Bar > Clicks > Right-Click Action) changes right-click to "Clear Assignment". Default is "Previous Totem". | CONFIRMED: `SP` `ShamanPowerOptions.lua` 12852-12863 |
| What the cycle steps through | Every totem that exists in this game client for that element, in the addon's own table order (Air: Windfury, Grace of Air, then the utility totems Grounding, Nature Resistance, Windwall, Sentry, then none; Wrath of Air and Tranquil Air sit in the table but are stepped over where the client lacks them). It skips totems the *game* lacks, not totems the *target shaman* has not learned. | CONFIRMED: `SP-core` 18960-18990; `SP` `ShamanPowerValues.lua` 557-593 |
| Yourself | Same cells on your own row. Also outside the window: right-click a totem in your totem bar's hover flyout; pick a totem on Blizzard's own bar (Forever); apply a loadout. | CONFIRMED: `SP` `README.md` 65; `SP-sets` 390-399; `SP-core` 23241-23282 |
| Sending | The local grid changes at once. An `ASSIGN <name> <element> <index>` message goes out on a timer two seconds after each click. | CONFIRMED: `SP-core` 18997-19006 |
| Combat | Cells dim, a red "Can't change assignments in combat" error appears on click, and the footer says "Locked in combat". | CONFIRMED: `SP-assign` 160-168, 632-633, 1218-1224 |

### 2.4 Permissions

- You can always change your own row. You can change another row if you are group leader or assistant, or if that shaman has Free Assignment on. In an instance-finder group inside an instance, leadership does not count: only self or Free Assignment. CONFIRMED: `SP-core` 20552-20563.
- The receiving client re-checks: it accepts a change to someone other than the sender only if the sender is a leader/assistant in its own roster, or the receiver's own Free Assignment is on. CONFIRMED: `SP-core` 20389-20402.
- Tooltip on a cell you cannot change: "Group leader or assistant only". CONFIRMED: `SP-assign` 369-372.
- Clear: a leader clears everyone and broadcasts; anyone else clears only their own row. No confirmation step. CONFIRMED: `SP-core` 1871-1887.
- Auto-Assign: clears, then assigns by group make-up, spec and (Forever) raid-wide totems, keeping the totems of shamans the presser cannot control. Its tooltip says leader or assistant only when grouped. No confirmation step. CONFIRMED: `SP-core` 20962-20995, 21081-21110; `SP-assign` 1190-1197. I did not trace the leader check fully (UNVERIFIED in detail).

### 2.5 Feedback each side gets

- **The assigner** sees the icon change in the grid immediately. Nothing shows whether the other client received or applied it. CONFIRMED: `SP-assign` 313-327; no acknowledgement message exists in `SP-core` 20246-20510.
- **The assigned shaman** gets no message, sound or prompt. Their totem bar button, macros and Call preset change. I found no notification code in the `ASSIGN` branch or the refresh it queues, and a text search for likely phrases found none. CONFIRMED by reading `SP-core` 20222-20231 and 20389-20402; absence is grep-based.
- The resistance-request feature is the exception: it asks, with Accept / Pass. CONFIRMED: `SP` `CHANGELOG.md` line 751.

### 2.6 Shamans without the addon, unlearned totems, party groups

- **Without the addon: not shown at all.** A row exists only for yourself and for shamans whose client sent a `SELF` message. The setup tour says so: "Only shamans with ShamanPower appear here." CONFIRMED: `SP-core` 19249, 20306-20309, 20588-20609; `SP` `ShamanPower_Config/Wizard.lua` 338.
- **Unlearned totems:** each client broadcasts which totems it knows, and Auto-Assign and the Raid Buffs picker respect that. The manual cycle does not, so a leader can land on a totem the shaman cannot cast. On the shaman's side the preset write then skips that slot without saying so. CONFIRMED: `SP-assign` 99-103, 823; `SP-core` 18975-18987; `SP-sets` 171-176, 224-268.
- **Party groups:** no group layout. Group number is small text under the name on Forever. On Forever, ShamanPower treats Strength of Earth, Grace of Air, Windfury, Flametongue and the three resistance totems as reaching the whole raid ("since the 10-15 patch"), which is why it added the Raid Buffs strip. CONFIRMED as ShamanPower's statement: `SP-assign` 72-76; `SP` `CHANGELOG.md` lines 295, 418. Not checked against Blizzard patch notes: UNVERIFIED as a game fact.

### 2.7 Relation to loadouts and the Call presets

- A shaman has **one** current set of four assignments. It is at once what the leader set, what the totem bar buttons cast, and what the Call preset holds. CONFIRMED: `SP-core` 18960-19006, 23241-23282; `SP-sets` 303-328.
- **Call of the Elements (page 1) follows the assignments** while "Call of the Elements Follows My Assignments" is on (the option's getter treats "never set" as on). The write happens out of combat; in combat it is marked pending and lands after the fight. CONFIRMED: `SP-sets` 338-388; `SP` `ShamanPowerOptions.lua` 527-540.
- If the shaman picked another Call on the Drop All button's flyout, the assignments are that Call's totems and that Call is the one written. CONFIRMED: `SP-sets` 348-361.
- **The reverse also runs**: a totem picked on Blizzard's bar becomes the assignment ("My Assignments Follow Blizzard's Totem Bar"). CONFIRMED: `SP-sets` 390-399; `SP` `CHANGELOG.md` lines 537, 736.
- **Call of the Ancestors and Spirits** can each be bound to a saved loadout (right-click a loadout > Blizzard Totem Set, or `/spl set 2 <loadout>`). CONFIRMED: `SP` `CHANGELOG.md` line 737; `SP` `ShamanPowerOptions.lua` 445-455, 531-534.
- **Loadouts** ("up to 8" per the CurseForge page) are saved copies of your own four assignments. Applying one overwrites your current assignments and broadcasts four `ASSIGN` messages, so it replaces whatever the leader set. Loadouts cannot be applied in combat. CONFIRMED: `SP-core` 23207-23282.
- The CurseForge page says only that the three Calls "stay in step with your loadouts" and that the window assigns "every shaman's totems from one window, synced to everyone running the addon"; it does not describe the clicks. CONFIRMED (via summary): https://www.curseforge.com/wow/addons/shamanpower

---

## 3. Pain points in ShamanPower's assignment flow

### 3a. Evidenced (a complaint, or the author's own record of one, or documentation that has to explain it)

| # | Pain point | Evidence | Level |
|---|---|---|---|
| E1 | **Clearing one slot was awkward.** | GitHub issue 5 (user, 2026-02-13): "kinda annoying to assign a temp totem and you have to go into the menu to clear that assignment". Pull request 9 "Add an option to clear the preferred totem via right-click". The fix in v3.0.8 is an opt-in setting three levels deep; the default right-click is still "previous totem". https://github.com/taubut/ShamanPower/issues/5 ; `SP` `ShamanPowerOptions.lua` 12852-12863; `SP` `CHANGELOG.md` line 480 | User complaint. CONFIRMED |
| E2 | **Cells cycle; you cannot pick.** Reaching a totem can take several steps, and overshooting means stepping back or going round again. | Source: `SP-assign` 329-340. The setup tour has to teach it: "Left-click a totem or scroll for the next one. Right-click for the previous one." (`SP` `ShamanPower_Config/Wizard.lua` 341). An earlier bug in the cycle: "left-clicking past the last totem ... Previously that click did nothing" (`SP` `CHANGELOG.md` line 893). When the author added the Raid Buffs strip he used a pick-list instead of a cycle (`SP-assign` 816-847). | Source and author's notes. No user complaint found. CONFIRMED as behaviour |
| E3 | **Shamans without the addon are invisible**, so the window cannot be the raid's whole plan. | Tour text: "Only shamans with ShamanPower appear here." (`SP` `ShamanPower_Config/Wizard.lua` 338); `SP-core` 20306-20309. | Documentation. CONFIRMED |
| E4 | **The switch that ties assignments to the Call preset was hard to find and hard to reason about.** | Source comment beside the option: "a Discord report: it could not be found" (`SP` `ShamanPowerOptions.lua` 527); it was then duplicated on a second page (`SP` `CHANGELOG.md` line 228). Its sibling switch "did nothing unless" the first was on, fixed in v3.0.6.3 (`SP` `CHANGELOG.md` line 537). | Author's record of a user report. CONFIRMED that the note exists; the report itself not seen |
| E5 | **Nothing can be changed in combat, and users hit that.** | GitHub issue 29 (user, 2026-11-10, open): "I have 3 set of totems for PvP. But I can not change in combat it says." It is about sets and loadouts rather than the window. https://github.com/taubut/ShamanPower/issues/29 ; `SP-assign` 160-168 | User complaint, adjacent. CONFIRMED |
| E6 | **The window gathers extra lines.** | The author removed one: "lost its 'Works in a raid' line under the resistance totems: it was noise" (`SP` `CHANGELOG.md` line 423). | Author's note. CONFIRMED |
| E7 | **Duplicate rows on Forever** ("Srumar" and "Srumar Bagels") from two-part names. Fixed in v3.0.0. | `SP` `CHANGELOG.md` line 818 | Historical bug. CONFIRMED |

### 3b. My own reading of the design (no complaint found)

| # | Observation | Basis |
|---|---|---|
| O1 | **The gestures are invisible.** A cell is a bare icon. Left/right/wheel are explained only in a tooltip that can be switched off, and in the tour. A new leader has no on-screen hint that a cell is clickable or what a click will do. | `SP-assign` 143-146, 342-374 |
| O2 | **No sign of what a shaman can cast.** The leader can assign an unlearned totem; the grid shows it as set; the shaman's preset write skips it silently. The known-totem data is already on every client. | `SP-core` 18975-18987; `SP-sets` 224-268 |
| O3 | **The assigned shaman is not told.** Their bar and Call preset change with no notice. In combat the preset change waits, also without notice. The leader gets no confirmation either way. | `SP-core` 20222-20231, 20389-20402; `SP-sets` 369-372 |
| O4 | **One "assignment" does four jobs.** Leader's plan, own bar, Call preset and active loadout are the same four numbers. A loadout switch (including the automatic zone switch) overwrites the leader's plan and broadcasts it; a leader's change overwrites the shaman's personal set. There is no choice of which Call preset receives the raid's plan. | `SP-core` 23241-23282; `SP-sets` 338-388 |
| O5 | **Permission is shown by colour only.** Name colour means "you can edit / this is a leader / you cannot edit", with no legend. Rows you cannot edit and rows locked by combat are dimmed the same way. | `SP-assign` 584-590, 632-633 |
| O6 | **"Free Assignment" reads like a window mode but is a personal setting.** It sits in the window header; its effect is on other people's ability to edit your row. Also, each receiving client decides acceptance from its own flags, so a change made under Free Assignment can be accepted by the target and rejected by a third shaman's client, leaving different grids until the next full broadcast. | `SP-assign` 1074-1097; `SP-core` 20389-20395 |
| O7 | **Two-second send delay per click**, with a separate timer per click. Others see nothing for two seconds; a burst of clicks sends the final value several times. | `SP-core` 18997-19006 |
| O8 | **Clear and Auto-Assign act at once**, with no confirmation and no undo, and Clear means different things for a leader and a non-leader. | `SP-core` 1871-1887, 20962-20995 |
| O9 | **On Forever in a raid the window stacks six bands**: header, Raid Buffs chips, column heads, rows, Raid Resistance ticks with status text, footer with a Tools menu that opens unrelated windows. The core job (who drops what) is one band of six. | `SP-assign` 988-1254 |
| O10 | **Rows are alphabetical, not by group**, and the group number is small secondary text. | `SP-core` 20588-20602; `SP-assign` 579-581 |
| O11 | **The empty state misleads.** With shamans present who lack the addon, the window says "No shamans in your group". | `SP-assign` 1298-1300 with E3 |

---

## 4. Other designs worth learning from

**PallyPower's blessing grid (the model ShamanPower descends from).** CONFIRMED from `PP` `PallyPower.lua` and `Readme.txt`; it has a Forever build (`PallyPower_Camelot.toc`, Interface 16001). https://www.curseforge.com/wow/addons/pally-power

- Rows are paladins, columns are classes. Each row also shows what that paladin can do: rank and talent points per blessing, and their reagent count. ShamanPower's rewrite dropped this. `PP` `PallyPower.lua` 785-818.
- Cells cycle on left-click and wheel; **right-click clears**; Shift applies to all classes. The cycle **skips blessings that paladin cannot cast**. `PP` `PallyPower.lua` 690-725, 1086-1110.
- Same permission rule and the same name colours as ShamanPower (white = editable, green = leader, red = not editable); "Free Assignment"; buttons for Auto-Assign, Clear, Refresh, Preset, Blessings Report. `PP` `PallyPower.lua` 791-799, 2151-2161; `PP` `PallyPowerValues.lua` 337-347.
- Lesson: the cycle works for PallyPower because there are few blessings and the grid shows capability. ShamanPower kept the cycle with longer lists and without the capability display.

**ShamanCoord (TBC only, 193 downloads).** CONFIRMED (via summary of its page only; no source, no screenshots read): https://www.curseforge.com/wow/addons/shamancoord

- "Displays all 5 raid groups in a clear side-by-side layout", each column showing group composition, a recommended totem per element for the group type (Melee, Caster, Hunter, Mixed), and the assigned shaman.
- A shaman claims a group with a "Take group" button. This is self-service rather than leader push.
- Lesson: organise by what the raid needs (groups and their coverage), and let shamans claim. On Forever, where several totems are raid-wide per ShamanPower, the "need" axis would be raid buffs as much as groups.

**ShamanSphere "Totem Planner" (TBC only, 96 downloads, GPLv3).** CONFIRMED (via summary of its page only): https://www.curseforge.com/wow/addons/shamansphere

- "Build and distribute a party plan with one Earth, Fire, Water, and Air assignment for every Shaman." Users "synchronize their available and active totems, then apply their own assignment to the four category buttons."
- "Live status shows whether each planned totem is active, missing, or replaced by another totem of the same element."
- Lesson: the plan and the shaman's own buttons are separate things; the shaman applies the plan. And the plan view shows whether it is being followed.

**TotemPower (Classic Era only, 982 downloads).** A PallyPower-style window where "you just click the button to cycle through available totems". Same model as ShamanPower; nothing new. CONFIRMED (via summary): https://www.curseforge.com/wow/addons/totempower

---

## 5. Design implications for a clearer assignment window

1. **Pick, do not cycle.** Clicking a cell should open a small list of that element's totems plus "none", and one click should choose. This is the game's own model (section 1.2) minus its extra arrow step, and it is what the owner asked for.
2. **Borrow the game's vocabulary.** Earth, Fire, Water, Air in that order; the three Call icons to name the presets; the game's empty-slot look for "none".
3. **List only what that shaman can cast.** Use the known-totem data each client can report (the game's own flyout already limits itself this way). Show unlearned totems greyed, or not at all.
4. **Say which Call preset is being written**, and keep the raid's plan separate from the shaman's other presets so neither silently overwrites the other (contrast O4).
5. **Tell both sides what happened.** The assigned shaman should see who changed what. The assigner should see per shaman whether the change was received, applied, waiting for combat to end, or impossible.
6. **Show shamans who lack the addon** as read-only rows marked as such, instead of leaving them out (contrast E3, O11).
7. **State permission in words or an icon**, not colour alone, and separate "you may not edit" from "locked until combat ends".
8. **Make every gesture visible.** If right-click or the wheel do something, the same action should also be reachable from something on screen.
9. **Make clearing cheap and bulk actions safe.** "None" is always one click; Clear-all and Auto-assign confirm or can be undone.
10. **Keep the window to one job.** Coverage summaries are useful (raid-wide buffs, duplicates), but each extra band competes with the grid (contrast O9).
11. **Design for combat lockdown.** Addon code writes presets only out of combat, so a "pending" state is part of the normal flow, not an error.

---

## Could not confirm

- **Nothing was run in a game client.** Every description of Blizzard's bar and of ShamanPower's window is a reading of code, one static screenshot, and documentation.
- **How an empty totem slot actually looks on Forever**: whether modern action-button frame art covers the totem "empty" art (section 1.5).
- **Whether right-clicking a filled slot casts the totem**, and **whether totems can be dragged** from the spellbook onto a slot or off it (section 1.4).
- **Whether ALT does anything** on the totem bar (the flyout-on-modifier code is commented out).
- **The text of the "no totem" tooltip** (`MULTI_CAST_TOOLTIP_NO_TOTEM`); the string table is not in the source dump.
- **Whether the totem bar has key bindings on Forever.** Helper functions exist, but I found no binding entries for them in the Forever source dump.
- **Whether `GetMultiCastTotemSpells` returns only learned totems.** Addon authors say so; the wiki does not.
- **Whether a pick on Blizzard's own flyout works in combat.** ShamanPower's comments imply it does ("a pick on Blizzard's bar ... made in a fight"); not stated by Blizzard's code.
- **CurseForge comments on ShamanPower (197)**: the comments tab would not load and the site API returned 403. **Reddit**: blocked to the search tool. **ShamanPower's Discord**: not readable. So user complaints about the assignment window specifically rest on GitHub issue 5 and the author's own notes.
- **ShamanPower's old XML assignment window** (before v2.0.0) was not read.
- **Auto-Assign's exact permission check** in ShamanPower was not traced end to end.
- **The raid-wide totem list on Forever** comes from ShamanPower only; not checked against Blizzard patch notes.
- **ShamanCoord and ShamanSphere**: page text only, through a summariser; no source, no screenshots, no in-game check.
- **PallyPower's grid layout file** for Forever was not read; the description comes from its Lua and readme.
- **The wiki "Totem Bar" page** was read through a summariser and conflicts with the source on element order.
