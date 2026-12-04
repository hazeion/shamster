# Research: World of Warcraft: Forever and Shaman totem addons

Research date: 2026-12-04. Every claim is tagged:

- **CONFIRMED** = I read it on the cited source during this session (web page, or source code I downloaded and read).
- **CONFIRMED (via summary)** = read through the page-fetch tool, which returns a model-written extract of the page rather than raw HTML. Treat exact numbers as accurate to the extract, not byte-verified.
- **UNVERIFIED** = inferred, from a search-result snippet only, or from my own background knowledge of the WoW API.


---

## 1. What "World of Warcraft: Forever" is

| Claim | Status | Source |
|---|---|---|
| It is an official Blizzard product: a standalone branch of WoW that runs alongside retail (Midnight) and Classic. Community nickname "Classic+", internal codename **Camelot**. | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/WoW_Forever |
| Blizzard describes it as "a permanent home alongside modern and Classic WoW", set after Warcraft III Reforged: Forsaken Kingdom and before Molten Core, levelling 1-60 on the original continents. | CONFIRMED (via summary) | https://worldofwarcraft.blizzard.com/en-us/news/24315820/world-of-warcraft-forever-now-live |
| Announced at BlizzCon 2026. Beta began 2026-09-17; stress test 2026-10-21; launched **2026-11-04** (23:00 UTC, i.e. Nov 4 3pm PST / Nov 5 in Europe). Raids open 2026-12-09. Hardcore ruleset planned for winter 2026/27. | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/WoW_Forever , https://worldofwarcraft.blizzard.com/en-us/news/24315820/world-of-warcraft-forever-now-live |
| Included with a normal WoW subscription / game time. | UNVERIFIED (search snippet of Blizzard news) | https://news.blizzard.com/en-us/article/24302093/carve-a-new-path-with-world-of-warcraft-forever |
| Level cap 60, nine classes (Druid, Hunter, Mage, Paladin, Priest, Rogue, Shaman, Warlock, Warrior), rulesets Normal / PvP / RP / RP-PvP (Hardcore later), one mega-realm per ruleset per region. New race Skyborne; new combos include **Dwarf Shaman** (so Alliance has shamans) and Horde Skyborne Shaman. | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/WoW_Forever , https://worldofwarcraft.blizzard.com/en-us/news/24315820/world-of-warcraft-forever-now-live |
| Patch number is **1.60.1**. Blizzard UI source `forever` branch `version.txt` reads `1.60.1.71139`; the wiki API pages cite build 70938 for 1.60.1. | CONFIRMED | https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/version.txt , https://warcraft.wiki.gg/wiki/API_SetMultiCastSpell |
| **Interface (TOC) number: `16001`.** | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/TOC_format , https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes |
| **It is NOT a Classic-family client.** It is a game type inside the *Mainline* code family: "WoW Forever shares Mainline WoW's UI architecture, including the vast majority of APIs available in 12.1.5." Forever and Midnight are "two game types within the Mainline code family" (Camelot and Standard). API baseline for the diff is 12.1.5 (69952). | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes/notes , https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes |
| **Midnight's addon restrictions apply**: "The addon disarmament changes introduced in Midnight, including secrets, will also be active in Forever." (note dated 2026-09-15) | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes/notes |
| `WOW_PROJECT_ID` is `WOW_PROJECT_CAMELOT` (18). Before the 2026-10-01 beta build (70170) it reported `WOW_PROJECT_MAINLINE` (1). | CONFIRMED | wiki: https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes ; ShamanPower `SPCompat.lua` lines 23-32: https://github.com/taubut/ShamanPower |
| TOC file suffixes: `AddOnName_Forever.toc` and `AddOnName_Camelot.toc` (alias since Beta 4). Family suffix `_Mainline.toc` also matches (lower priority). Game-type token for `[Game]` / `AllowLoadGameType` is `camelot` or `forever`. | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/TOC_format , https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes/notes |
| Live install folder: `World of Warcraft\_forever_\Interface\AddOns` (beta used `_classic_beta_`). | CONFIRMED (via summary; secondary blog) | https://gamertagmythras.com/blog/world-of-warcraft/wow-forever-addons-guide |
| CurseForge labels files with flavor **"WoW Forever" / "Forever"** and game version **1.60.1**. | CONFIRMED (via summary; seen on six project pages) | e.g. https://www.curseforge.com/wow/addons/forever-totems , https://www.curseforge.com/wow/addons/kedges-totem-ring |
| Other current interface numbers (for a multi-version TOC): Midnight 120107 (PTR 120200), Mists 50504, Cata 40402, Wrath 30405, Titan Wrath 38002, TBC 20506, Vanilla 11509. | CONFIRMED (via summary; wiki warns these are contributor-maintained) | https://warcraft.wiki.gg/wiki/TOC_format |

Name ambiguity: none found. "WoW Forever", "World of Warcraft: Forever", "Camelot" and "Classic+" all refer to the same product. No other candidate product turned up.

**Planning consequence:** treat this as a retail-engine addon (Midnight API, secret values, Edit Mode, modern Settings API, `C_Spell.*` namespaces) that happens to have vanilla-era shaman spells plus the Wrath-era multi-cast totem bar. Classic Era totem addons do not port by changing the Interface number.

---

## 2. Shaman totems and the multi-totem "Call" spells in Forever

### 2.1 Totem list

Sources: the wiki's Forever ability list (names, levels) and TotemTimers Forever's `Camelot/TotemData.lua` (spell IDs and element mapping, written by an addon author targeting 16001). I did not verify these in game.

| Element (GetTotemInfo slot) | Totems (rank-1 spell ID, level from wiki) | Status |
|---|---|---|
| Fire (1) | Searing 3599 (10, from Call of Fire quest), Magma 8190 (26), Flametongue 8227 (28), Frost Resistance 8181 (24) | CONFIRMED in TotemTimers data; levels CONFIRMED (via summary) on wiki |
| Earth (2) | Stoneskin 8071 (4, Call of Earth quest), Earthbind 2484 (6), Stoneclaw 5730 (8), Strength of Earth 8075 (10), Tremor 8143 (18) | same |
| Water (3) | Healing Stream 5394 (20, Call of Water quest), Poison Cleansing 8166 (22), Mana Spring 5675 (26), Fire Resistance 8184 (28), Disease Cleansing 8170 (38), Mana Tide 16190 (Restoration talent) | same |
| Air (4) | Grounding 8177 (30), Nature Resistance 10595 (30), Windfury 8512 (32), Sentry 6495 (34), Windwall 15107 (36), Grace of Air 8835 (42) | same |

- Sources: https://warcraft.wiki.gg/wiki/Shaman_abilities_(Forever) , https://github.com/Xianghar/TotemTimers (`Camelot/TotemData.lua`).
- Note the classic gotcha, visible in the TotemTimers data: **Frost Resistance Totem is a Fire totem and Fire Resistance Totem is a Water totem.** CONFIRMED in that file.
- TotemTimers also lists a `FireNova = 408341` spell ID but does not give it a totem-element entry; the wiki's Forever list has no Fire Nova Totem. Whether a Fire Nova Totem exists in Forever: **UNVERIFIED**.
- Not in the wiki's Forever list (so presumably absent): Totem of Wrath, Wrath of Air, Tranquil Air, Earth/Fire Elemental totems. **UNVERIFIED** (absence only).
- `GetTotemInfo(slot)` slot numbering is Fire=1, Earth=2, Water=3, Air=4. CONFIRMED (via summary): https://warcraft.wiki.gg/wiki/API_GetTotemInfo
- Totem-related talents named on the wiki: Restorative Totems, Mana Tide Totem, Totemic Focus (Restoration), Guardian Totems (Enhancement). Effects not read. CONFIRMED (names only): https://warcraft.wiki.gg/wiki/Shaman_abilities_(Forever)
- **Totemic Projection** (moves all totems to a targeted spot, spell ID 108270 per ForeverTotems source) is reported as a new baseline ability by guides and is referenced in addon source, but is absent from the wiki list. Existence: CONFIRMED in addon source (https://github.com/bverger/ForeverTotems `TotemBar.lua`) and https://www.method.gg/wow-forever/class-guides/elemental-shaman/interface-addons-and-macros ; details UNVERIFIED.

### 2.2 The Call spells (Forever has the Wrath totem bar)

| Claim | Status | Source |
|---|---|---|
| Forever has all three Wrath-style multi-totem spells: **Call of the Elements (level 20), Call of the Ancestors (30), Call of the Spirits (40)**, each trainer-taught, plus **Totemic Recall (20)** and **Totemic Call (22)**. | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/Shaman_abilities_(Forever) |
| Spell IDs are the Wrath ones: Call of the Elements **66842**, Ancestors **66843**, Spirits **66844**, Totemic Recall **36936**. | CONFIRMED in three independent addon sources | ForeverTotems `TotemBar.lua` ("On build 70009 ... Call of the Elements is still 66842"); ShamanPower `ShamanPowerTotemSets.lua` lines 12-13; TotemTimers `Camelot/TotemData.lua` |
| Each Call "Simultaneously places up to 4 totems specified in the Totem Bar." Wiki says it "remains in Mists of Pandaria Classic and Forever". | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/Call_of_the_Elements |
| Call of the Elements has a 3-second cast in Forever. | UNVERIFIED (search snippet of a third-party guide; wiki gives 3 s for the "original" version) | https://warcraft.wiki.gg/wiki/Call_of_the_Elements |
| Blizzard's own totem bar UI ships in the Forever client: `Blizzard_ActionBar/Shared/MultiCastActionBarFrame.lua` plus `Blizzard_ActionBar/Camelot/MultiCastActionBarOverrides.lua`. Constants `NUM_MULTI_CAST_PAGES = 3`, `NUM_MULTI_CAST_BUTTONS_PER_PAGE = 4`. | CONFIRMED (read the files) | https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns/Blizzard_ActionBar |

**"Call of the ancients totem preset"**: there is no spell with that name on the wiki's Forever ability list. One Mobalytics beta guide uses "Call of the Ancients" as the name of the cast-all-four-totems button (search snippet only). The requester almost certainly means the Call presets, most literally **Call of the Ancestors** (page 2 of the totem bar, spell 66843), or loosely the whole Call of the Elements/Ancestors/Spirits preset system. **UNVERIFIED which one they meant** - worth asking. Sources: https://warcraft.wiki.gg/wiki/Shaman_abilities_(Forever) , https://mobalytics.gg/wow-forever/classes/elemental-shaman-guide (snippet).

### 2.3 Preset API

| Claim | Status | Source |
|---|---|---|
| `SetMultiCastSpell(actionID, spellID)` and `GetMultiCastTotemSpells(slot)` exist on Forever 1.60.1 (wiki flavor tables list Forever for both). | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/API_SetMultiCastSpell , https://warcraft.wiki.gg/wiki/API_GetMultiCastTotemSpells |
| Action IDs per the wiki: Elements 133-136, Ancestors 137-140, Spirits 141-144, each in order Fire, Earth, Water, Air. Example `SetMultiCastSpell(134, 2484)` puts Earthbind in Call of the Elements. | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/API_SetMultiCastSpell |
| ShamanPower does not hard-code 133; it computes `action = (page-1)*4 + totemSlot + (C_ActionBar.GetMultiCastBarIndex()-1) * 12`. Prefer this form. ForeverTotems hard-codes 133 and reports that works on build 70009. | CONFIRMED (read both) | ShamanPower `ShamanPowerTotemSets.lua` `setActionSlot`; ForeverTotems `TotemBar.lua` |
| **`GetMultiCastTotemSpells` takes the totem slot 1-4 (Fire, Earth, Water, Air)** in practice, not 133+. Blizzard's own bar calls `GetMultiCastTotemSpells(slot)` with 1-4 and with the button ID; both addons call it with 1-4. The wiki page documents 133-144 for this function, which conflicts. Returns up to 7 spell IDs valid for the slot (the rank the player would cast), empty if the player knows no totem of that element. | CONFIRMED in Blizzard source and two addons; wiki wording conflicts | `MultiCastActionBarFrame.lua` lines 275, 625 (forever branch); ShamanPower `allowedInSlot`; ForeverTotems comment "Layout confirmed on build 70009" |
| Read back a preset with `GetActionInfo(action)` -> `"spell", spellID`. Can return secret values (ShamanPower guards with `issecretvalue`). | CONFIRMED (read) | ShamanPower `readPageSafe` |
| Clear a slot by writing spell 0. Writing a spell the slot does not accept makes the client show "Only Air totems can go in that slot"-type errors, so resolve the ID from `GetMultiCastTotemSpells` first. The Call drops whatever rank ID is stored, so write the highest rank. | CONFIRMED (read; author's comments from user reports) | ShamanPower `WriteTotemSet`, `resolveInSlot` |
| `ACTIONBAR_SLOT_CHANGED` fires synchronously on writes; `UPDATE_MULTI_CAST_ACTIONBAR` event exists. | CONFIRMED (comment in ShamanPower) / UNVERIFIED for the event on Forever | ShamanPower `writeSlot`; https://warcraft.wiki.gg/wiki/Event:UPDATE_MULTI_CAST_ACTIONBAR (not fetched) |
| `HasMultiCastActionBar()`, `ChangeMultiCastActionPage(page)` are FrameXML functions in the Forever client. | CONFIRMED (read) | `MultiCastActionBarFrame.lua` lines 345-353 |

**Can an addon set presets programmatically?**

- **Out of combat: yes**, by calling `SetMultiCastSpell` directly. ShamanPower, ForeverTotems and TotemTimers Forever all do this, and all three guard the direct call with `InCombatLockdown()` and defer to `PLAYER_REGEN_ENABLED`. CONFIRMED (read all three).
- **In combat: not by a direct call, but yes through a secure button.** The Forever client's `SecureTemplates.lua` still has `SECURE_ACTIONS.multispell`, which calls `SetMultiCastSpell(self:CalculateAction(button), spell)`. A `SecureActionButtonTemplate` button with `type="multispell"`, `action=<slot action id>`, `spell=<spell id>` (attributes set before combat, or by a secure snippet) rewrites a preset slot when the player clicks it. ShamanPower uses hidden helper buttons (`SPFM<element>_<index>`) driven by `/click` in a macrotext, and states this is "the only way to reach that bar mid-fight". TotemTimers Forever notes the same. CONFIRMED (read): https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_FrameXML/SecureTemplates.lua (line 387), ShamanPower `ShamanPower.lua` ~8480-8500 and ~9228, TotemTimers `SetupTimers.lua` ~379.
- Whether a direct in-combat `SetMultiCastSpell` call is hard-blocked (ADDON_ACTION_BLOCKED) on Forever is **UNVERIFIED**; no doc states it. The three addons' behaviour implies it is protected. The wiki lists the `multispell` secure type as "deprecated?" but it is present in the shipped Forever source.
- Every preset change in combat still needs one hardware click per slot written; it cannot be done from an addon message handler. So "raid leader pushes my assignment into my Call preset mid-fight" is not possible; it must be queued until combat ends. UNVERIFIED as a general rule, but consistent with all three addons.

---

## 3. Existing totem addons for Forever

**Method caveat:** CurseForge's search endpoint returned HTTP 403 to automated requests, so I could **not** run the site's own "totem + WoW Forever, sort by popularity" query. The list below was assembled from web search plus individually fetched project pages (those did load). It is likely complete for anything popular but the ordering is by the download counts I read, not CurseForge's ranking. Download counts are lifetime per project.

### 3.1 Addons that actually ship a Forever (1.60.1) file

| # | Addon | Downloads | Last updated | Versions | Source / license |
|---|---|---|---|---|---|
| 1 | **ShamanPower** (Sru/Srumar, orig. taubut) | 216,699 | 2026-11-29 (v3.0.9.21) | Forever 1.60.1, TBC 2.5.5/2.5.6 | https://github.com/taubut/ShamanPower - All Rights Reserved ("ask me before modifying") |
| 2 | **TotemTimers Forever** (Xianghar) | 2,302,765 (project dates back ~10+ years; includes retail history) | 2026-12-03 (20.32-forever) | Forever; old retail files to 9.0.2 | https://github.com/Xianghar/TotemTimers - All Rights Reserved |
| 3 | **Forever Totems** (bverger) | 4,169 | 2026-11-27 (1.0.6) | Forever 1.60.1 only | https://github.com/bverger/ForeverTotems - MIT in repo (CurseForge sidebar says ARR) |
| 4 | **Shaman Totem Timers** (Alchemy_Gaming) | 520 | 2026-09-22 | Forever | no source; ARR |
| 5 | **Kedge's Totem Ring** (listed as "Totem Wheel", Kedger) | 451 | 2026-11-22 (v2.9.0) | Forever | no source; ARR |
| 6 | **TotemWatch** (DonBloko) | 380 | 2026-11-11 (v1.4.0) | Forever, Classic 1.15.x, TBC 2.5.x | no repo linked; ARR |
| 7 | **WinduTotemMacro** (Windumanoth) | 369 | 2026-10-02 | Forever | no source; ARR |
| 8 | **TotemWheel** (MiddleAgeMike) | 79 | 2026-12-02 (1.2.0) | Forever | no repo linked; MIT |
| 9 | **Totem Bars** (Baskie) | 68 | 2026-11-14 | Forever | no source; Public Domain |

All rows CONFIRMED (via summary) from the project pages:
https://www.curseforge.com/wow/addons/shamanpower ,
https://www.curseforge.com/wow/addons/totemtimers ,
https://www.curseforge.com/wow/addons/forever-totems ,
https://www.curseforge.com/wow/addons/alchemy-shamantotemtimers ,
https://www.curseforge.com/wow/addons/kedges-totem-ring ,
https://www.curseforge.com/wow/addons/totemwatch ,
https://www.curseforge.com/wow/addons/windutotemmacro ,
https://www.curseforge.com/projects/1813847 (TotemWheel) ,
https://www.curseforge.com/wow/addons/totem-bars .
Repo facts (versions, licenses, last commit dates) CONFIRMED by cloning the three public repos.

#### ShamanPower - the dominant one, and the only Forever addon found that coordinates multiple shamans

- **UI model:** a totem bar (not radial) with seven display styles (Normal, TotemTimers style, Dynamic/PvP, Single Totem, Compact, Grid, and on Forever Blizzard's own totem bar with ShamanPower timers overlaid). Left-click drops, right-click destroys; **hover a slot for a flyout** of every totem of that element (click to drop, right-click to assign). Drop All button, per-element keybinds, Keybind Mode (`/sp bind`: hover a button and press a key), auto-updating macros, duration bars, pulse timers, cooldown swipes, horizontal/vertical layout, `/sp unlock` to move frames. Separate cooldown bar (shields, imbues, Ankh, Nature's Swiftness, Mana Tide...). CONFIRMED: https://github.com/taubut/ShamanPower/blob/main/README.md (read locally), CurseForge page.
- **Presets:** up to 8 saved loadouts, auto-switch by zone/content ("Never switches mid-fight"), profile export/import as a string (LibSerialize + LibDeflate are bundled). CONFIRMED: CurseForge page; `Libs/` listing.
- **Call integration (Forever only, `ShamanPowerTotemSets.lua`, 1,777 lines):** Drop All casts the Call spell; the three preset pages are kept in step with the player's assignments and loadouts; a loadout can be bound to a page; hovering Drop All opens a "Call flyout" to switch which Call the bar represents; optional reverse sync (assignments follow what the player picks on Blizzard's bar). CONFIRMED (read source).
- **Party/raid coordination:** one "Totem assignments" window (`/sp totems` or `/spa`) showing every shaman in the group with their four element assignments, "synced to everyone running the addon". Leaders/assistants can assign others; non-leaders can only assign themselves unless the target has "free assign" on. Party Buff Tracker dots per member; on Forever, "Totem Coverage" names members missing a buff; Raid Cooldowns module; Raid Resistance claims (Forever). CONFIRMED: README, CurseForge page, `ParseMessage` in `ShamanPower.lua`.
- **Sync protocol (read from source, `ShamanPower.lua` ~19440-19480 and `ParseMessage` at 20246):**
  - Addon-message prefix **`SHPWR`** (`ShamanPowerValues.lua` line 73), registered with `C_ChatInfo.RegisterAddonMessagePrefix`. Also listens to `WFTracker` (a Windfury WeakAura). Raid cooldown module uses a second prefix.
  - Plain space-delimited text, not AceComm/serialized: first word is the opcode. Seen: `REQ` (ask everyone to broadcast), `SELF <earth>|<fire>|<water>|<air>|@<4 assignment digits>#<hasES>:<esTarget>$<freeassign>` (full state: known totem indices per element, current assignments), `ASSIGN <name> <element> <totemIndex>`, `SPEC <ele|enh|resto> [gt]`, `TWIST`, `WFBUFF 0|1`, `RESREQ/RESPASS/RESPICK`, `*SYNC` snapshots for raid cooldowns.
  - Channel chosen at send time: `INSTANCE_CHAT` if in an instance group inside an instance, else `RAID`, else `PARTY`; `WHISPER` for targeted sends. Accepts only PARTY/RAID/INSTANCE_CHAT/WHISPER on receive.
  - Sends through `ChatThrottleLib:SendAddonMessage("NORMAL", ...)` **plus its own token bucket** because "Blizzard lets each addon prefix send about 10 messages at once and then 1 a second, and refuses the rest; ChatThrottleLib only paces by bytes." Snapshot messages replace older queued ones of the same key.
  - Handles Midnight/Forever **chat lockdown**: messages refused during lockdown are held and re-sent when it lifts (`SPCompat.OnChatUnlocked` -> `SendHeldMessages`), using `C_ChatInfo.InChatMessagingLockdown()` and `ADDON_RESTRICTION_STATE_CHANGED`.
  - On `GROUP_JOINED`: wait 2 s, `SendSelf()`, `RequestShamanData()`.
- **Does a received assignment reach the Call preset?** Yes, indirectly: an `ASSIGN` for the local player updates `ShamanPower_Assignments[player]`; `SyncTotemSetFromAssignments()` then writes the active Call page with `SetMultiCastSpell`, **out of combat only**; in combat it sets `totemSetsSyncPending` and applies after the fight. In-combat changes the player makes by clicking go through the secure `multispell` helpers. CONFIRMED (read source; I did not trace every call path between `ASSIGN` receipt and the sync call, so the exact trigger chain is UNVERIFIED).
- **Combat lockdown handling:** all buttons are `SecureActionButtonTemplate`; flyouts are secure children driven by `SecureHandlerWrapScript` snippets (`OnEnter`/`OnLeave`/`OnClick`), `SecureHandlerBaseTemplate` holders and `SecureHandlerClickTemplate` routers; assignment picks in combat rewrite button attributes via the secure `attribute` action and the totem bar via `multispell`; anything else is queued with `InCombatLockdown()` checks. Because totem data is secret in combat, it runs a "shadow totem model" fed by the player's own `UNIT_SPELLCAST_SUCCEEDED` (which it says is "never secret, even in combat" for own casts). CONFIRMED (read source).
- **Libraries bundled:** Ace3 (AceAddon, AceComm, AceConfig, AceConsole, AceDB, AceDBOptions, AceEvent, AceGUI, AceLocale, AceTimer, AceBucket), CallbackHandler, LibStub, LibDBIcon, LibDeflate, LibSerialize, LibSharedMedia + AceGUI SharedMedia widgets, LibUIDropDownMenu, LibClassicDurations. No Masque reference found on the page (Masque support: UNVERIFIED). CONFIRMED: `Libs/` directory.
- **TOC layout:** `ShamanPower.toc` / `ShamanPower_TBC.toc` (Interface 20506) and `ShamanPower_Mainline.toc` with `## Interface: 120100, 16001`; Forever is detected at runtime by `WOW_PROJECT_ID`, not by TOC. ~80,000 lines of Lua in the root. CONFIRMED.

#### TotemTimers Forever (Xianghar) - the classic staple, ported

- **UI model:** four totem timer buttons (large icon = active totem, timer bar), each with a **hover/click flyout menu** of that element's totems; a multicast button whose menu holds the three Call spells (and optionally the "TT Cast" castsequence macro); trackers for Ankh, shields, weapon imbues; combat cooldown bars. Left-click in a menu casts, right-click assigns (and writes the totem into the multicast slot). CONFIRMED: repo `MultiSpell.lua`, `TTActionBars.lua`, `CHANGELOG.md`; classic-page description https://www.curseforge.com/wow/addons/totemtimers-classic .
- **Flyout implementation** is the textbook secure pattern: buttons created from `ActionButtonTemplate, SecureActionButtonTemplate, SecureHandlerEnterLeaveTemplate, SecureHandlerAttributeTemplate`; `_onenter` snippet does `self:GetParent():ChildUpdate("show", true)`; `_onleave` checks `self:GetParent():IsUnderMouse(true)` before hiding; open mode configurable (mouseover or a mouse button) via an `OpenMenu` attribute. Works in combat. CONFIRMED (`TTActionBars.lua` lines 97-98, 207-218).
- **Presets:** totem sets (`TotemSets.lua`), written into the multicast bar out of combat (`SetMultiCastSpells`, guarded by `InCombatLockdown`); per-element exclusion from a Call. CONFIRMED.
- **Radial:** yes, but **gamepad only** - `GamePad/GamePadWheel.lua` implements a hold-to-open totem wheel selected with the analog stick, fully in secure snippets (reads sticks with `GetGamePadState()`, measures the hold by counting secure state-driver ticks because "secure code has no clock", casts on key release). No mouse wheel UI. CONFIRMED (read header comments).
- **Config/skin:** Ace3 options (AceConfig/AceGUI), LibSharedMedia, LibSink, **Masque** (`Masque.lua`), **LibEditMode** (frames move in Blizzard Edit Mode since 20.27), key bindings (`Bindings.xml`). Single TOC `## Interface: 16001` using `[Game]\TotemData.lua` and `[TextLocale]` path variables. Packaged with `.pkgmeta` externals. CONFIRMED.
- No multi-shaman coordination. CONFIRMED by absence of any addon-message code (not grepped exhaustively: UNVERIFIED).

#### Forever Totems (bverger) - small, clean, MIT, good reference code

- **UI model:** one bar, one slot per element with icon + countdown; left-click casts/recasts, right-click destroys (`type2="destroytotem"`, `totem-slot`); **hover (0.35 s delay) opens a flyout** of that element's totems. The flyout is an *insecure* panel whose buttons only change which totem is in the active set (they do not cast), which sidesteps combat restrictions for the flyout itself; the bar buttons' cast attributes are only rewritten out of combat. CONFIRMED (`Flyout.lua`, `Bar.lua` ~577-625).
- **Presets:** named sets of up to four totems; a set drives the bar, a `/castsequence` secure button, an optional real macro, and the game's totem bar via `SetMultiCastSpell` (`/ft sync`, out of combat only). A Call button cycles Call spells / Totemic Recall / Totemic Projection. CONFIRMED (`README.md`, `TotemBar.lua`, `Sets.lua`).
- **Timers under secrets:** learns each totem's duration when `GetTotemInfo` is readable, then runs its own clock and draws an "estimated" countdown in blue when data is secret. Range warning uses map position when readable. Says the combat log is unavailable and enemy auras cannot be read in combat. CONFIRMED (`Core.lua`, `README.md`).
- **Config:** custom canvas panel registered with `Settings.RegisterCanvasLayoutCategory` + `Settings.RegisterAddOnCategory`; `/ft` commands; warning sound choice. No libraries at all (no Ace3, no Masque, no keybind file seen). CONFIRMED (`Options.lua` 743-746, TOC).
- **Tooling:** `.pkgmeta`, GitHub Action `BigWigsMods/packager@master` on `v*` tags with `CF_API_KEY`; `X-Curse-Project-ID` in TOC; an out-of-game test harness (API stub + linter for unverified globals) in `tests/`. CONFIRMED.

#### Radial / wheel totem addons on Forever (callout a)

- **Kedge's Totem Ring** ("Totem Wheel"): one keybind. Hold -> ring at the cursor with four element orbs in a compass layout (Earth top, Fire right, Water bottom, Air left), each showing the last totem cast for that element. Point at an orb -> that element's other totems fan out in a line; release on one to cast it and make it the new default; release in the centre cancels. "The ring works in combat"; settings changed in combat apply afterwards. Casts on key *release* ("WoW only allows casts on a key press or click"); troubleshooting tip `/console ActionButtonUseKeyDown 0`. Options: ring size, line spacing, orb sizes, cancel zone, backdrop, totem order per element. No Call-preset integration, no Masque. CONFIRMED (via summary): https://www.curseforge.com/wow/addons/kedges-totem-ring . Source not public, so the implementation is UNVERIFIED.
- **TotemWheel** (MiddleAgeMike): a six-slot bar (Fire, Air, Earth, Water, weapon enchants, Calls). Tap a slot's key to cast; **hold the key and a ring of that slot's totems appears around the mouse, flick and release** - "Works in combat". Out of combat, resting the mouse on a bar button for 2 s also opens the wheel. The Calls slot handles Call of the Elements/Ancestors/Spirits on one key. Timers, active glow, estimated out-of-range warning, per-character wheel contents and order, drag individual buttons (`/tw move`), minimap icon, keybinds under Options > Keybindings. Author states it was written with AI assistance and is lightly tested (79 downloads). CONFIRMED (via summary): https://www.curseforge.com/projects/1813847 . No public repo: implementation UNVERIFIED.
- **TotemTimers Forever**: gamepad stick wheel only (see above).
- Generic radial addons with Forever files exist (RadialHub - MIT, https://github.com/Andressance/RadialHub , explicitly cannot cast spells; "RL: Radial Menu"; "ForeverMagicWheel"; "Ability Wheel"). CONFIRMED (via summary) for RadialHub; others search-snippet only (UNVERIFIED).
- **OPie**: no evidence of a Forever build. A search snippet shows OPie 8.6.2 listing 12.0.7, 5.5.4, 2.5.5, 1.15.8. UNVERIFIED either way.

#### Multi-shaman coordination (callout b)

- On Forever: **ShamanPower only** (details above).
- **TotemWatch** says it "avoids duplicate totems when several shamans are in a group", but describes this as detection of other shamans' totems that works only out of combat, not as an assignment/sync system. It does have named templates for the three Call spells and "sets up the game's totem bar for you", with template switching "in combat from the grip beside the bar"; also 8 layouts, **Masque support**, boss-based recommendations (DBM/BigWigs), emergency buttons, pull checklist. CONFIRMED (via summary): https://www.curseforge.com/wow/addons/totemwatch . Mechanism UNVERIFIED (no source).
- Not on Forever but relevant designs: **ShamanSphere** (TBC only, GPLv3, 96 downloads) has a "Totem Planner" assigning elements per shaman with live sync between users; **ShamanCoord** (TBC only, 193 downloads) shows five raid groups side by side with recommended totems per group type and a "Take group" claim button. CONFIRMED (via summary): https://www.curseforge.com/wow/addons/shamansphere , https://www.curseforge.com/wow/addons/shamancoord .

#### Minor Forever addons

- **Shaman Totem Timers** (Alchemy): countdown text overlaid on Blizzard's native totem bar only. https://www.curseforge.com/wow/addons/alchemy-shamantotemtimers
- **WinduTotemMacro**: reads the Call of the Elements page and writes a `/castsequence` macro plus four per-element macros; updates out of combat. https://www.curseforge.com/wow/addons/windutotemmacro
- **Totem Bars** (Baskie): draining timer bars only; notes bars cannot re-sort while totem timing is hidden in combat. https://www.curseforge.com/wow/addons/totem-bars

### 3.2 Classic staples that do NOT have a Forever file (checked)

| Addon | Downloads | Updated | Versions | Notes | Source |
|---|---|---|---|---|---|
| TotemTimers Classic (Xianghar) | 3,997,287 | 2026-11-19 | MoP/Era/TBC | Page links to TotemTimers Forever as the Forever version | https://www.curseforge.com/wow/addons/totemtimers-classic |
| TotemDeck (iltGames) | 39,129 | 2026-07-15 | TBC only | MIT, https://github.com/iltGames/TotemDeck ; hover popups; "in combat popup bars become invisible but stay clickable" | https://www.curseforge.com/wow/addons/totemdeck |
| Totemic (Aszilynn) | 7,676 | 2026-02-01 | Era, TBC | named loadout rows | https://www.curseforge.com/wow/addons/totemic |
| TotemStomper | 3,626 | 2026-06-14 | Era, TBC | castsequence macro builder | https://www.curseforge.com/wow/addons/totemstomper |
| ShamTotems | 896 | 2026-04-14 | TBC | MIT; hover flyouts | https://www.curseforge.com/wow/addons/shamtotems |
| RL Totem | 961 | 2026-06-05 | Retail/MoP/Titan/Era/TBC | | https://www.curseforge.com/wow/addons/rl-totem |
| TotemWeave, Totem HUD | <100 each | 2026 | TBC | | https://www.curseforge.com/wow/addons/totemweave , https://www.curseforge.com/wow/addons/totem-hud |
| TotemCallSetup | 9,036 | 2010-10-19, abandoned | 3.3/4.0.1 | GPLv3; historical Wrath addon whose only job was configuring the three Call presets from an options panel | https://www.curseforge.com/wow/addons/totemcallsetup |

All CONFIRMED (via summary). **Not found for Forever** (searched, no result): CallOfElements/COE, Yata/YataBar, TotemPlan. I did not open the YataBar or "Totem Bar"/"Simple Totems"/"TotemBuddy"/"ZenaTotems"/"SmartTotem" pages that appeared in search results, so their Forever status is UNVERIFIED.

### 3.3 Gaps in the market, as far as I could see

- No Forever addon combines a **mouse radial wheel** with **multi-shaman assignment sync**. ShamanPower has sync but bar+flyout UI; the two radial addons are tiny, closed-source, and have no sync and (for Kedge's) no Call-preset integration. (Inference from the above: UNVERIFIED as a market claim.)
- ShamanPower is very large (~80k lines, many modules) and All Rights Reserved, so it is a reference for behaviour, not code to reuse. ForeverTotems (MIT) and TotemDeck/ShamTotems (MIT, TBC) are reusable.

---

## 4. Technical constraints for building on the Forever client

### 4.1 Secret values and addon restriction states (the big difference from Classic)

| Claim | Status | Source |
|---|---|---|
| Secret values "restrict the ability for addons to perform some operations on Lua values on tainted execution paths". Tainted (addon) code cannot do arithmetic on, compare, boolean-test, take `#` of, index, or use as a table key a secret; doing so is an immediate Lua error. It may store them, pass them to functions, and concatenate/format string and number secrets. | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/Secret_Values |
| Test functions: `issecretvalue(v)`, `canaccessvalue(v)`, `issecrettable`, `canaccesstable`; addons also use `hasanysecretvalues(...)`, `C_Secrets.*`, `C_RestrictedActions.IsAddOnRestrictionActive(n)`, event `ADDON_RESTRICTION_STATE_CHANGED`. | CONFIRMED (via summary for the first four; the rest CONFIRMED as used in addon source and listed in 12.0.0 API changes) | https://warcraft.wiki.gg/wiki/Secret_Values , https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes , ShamanPower `SPCompat.lua` |
| Restriction states: Combat, Encounter, ChallengeMode, PvPMatch, Map (restricted maps such as dungeons/raids), Chat. ShamanPower numbers them 0=Combat 1=Encounter 2=M+ 3=PvP 4=Map 5=Chat. | CONFIRMED (via summary) / numbering CONFIRMED in ShamanPower source only | https://warcraft.wiki.gg/wiki/Secret_Values ; `SPCompat.lua` line 2821 |
| `GetTotemInfo` is `SecretWhenTotemSlotSecret`: totem data is secret during combat, encounter, challenge-mode or PvP-match restrictions (individual totem auras can be flagged always/never secret). Since 11.1.5 it also returns `modRate, spellID`. | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/API_GetTotemInfo , https://warcraft.wiki.gg/wiki/Secret_Values |
| Practical effect seen in shipping addons: in combat you cannot read which totem is down or its remaining time as numbers. Addons either (a) pass secrets straight to widgets (`Cooldown:SetCooldown`, `FontString:SetText`, `StatusBar:SetTimerDuration` accept secrets and gain a "secret aspect"), or (b) keep a shadow model from the player's own casts and learned durations. | CONFIRMED (via summary for widget behaviour; CONFIRMED in source for the shadow-model approach) | https://warcraft.wiki.gg/wiki/Secret_Values ; ForeverTotems `Core.lua`; ShamanPower `ShamanPower.lua` (`ShadowTotemCast`) |
| `COMBAT_LOG_EVENT` / `COMBAT_LOG_EVENT_UNFILTERED` error on registration in 12.0+. | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes |
| Other players' buffs (e.g. "does my party have Windfury") and player position are hidden from addons in combat on Forever. | CONFIRMED (via summary; addon authors' statements) | https://www.curseforge.com/wow/addons/totemwatch , ForeverTotems README |
| Test CVars to simulate restrictions solo: `addonCombatRestrictionsForced`, `addonEncounterRestrictionsForced`, `addonChallengeModeRestrictionsForced`, `addonPvPMatchRestrictionsForced`, `addonMapRestrictionsForced`, `addonChatRestrictionsForced` (not persisted). Type them by hand; ShamanPower warns that an addon calling `SetCVar` on them taints Blizzard frames. | CONFIRMED (via summary) / warning CONFIRMED in source | https://warcraft.wiki.gg/wiki/Secret_Values ; `ShamanPower.lua` ~1760 |
| Forever-specific extras: `FrameStrata` secret aspect; creature/pet/object GUIDs have obfuscated server/spawn IDs; Blizzard reskinned the player/target/pet/totem/focus frames in Beta 5 ("Addons that skin or anchor to these frames may need to adjust things"); Lua `require` was renamed `import`; `C_PvP.IsWarModeFeatureEnabled` returns false. | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes/notes |

### 4.2 Secure buttons, flyouts and wheels under combat lockdown

Read from the Forever branch of Blizzard's UI source unless noted.

| Claim | Status | Source |
|---|---|---|
| All ten secure handler templates exist: `SecureHandlerBaseTemplate`, `...AttributeTemplate`, `...ClickTemplate`, `...DoubleClickTemplate`, `...DragTemplate`, `...EnterLeaveTemplate`, `...MouseUpDownTemplate`, `...MouseWheelTemplate`, `...ShowHideTemplate`, `...StateTemplate`. Plus `SecureHandlerWrapScript`, `SecureHandlerUnwrapScript`, `SecureHandlerExecute`, `SecureHandlerSetFrameRef`, state drivers (`RegisterStateDriver`), `SecureHoverDriver.lua`. | CONFIRMED (read) | https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment |
| Restricted-environment frame handles support, in combat on protected frames: `Show`, `Hide`, `SetPoint`, `ClearAllPoints`, `SetWidth/Height/Scale/Alpha`, `SetParent`, `SetAttribute`, `GetAttribute`, `SetFrameRef/GetFrameRef`, `ChildUpdate`, `Run/RunFor/RunAttribute`, `CallMethod`, `IsUnderMouse(recursive)`, **`GetMousePosition()`** (cursor position normalised to the frame, nil when outside), `RegisterAutoHide(duration)` / `AddToAutoHide`, `SetBindingClick/SetBinding/SetBindingSpell/SetBindingMacro/ClearBindings`, `EnableMouse`, `Raise/Lower`, `SetFrameLevel/Strata`. Environment functions include `PlayerInCombat()`, `GetBindingKey`, `GetGamePadState()`, `UnitExists`, `IsMounted` etc. | CONFIRMED (read) | `RestrictedFrames.lua`, `RestrictedEnvironment.lua` (forever branch) |
| `SecureActionButtonTemplate` action types present in Forever: `spell`, `macro` (`macro` or `macrotext` -> `C_Macro.RunMacroText`), `multispell`, `destroytotem` (`totem-slot`), `click`, `attribute`, `item`, `action`, `cancelaura`, etc. Wiki notes macrotext is limited to 255 characters and such a macro cannot `/click` buttons that would execute other macros. | CONFIRMED (read source; limits CONFIRMED via summary) | `SecureTemplates.lua` (forever); https://warcraft.wiki.gg/wiki/SecureActionButtonTemplate |
| Key-down vs key-up: `SecureActionButton_OnClick` fires on down when the `useOnKeyDown` attribute (or CVar `ActionButtonUseKeyDown` if the attribute is nil) is true, on up otherwise; there is a `pressAndHoldAction` attribute and a `typerelease` attribute for hold-release actions. Register for both `AnyUp` and `AnyDown` and set `useOnKeyDown` explicitly rather than depending on the user's CVar (Kedge's Totem Ring tells users to change the CVar as a workaround). | CONFIRMED (read lines 724, 792-812) / the recommendation is my inference | `SecureTemplates.lua` (forever) |
| `SetAttribute` on a protected frame from normal addon code is blocked in combat; attributes must be staged before combat or changed by secure snippets. Creating secure buttons, re-parenting/anchoring protected frames, `RegisterStateDriver`, and `SetOverrideBinding` from insecure code are likewise out-of-combat only. | UNVERIFIED (long-standing API behaviour, from memory; consistent with every `InCombatLockdown()` guard in the three addons read and with the wiki's remark that SetAttribute "may become unusable in combat") | https://warcraft.wiki.gg/wiki/SecureActionButtonTemplate |
| One hardware event = at most one spell cast. No addon can drop four totems on one press except through the game's own Call spells or a `/castsequence` macro pressed repeatedly. | UNVERIFIED (from memory; stated by addon authors on CurseForge, e.g. TotemWheel and a "Totem Bar" listing) | https://www.curseforge.com/projects/1813847 |

**Patterns proven to work on Forever for a hover-to-open flyout that casts in combat** (CONFIRMED by reading shipping code):

1. *TotemTimers pattern*: parent button with `SecureHandlerEnterLeaveTemplate`; `_onenter` = `self:ChildUpdate("show", true)` (children show themselves in their `_childupdate-show` snippet); `_onleave` = hide only if `not self:IsUnderMouse(true)`; children are pre-created `SecureActionButtonTemplate` buttons with `type="spell"`. Children must exist and have their spell attributes before combat. (`TTActionBars.lua`)
2. *ShamanPower pattern*: `SecureHandlerWrapScript(button, "OnEnter"/"OnLeave"/"OnClick", header, snippet)` on existing secure buttons, with frame refs to flyout children; in-combat "assign" = macrotext that `/click`s hidden helper buttons (`type="attribute"` to retarget the main button's spell, `type="multispell"` to rewrite the Call preset). (`ShamanPower.lua` ~8300-8540, `ShamanPowerTotemSets.lua` ~1230-1320)
3. *ForeverTotems pattern (simplest)*: insecure hover panel that only changes selection; cast buttons re-attributed out of combat. Flyout picks made in combat cannot take effect until combat ends. (`Flyout.lua`)

**For a mouse radial wheel that casts in combat** there is no public Forever reference implementation I could read. The building blocks are present: a keybind bound to a secure button (`SetBindingClick`), a secure `OnClick` wrap that shows a wheel frame at the cursor on key-down, and on key-up computes the pointed segment (via per-segment `IsUnderMouse()` on pre-placed secure children, or `GetMousePosition()` on a wheel-sized frame) and sets the button's `spell` attribute before the action fires. TotemTimers' gamepad wheel proves the "open on hold, choose direction, cast on release, all inside secure snippets" flow works on this client; the mouse variant is my design inference. **UNVERIFIED.** Note two limits called out in TotemTimers' comments: secure code has no clock (hold duration must be counted via state-driver ticks or avoided), and the wheel's totem list is fixed for the duration of combat.

### 4.3 Addon-to-addon messaging

| Claim | Status | Source |
|---|---|---|
| `result = C_ChatInfo.SendAddonMessage(prefix, message [, chatType [, target]])`; prefix <= 16 chars, message <= 255 bytes (no NUL); receivers must `C_ChatInfo.RegisterAddonMessagePrefix(prefix)` and listen to `CHAT_MSG_ADDON`. | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage |
| Chat types: `PARTY`, `RAID` (falls back to PARTY when not in a raid), `INSTANCE_CHAT`, `GUILD`, `OFFICER`, `WHISPER`; `CHANNEL` is retail-only on the wiki table and `SAY`/`YELL` Classic-only. Which of the last three Forever allows is **UNVERIFIED** (Forever is Mainline family, so likely the retail column). | CONFIRMED (via summary) / UNVERIFIED for Forever | same |
| Returns `Enum.SendAddonMessageResult`: 0 Success, 3 AddonMessageThrottle, 5 NotInGroup, 9 GeneralError, **11 AddOnMessageLockdown (12.0.0)**, 12 TargetOffline, etc. Success only means enqueued. | CONFIRMED (via summary) | same |
| Throttle: per prefix, burst allowance of 10 messages, regenerating 1 per second; excess sends fail with `AddonMessageThrottle`. Not applied to whispers outside instances. Server can change values. Wiki recommends ChatThrottleLib or AceComm. | CONFIRMED (via summary) | same |
| ChatThrottleLib alone is not sufficient for the per-prefix count ("ChatThrottleLib only paces by bytes"); ShamanPower adds its own 10-burst / 1-per-second queue. | CONFIRMED as that author's statement in source; not independently verified | ShamanPower `ShamanPower.lua` ~19447 |
| **Chat messaging lockdown** (Midnight, active in Forever): during encounter, challenge-mode or PvP-match restrictions, and on communication-restricted maps such as dungeons and raids, the chat-lockdown state applies; `C_ChatInfo.InChatMessagingLockdown()` exists; sends return `AddOnMessageLockdown`. The wiki pages I read do not spell out exactly what SendAddonMessage does in each state. ShamanPower's behaviour (hold and resend after unlock) shows messages are refused, not queued by the client. | Existence CONFIRMED (via summary + source); exact rules for when addon messages are blocked on Forever **UNVERIFIED** | https://warcraft.wiki.gg/wiki/Secret_Values , https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes , ShamanPower `SPCompat.lua` 1354, 2292 |
| Forever (and retail from 12.1.7): trial and veteran accounts cannot send addon messages. | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage |
| Forever: `SendChatMessage` "EMOTE" from addon code needs a hardware event outside instances (like SAY/YELL). | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes/notes |
| Received message payloads may be secret during lockdown (`SecretInChatMessagingLockdown` predicate exists). Which `CHAT_MSG_ADDON` arguments are affected: **UNVERIFIED**. Guard handlers with `issecretvalue`. | UNVERIFIED | https://warcraft.wiki.gg/wiki/Secret_Values |

**Design consequence:** do the assignment handshake when the group forms and out of combat; assume no reliable comms inside raid encounters or possibly inside raid/dungeon instances at all; never rely on a message arriving mid-pull; keep the protocol tiny (a full-state snapshot fits easily in 255 bytes) and idempotent.

### 4.4 Libraries

| Library | Forever status | Source |
|---|---|---|
| Ace3 (+ LibStub, CallbackHandler, AceComm with ChatThrottleLib, AceDB, AceConfig, AceGUI, AceConsole, AceEvent, AceTimer, AceLocale) | CONFIRMED: `Ace3.toc` on master lists Interface 16001; bundled and used on Forever by ShamanPower and TotemTimers | https://raw.githubusercontent.com/WoWUIDev/Ace3/master/Ace3.toc |
| Masque | CONFIRMED: `Masque.toc` lists 16001; used by TotemTimers Forever and TotemWatch | https://raw.githubusercontent.com/SFX-WoW/Masque/main/Masque.toc |
| LibSharedMedia-3.0 | CONFIRMED in use on Forever (ShamanPower ships a newer copy for Forever than for TBC; its TOC comment notes build "12000004" reports missing registered files) | ShamanPower `ShamanPower_Mainline.toc` |
| LibSerialize, LibDeflate | CONFIRMED bundled by ShamanPower (profile share strings). Its group sync does not use them. | ShamanPower `Libs/` |
| LibDBIcon-1.0 (+ LibDataBroker) | CONFIRMED bundled by ShamanPower; TotemWheel has a minimap icon | ShamanPower `Libs/` |
| LibEditMode (p3lim) | CONFIRMED used by TotemTimers Forever to move frames in Blizzard Edit Mode (Edit Mode exists in Forever) | TotemTimers `.pkgmeta`, `EditMode.lua` |
| WeakAuras | No Forever release as of 2026-11-13 per a secondary guide | UNVERIFIED (secondary): https://gamertagmythras.com/blog/world-of-warcraft/wow-forever-addons-guide |

### 4.5 Settings UI

- Modern `Settings` API is what Forever addons use: `Settings.RegisterCanvasLayoutCategory(frame, name)` / `Settings.RegisterVerticalLayoutCategory(name)`, `Settings.RegisterAddOnCategory(category)`, `Settings.RegisterAddOnSetting`, `Settings.RegisterProxySetting`, `Settings.OpenToCategory`. CONFIRMED (via summary) for the API: https://warcraft.wiki.gg/wiki/Settings_API ; CONFIRMED in use on Forever: ForeverTotems `Options.lua` 743-746.
- The Settings API "was redone in patch 10.0.0" with "additional breaking changes in patch 11.0.2"; Forever inherits the 12.1.5-era form. CONFIRMED (via summary) / inheritance is inference.
- `InterfaceOptions_AddCategory` still appears as a fallback branch in ShamanPower; whether it exists on Forever is UNVERIFIED (assume not; AceConfigDialog handles it).
- TOC metadata supported: `## IconTexture`, `## Category`, `## AddonCompartmentFunc` (+ OnEnter/OnLeave), localized `Title-xxXX`/`Notes-xxXX`. CONFIRMED (via summary): https://warcraft.wiki.gg/wiki/TOC_format
- Options cannot be opened / secure layout cannot be changed in combat - every addon reviewed defers. CONFIRMED by pattern in source.

### 4.6 Packaging and release

| Claim | Status | Source |
|---|---|---|
| BigWigs packager (`release.sh`, GitHub Action `BigWigsMods/packager`) understands Forever: README examples include `## Interface: 11509, 20506, 30405, 38002, 40402, 50504, 120100, 16001` ("all client flavors and Forever Beta") and `ForeverOnly.lua [AllowLoadGameType camelot]`. It detects supported game versions from the TOC and tags the upload accordingly. | CONFIRMED (read README) | https://raw.githubusercontent.com/BigWigsMods/packager/master/README.md |
| TOC project IDs: `## X-Curse-Project-ID`, `## X-WoWI-ID`, `## X-Wago-ID`. Secrets `CF_API_KEY`, `WAGO_API_TOKEN`, `WOWI_API_TOKEN`, `GITHUB_OAUTH`. | CONFIRMED for the three TOC fields and `CF_API_KEY`/`GITHUB_OAUTH` (README + ForeverTotems workflow); the Wago/WoWI secret names are from memory (UNVERIFIED) | same; https://github.com/bverger/ForeverTotems/blob/main/.github/workflows/release.yml |
| `.pkgmeta` keys seen in Forever addons: `package-as`, `manual-changelog`, `ignore`, `externals` (svn/git library pulls), `license-output`, `enable-nolib-creation`, `enable-toc-creation` (splits `## Interface-[Type]:` lines into per-game TOCs). | CONFIRMED | ForeverTotems `.pkgmeta`, TotemTimers `.pkgmeta`, packager README |
| GitHub Actions gotcha: new repos give the workflow a read-only token; add `permissions: contents: write` or the GitHub-release step 403s after the CurseForge upload already succeeded. | CONFIRMED (comment in a working workflow) | ForeverTotems `release.yml` |
| TOC conventions for multi-version: (a) single TOC with comma-separated `## Interface:` and inline `[AllowLoadGameType ...]` / `[Game]` / `[Family]` path variables (wiki-recommended); (b) per-game files `Addon_Forever.toc` / `Addon_Camelot.toc` / `Addon_Mainline.toc` / `Addon_Vanilla.toc` etc., suffixed files win over the bare TOC, game-type suffix beats family suffix. From 12.1.7, variables are no longer allowed inside `##` directives (only in file paths). | CONFIRMED (via summary) | https://warcraft.wiki.gg/wiki/TOC_format |
| A Forever-only addon can ship one TOC with `## Interface: 16001` (ForeverTotems, TotemTimers Forever do). | CONFIRMED | their TOC files |
| Wago Addons hosts Forever builds (guides say pages list the supported Forever patch). Exact Wago flavor label: not seen first-hand. | UNVERIFIED | https://gamertagmythras.com/blog/world-of-warcraft/wow-forever-addons-guide |
| Dev loop used by one author: out-of-game Lua test harness stubbing the WoW API plus a linter that flags calls to globals not verified to exist on 16001. Useful given how many Classic-era globals are gone (e.g. `GetSpellInfo` -> `C_Spell.GetSpellName/GetSpellTexture`, `MouseIsOver` removed). | CONFIRMED (repo `tests/`, comments) | https://github.com/bverger/ForeverTotems |

---

## 5. Things I could not confirm (consolidated)

1. CurseForge's own popularity-sorted "totem" results filtered to WoW Forever (search endpoint returned 403). The addon list is from web search + individual pages.
2. Which exact spell the requester means by "call of the ancients" (most likely Call of the Ancestors, spell 66843, preset page 2; or the Call preset system generally).
3. Whether a direct insecure `SetMultiCastSpell` call is hard-blocked in combat on Forever (all three addons assume so; the secure `multispell` action is the confirmed in-combat route).
4. Exact rules for when `SendAddonMessage` is refused on Forever (encounters only vs. whole dungeon/raid instances), and whether received addon-message arguments can be secret.
5. Exact Forever totem roster in game: Fire Nova Totem's existence, talent totems beyond Mana Tide, Totemic Projection details, and Call cast time (3 s per guides).
6. How the two closed-source radial addons implement the in-combat mouse wheel.
7. Blizzard's own public wording on Forever addon policy: I have it only via the Warcraft Wiki's API-notes page (quoting the 2026-09-15 developer note); Icy Veins interview pages returned 403.
8. OPie / YataBar / other unopened listings' Forever support; Wago's flavor label; whether `InterfaceOptions_AddCategory` and the `CHANNEL` addon chat type exist on Forever.
9. Anything requiring an in-game check: nothing here was tested in a running client.
