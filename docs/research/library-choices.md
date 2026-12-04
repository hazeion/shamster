# Research: which libraries should Shamster build on?

Researched 2026-12-04 against WoW Forever 1.60.1 (Interface 16001, game type `camelot`/`forever`).
Nothing here was tested in a running client.

**Status tags.** CONFIRMED = I read it on the cited source (a file I downloaded, a repository API response, or raw file). CONFIRMED (summary) = read through a page-summarising fetch of the cited URL, not the raw page. UNVERIFIED = inferred, from memory, or not traced.

**Path shorthand used below.**
- `DL/` = `<research-downloads>/dl-libs/` (downloaded this session; read-only, never executed)
- `OLD/` = `<research-downloads>/dl/` (earlier agent's clones of ShamanPower, TotemTimers, ForeverTotems)
- "WowAce SVN" = `https://repos.wowace.com/wow/<slug>/trunk` (readable over plain HTTPS; last-changed dates read with a WebDAV PROPFIND)

---

## Answer

| # | Job | Recommendation | One-line reason |
|---|---|---|---|
| 1 | Options panel + profiles | **Ace3: AceDB-3.0 + AceConfig-3.0 + AceGUI-3.0 + AceDBOptions-3.0** (pulled from trunk/master, not the last tagged release) | Has explicit Forever fixes in AceDB (Sept-Oct 2026), is shipped by Bartender4, Dominos, BigWigs, ElvUI, Plater, ShamanPower, TotemTimers, Questie, RCLootCouncil, VuhDo, Grid2; `AddToBlizOptions` registers into the native Settings panel for you. |
| 2 | Button skins | **Masque, as an optional dependency only** (never embedded) | Only skinning engine in use; TOC lists 16001; release 12.1.8 on 2026-11-02; used by Bartender4, Dominos, TotemTimers on Forever. |
| 3 | Moving frames | **LibEditMode** if Shamster has a frame that sits at a fixed place; **nothing** for a wheel that opens at the cursor | Declares 16001 and `camelot`, release 19 on 2026-11-03, used by TotemTimers Forever. LibWindow-1.1 is the fallback with wider big-addon use (Bartender4, Details, RCLootCouncil) but no Edit Mode UI. |
| 4 | Group messaging | **ChatThrottleLib (the copy inside AceComm-3.0), with a small hand-built layer on top** | CTL v32 already retries on the per-prefix throttle result; what no library does is hold messages through chat lockdown, coalesce snapshots, or guard secret payloads. ShamanPower does exactly this. |
| 5 | Import/export string | **Native API: `C_EncodingUtil` (SerializeCBOR + CompressString + EncodeBase64)** | Present in the Forever client's API docs; it is what BigWigs, DBM and ElvUI use today. LibSerialize + LibDeflate is the fallback (ShamanPower). |
| 6 | Minimap / compartment | **LibDataBroker-1.1 + LibDBIcon-1.0** (it also registers the addon-compartment entry) | TOC lists 16001, trunk updated 2026-10-21, shipped by BigWigs, DBM, Details, Plater, Bartender4, Dominos, Questie, VuhDo, Grid2, ShamanPower. Use TOC `## AddonCompartmentFunc` alone only if no minimap button is wanted. |
| 7 | Fonts / textures | **LibSharedMedia-3.0** (+ AceGUI-3.0-SharedMediaWidgets for the pickers), only once Shamster offers font/texture choices | TOC lists 16001, trunk updated 2026-11-25, shipped by nearly every addon surveyed. |
| 8a | Wheel buttons (secure cast, cooldown, usable, range) | **Hand-build** on `SecureActionButtonTemplate` with native `C_Spell.*` calls | LibActionButton-1.0 works on Forever but insists on a secure header, the full-size action-button template and its own OnClick wrap; Bartender4 itself has to fight it for its Forever totem bar, and Dominos hand-builds its Forever totem buttons. |
| 8b | Glow | **LibCustomGlow-1.0** (pull master) | MIT, secret-value fix on 2026-12-02, shipped by BigWigs, DBM, ElvUI, Plater, VuhDo, Grid2; works on any frame shape. |
| 8c | LibButtonGlow-1.0, LibRangeCheck-3.0 | **Skip both** | LibButtonGlow only reproduces the square Blizzard proc glow (LibCustomGlow covers it). LibRangeCheck estimates distance to a unit, which totems do not have. |

**Packaging:** commit pinned, unmodified library copies under `Libs/` so a git checkout runs as-is on Windows and macOS; release with the BigWigs packager GitHub Action on tags; refresh libraries deliberately from trunk/master before a release. Details in section 4. Externals-only is the more common pattern among the big addons and is described as the alternative.

---

## 1. How "popular on Forever" was established

| Claim | Status | Source |
|---|---|---|
| Wago Addons has a `forever` flavor with patch `1.60.1`, TOC suffixes `-Camelot/_Camelot/-Forever/_Forever`. | CONFIRMED | `https://addons.wago.io/api/data/game` |
| Wago's listing filtered to Forever, top by downloads: Details, DBM, BigWigs, LittleWigs, Plater, RareScanner, Pawn, ATT, GTFO, TomTom, WagoUI, TSM, Plumber, SimulationCraft, NSRT, BugSack, Questie, EllesmereUI, ElvUI_WindTools, EQOL, Narcissus, RCLootCouncil, Clique, MoveAny, SilverDragon, Healbot, Threat Plates, VuhDo, Grid2 ... | CONFIRMED (download counts are lifetime across all game flavors, so this ranks "popular addons that have a Forever release", not Forever-only usage) | `https://addons.wago.io/?game_version=forever` pages 1-3; saved at `DL/wago/forever_p1.html` to `forever_p3.html` |
| Forever 1.60.1 releases exist on Wago for Bartender4 4.19.2, Dominos 12.1.2, BigWigs v429.1, DBM 12.1.26, Details 20261124, Plater v664, Masque 12.1.8, LibEditMode 19, Questie, Grid2 4.1.16-forever, VuhDo v3.224, RCLootCouncil 3.26.1-forever. | CONFIRMED | `https://addons.wago.io/addons/<slug>` for each; saved under `DL/wago/` |
| ElvUI's main branch TOC lists 16001 and loads `Game\load_forever.xml` under `[AllowLoadGameType camelot]`; its changelog has Forever entries. ElvUI is not on Wago. | CONFIRMED | `https://raw.githubusercontent.com/tukui-org/ElvUI/main/ElvUI/ElvUI.toc`, `.../main/CHANGELOG.md` |
| **WeakAuras has no Forever build.** The repo has only `WeakAuras_Cata/Mists/TBC/Vanilla/Wrath.toc`, none with 16001; Wago lists no forever release (newest retail file targets 11.2.7). | CONFIRMED | `https://github.com/WeakAuras/WeakAuras2/tree/main/WeakAuras`, `https://addons.wago.io/addons/weakauras` |
| CurseForge's own popularity sort for Forever. | Not obtained (search returns 403 to automated requests) | - |

### Which library ships in which Forever addon

Read from each addon's `.pkgmeta` externals or committed `Libs/` folder. All CONFIRMED on the cited file. "ext" = pulled at package time, "vend" = committed in the repo.

| Addon (Forever TOC confirmed) | How libs arrive | Libraries relevant to this ticket | Source |
|---|---|---|---|
| Bartender4 | ext | AceDB, AceDBOptions, AceConfig, AceGUI, LibActionButton-1.0, LibButtonGlow-1.0, LibDBIcon, LibWindow-1.1, LibSharedMedia, LibKeyBound; OptionalDeps Masque | `https://raw.githubusercontent.com/Nevcairiel/Bartender4/master/.pkgmeta`, `.../Bartender4.toc` |
| Dominos | ext | AceDB, AceConfig, AceGUI, AceDBOptions, LibDataBroker, LibDBIcon, LibSharedMedia, LibKeyBound, LibFlyPaper; Masque (optional, `plugins/buttonThemer.lua`) | `https://raw.githubusercontent.com/tullamods/Dominos/main/.pkgmeta` |
| BigWigs | ext (+3 vend) | AceDB, AceGUI, AceConfigDialog/Registry, AceDBOptions, LibDBIcon, LibSharedMedia, LibCustomGlow; comms by raw `C_ChatInfo.SendAddonMessage`; export by `C_EncodingUtil` | `https://raw.githubusercontent.com/BigWigsMods/BigWigs/master/.pkgmeta`, `.../Loader.lua` line 113, `.../Options/Sharing.lua` lines 655-657 |
| DBM | ext | ChatThrottleLib (standalone), LibDBIcon, LibDataBroker, LibSharedMedia, LibCustomGlow; export by `C_EncodingUtil` | `https://raw.githubusercontent.com/DeadlyBossMods/DeadlyBossMods/master/.pkgmeta`, `.../DBM-GUI/DBM-GUI.lua` lines 282-290 |
| Details | vend | AceComm, AceSerializer, LibDeflate, LibDBIcon, LibDataBroker, LibSharedMedia, LibWindow-1.1; TOC `AddonCompartmentFunc` | `https://raw.githubusercontent.com/Tercioo/Details-Damage-Meter/master/Libs/libs.xml`, `.../Details_Camelot.toc` |
| ElvUI | ext + own forks vend | AceDB, AceDBOptions, AceConfig, AceGUI, AceComm, LibSharedMedia, LibCustomGlow, LibDataBroker, own fork `LibActionButton-1.0-ElvUI`; export by `C_EncodingUtil`; TOC `AddonCompartmentFunc`; OptionalDeps Masque | `https://raw.githubusercontent.com/tukui-org/ElvUI/main/.pkgmeta`, `.../ElvUI_Libraries/Game/load_forever.xml`, `.../ElvUI/Game/Shared/General/Distributor.lua` lines 12-17 |
| Plater | vend and ext for the same paths | AceDB, AceDBOptions, AceConfig, AceGUI, AceComm, AceSerializer, LibDeflate, LibCustomGlow, LibRangeCheck-3.0, LibDBIcon, LibDataBroker, LibSharedMedia; OptionalDeps Masque | `https://raw.githubusercontent.com/Tercioo/Plater-Nameplates/master/.pkgmeta`, `.../libs/libs.xml` |
| ShamanPower | vend (no `.pkgmeta`) | AceDB, AceDBOptions, AceConfig, AceGUI, AceComm (uses ChatThrottleLib directly), LibSerialize, LibDeflate, LibDBIcon, LibSharedMedia | `OLD/shamanpower/repo/Libs/`, `OLD/shamanpower/repo/embeds.xml` |
| TotemTimers Forever | ext | AceConfig, AceGUI, LibSharedMedia, LibSink, **LibEditMode**; OptionalDeps Masque | `OLD/totemtimers/repo/.pkgmeta`, `OLD/totemtimers/repo/TotemTimers.toc` |
| ForeverTotems | none | no libraries; native Settings canvas | `OLD/forevertotems/repo/ForeverTotems.toc` |
| Questie | vend | AceDB, AceComm, LibDeflate, LibDBIcon, LibDataBroker, LibSharedMedia | repo tree `Libs/`, `https://github.com/Questie/Questie` |
| RCLootCouncil | vend | AceDB, AceDBOptions, AceConfig, AceGUI, AceComm, AceSerializer, LibDeflate, LibSharedMedia, LibWindow-1.1 | repo tree `Libs/`, `https://github.com/evil-morfar/RCLootCouncil2` |
| VuhDo | ext | AceConfig, AceGUI, AceComm, AceSerializer, LibSharedMedia, LibDBIcon, LibDataBroker, LibCustomGlow, ChatThrottleLib | `https://raw.githubusercontent.com/Ivaria/VuhDo/midnight/.pkgmeta` |
| Grid2 | ext | AceDB, AceConfig, AceGUI, AceComm, AceSerializer, LibSharedMedia, LibCustomGlow, LibDBIcon, LibDataBroker | `https://raw.githubusercontent.com/michaelnpsp/Grid2/main/.pkgmeta-retail` |

A rough, non-Forever-specific scale check, counting `.pkgmeta` files on GitHub that mention each library (code search, index-limited, approximate): AceConfig-3.0 551, AceDB-3.0 545, LibDBIcon-1.0 373, LibSharedMedia-3.0 316, AceComm-3.0 169, AceSerializer-3.0 156, LibDeflate 121, LibSerialize 81, LibCustomGlow 65, LibEditMode 31, LibWindow-1.1 27, LibRangeCheck-3.0 27, LibActionButton-1.0 11, LibButtonGlow-1.0 11, EditModeExpanded 2. CONFIRMED as search totals on 2026-12-04 (`gh api search/code -f q='<name> filename:.pkgmeta'`).

---

## 2. Per-candidate detail

### Job 1: options panel and saved-variable profiles

#### Ace3 (AceDB-3.0, AceConfig-3.0, AceGUI-3.0, AceDBOptions-3.0) - recommended

| Fact | Status | Source |
|---|---|---|
| Repository: WowAce SVN `ace3` is primary; GitHub mirror `https://github.com/WoWUIDev/Ace3`. | CONFIRMED (summary) for "SVN is primary"; mirror CONFIRMED | `https://www.curseforge.com/wow/addons/ace3`, GitHub API |
| Latest commit: 2026-11-26 (SVN r1427 and GitHub `0111af4` carry the same timestamp). | CONFIRMED | PROPFIND on WowAce SVN `ace3/trunk`; `DL/WoWUIDev_Ace3` |
| **Latest tagged release is `Release-r1403`, 2026-08-12, which predates Forever.** Its TOC has no 16001 and its AceDB is MINOR 33; master AceDB is MINOR 40. | CONFIRMED | `https://raw.githubusercontent.com/WoWUIDev/Ace3/Release-r1403/Ace3.toc`, `.../Release-r1403/AceDB-3.0/AceDB-3.0.lua`; `DL/WoWUIDev_Ace3/changelog.txt` |
| Master `Ace3.toc` lists `16001`. | CONFIRMED | `DL/WoWUIDev_Ace3/Ace3.toc` |
| Forever-specific code on master: AceDB builds the character key from `UnitNameUnmodified` name + surname and uses the ruleset (PvE/PvP/RP/RP-PvP/Hardcore) as the realm key when `RegionalUniqueNamesEnabled()`; commits "AceDB-3.0: Compatibility with WoW Forever" (2026-09-18) through "Recognize RP-PVP for Forever realms" (2026-10-28). AceGUI ColorPicker checks `WOW_PROJECT_CAMELOT`. | CONFIRMED | `DL/WoWUIDev_Ace3/AceDB-3.0/AceDB-3.0.lua` lines 263-282; `DL/WoWUIDev_Ace3/AceGUI-3.0/widgets/AceGUIWidget-ColorPicker.lua` line 16; `https://github.com/WoWUIDev/Ace3/commits/master` |
| Consequence: pull Ace3 from trunk/master. A `.pkgmeta` external with `tag: latest` would fetch r1403 and lose the Forever profile-key handling. Every surveyed addon pulls `.../ace3/trunk/...` with no tag. | CONFIRMED for the facts; the consequence is my inference | packager `release.sh` lines 2096-2113 (`DL/BigWigsMods_packager/release.sh`); `.pkgmeta` files in section 1 |
| License: "Limited BSD" (3-clause style text). | CONFIRMED | `DL/WoWUIDev_Ace3/LICENSE.txt`, `Ace3.toc` `X-License` |
| `AceConfigDialog:AddToBlizOptions` registers via `Settings.RegisterCanvasLayoutCategory` / `RegisterCanvasLayoutSubcategory` / `RegisterAddOnCategory`; since r1390 its second return value is the category ID you must pass to `Settings.OpenToCategory`. | CONFIRMED | `DL/WoWUIDev_Ace3/AceConfig-3.0/AceConfigDialog-3.0/AceConfigDialog-3.0.lua` lines 1999-2057; `changelog.txt` r1390 entry |
| ShamanPower's vendored AceDB is byte-identical to master apart from CRLF line endings. | CONFIRMED | `diff` of `OLD/shamanpower/repo/Libs/AceDB-3.0/AceDB-3.0.lua` vs `DL/WoWUIDev_Ace3/AceDB-3.0/AceDB-3.0.lua` |
| Shipped on Forever by: Bartender4, Dominos, BigWigs, ElvUI, Plater, ShamanPower, TotemTimers (AceConfig/AceGUI), Questie, RCLootCouncil, VuhDo, Grid2, Masque itself. | CONFIRMED | section 1 table; `DL/SFX-WoW_Masque/Masque.lua` line 40 |

#### Native Settings API - the alternative, and where it is the better choice

| Fact | Status | Source |
|---|---|---|
| Present on Forever: `Settings.RegisterCategory`, `RegisterAddOnCategory`, `OpenToCategory`, `RegisterVerticalLayoutCategory/Subcategory`, `RegisterCanvasLayoutCategory/Subcategory`, `RegisterAddOnSetting`, `RegisterProxySetting`. | CONFIRMED | `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_Settings_Shared/Blizzard_Settings.lua` (saved `DL/uisrc-forever/SS_Blizzard_Settings.lua` lines 129-188); branch is build 1.60.1.71139, committed 2026-11-25 |
| Used directly (no Ace) by ForeverTotems (hand-built canvas, about 42 KB of options code), Questie and Grid2 (call `Settings.RegisterAddOnCategory`). | CONFIRMED | `OLD/forevertotems/repo/Options.lua`; GitHub code search hits `Questie/Modules/Options/QuestieOptionsEngine.lua`, `Grid2/GridCore.lua` |
| It gives no profile storage. Profiles would be hand-written. | UNVERIFIED (inference from the function list) | same |
| `Blizzard_Settings_Shared/Blizzard_Deprecated.lua` is empty on the Forever branch, so the old `InterfaceOptions_AddCategory` wrapper is probably gone. | Empty file CONFIRMED; absence elsewhere in the client UNVERIFIED | `DL/uisrc-forever/SS_Blizzard_Deprecated.lua` (0 bytes) |

**Where to hand-build:** AceConfig is good for forms (toggles, sliders, dropdowns, profiles page). A drag-totems-onto-the-wheel layout editor is not a form; build that as its own frame and open it from an AceConfig `execute` button. (My judgement, UNVERIFIED.)

Other frameworks seen: Details Framework (`DF`, Tercioo's own, used by Details and Plater), StdUi (MaxDps, which has no Forever TOC), LibAceConfigHelper (ElvUI internal). None is shared across authors the way Ace3 is. CONFIRMED from the `.pkgmeta`/libs listings above.

### Job 2: button skins

#### Masque - recommended, optional dependency

| Fact | Status | Source |
|---|---|---|
| Repo `https://github.com/SFX-WoW/Masque`. Latest release 12.1.8, 2026-11-02 (also the latest commit). | CONFIRMED | GitHub API releases; `DL/SFX-WoW_Masque` |
| TOC: `## Interface: 11509, 16001, 20506, 30405, 38002, 40402, 50504, 120105`. A "Forever Update" issue (#498) was closed 2026-10-10. | CONFIRMED | `DL/SFX-WoW_Masque/Masque.toc`; `https://github.com/SFX-WoW/Masque/issues/498` (title/state via API) |
| It decides "retail" by `select(4, GetBuildInfo()) > 110000`, so Forever (16001) runs Masque's Classic code path for region keys and effects. | CONFIRMED (read); effect on a custom button UNVERIFIED | `DL/SFX-WoW_Masque/Masque.lua` lines 47-48, `Skins/Regions.lua` lines 14-15 |
| License: custom, all rights reserved. Permits inclusion in UI compilations unmodified; **"may not be redistributed by itself or in any other way"** without permission. Do not embed it; use `## OptionalDeps: Masque` and `LibStub("Masque", true)`. | CONFIRMED for the license text; the instruction is my reading | `DL/SFX-WoW_Masque/LICENSE.txt` |
| API: `Masque:Group(addon, group)`, `Group:AddButton(button, regions, type)`, `Group:ReSkin()`, `Group:RegisterCallback`. Accepts Button, CheckButton or Frame objects. | CONFIRMED | `DL/SFX-WoW_Masque/Core/Groups.lua` line 108, `Core/Group.lua` lines 74-81 |
| Used on Forever by Bartender4 (through LibActionButton), Dominos (`plugins/buttonThemer.lua` + Masque_Dominos), TotemTimers (`Masque.lua`); optional dep of ElvUI and Plater; TotemWatch claims support. | CONFIRMED except TotemWatch (page claim only, from the prior report) | section 1 sources; `OLD/totemtimers/repo/Masque.lua` |
| Downloads: 9,629,166 on CurseForge (with a WoW Forever file dated 2026-11-02), 92,169 on Wago. | CONFIRMED (summary) / CONFIRMED | `https://www.curseforge.com/wow/addons/masque`; `https://addons.wago.io/addons/masque` |
| Note: Bartender4 deliberately does **not** Masque-skin its Forever totem bar ("the buttons keep the look of the Blizzard totem bar"). | CONFIRMED | `https://raw.githubusercontent.com/Nevcairiel/Bartender4/master/TotemBar.lua` line 133 (saved `DL/addons/bt4_TotemBar.lua`) |

No competing skin engine was found in any surveyed addon.

### Job 3: moving frames

| Candidate | Latest | 16001 / camelot | License | Repo | Forever addons shipping it |
|---|---|---|---|---|---|
| **LibEditMode** (p3lim) | release 19, 2026-11-03; master commit 2026-11-08 | TOC `120105, 120107, 16001, 20506, 50504` and `## AllowLoadGameType: standard, camelot, mists, tbc`; a daily workflow bumps TOCs for `forever` | Custom all-rights-reserved; explicitly allows aggregating it unmodified inside an addon; no standalone redistribution | `https://github.com/p3lim-wow/LibEditMode` | TotemTimers Forever |
| EditModeExpanded (Teelo) | 12.1-029, 2026-12-02 | TOC `120107, 50504, 20506, 16001`; has `EditModeExpanded-camelot.lua` | README: library part may be included with credit; CurseForge says All Rights Reserved | `https://github.com/teelolws/EditModeExpanded` | none of the surveyed addons (2 `.pkgmeta` hits on GitHub); 1.63M downloads as a standalone addon |
| LibWindow-1.1 (Mikk) | SVN r25, 2026-10-02 (TOC bump by nevcairiel) | TOC `120100,120105,11509,50504,20506,16001` | Public Domain | WowAce SVN `libwindow-1-1` | Bartender4, Details, RCLootCouncil |
| Plain drag-to-move | - | - | - | - | ShamanPower (own "Unlock UI"), ForeverTotems (`StartMoving`), TotemWheel (`/tw move`, page claim) |

All CONFIRMED: `DL/p3lim-wow_LibEditMode/LibEditMode.toc`, `LICENSE.txt`, `.github/workflows/toc.yml`; `DL/teelolws_EditModeExpanded/Source/EditModeExpanded.toc`, `README.md`; WowAce SVN PROPFIND and `DL/wowace/libwindow/LibWindow-1.1.lua`; `OLD/shamanpower/repo/ShamanPowerUnlock.lua`; `OLD/forevertotems/repo/Bar.lua` line 187. CurseForge figures CONFIRMED (summary): `https://www.curseforge.com/wow/addons/edit-mode-expanded`, `https://www.curseforge.com/wow/addons/libeditmode` (3,914 downloads standalone).

More on LibEditMode:
- API: `AddFrame(frame, callback, default, name)`, `AddFrameSettings`, `RegisterCallback('enter'|'exit'|'layout'|'create'|'rename'|'delete')`, `IsInEditMode`, `GetActiveLayoutName`. It gives you the new point/x/y in the callback; **you** store positions (per Edit Mode layout if you want). CONFIRMED: `DL/p3lim-wow_LibEditMode/LibEditMode.lua` lines 408-759.
- It refuses to start a drag in combat (`InCombatLockdown()` in `onDragStart`). CONFIRMED: same file lines 95-103.
- Blizzard's Edit Mode exists on Forever (`Blizzard_EditMode/Camelot/*`). CONFIRMED: `https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns/Blizzard_EditMode`.
- TotemTimers' integration file is 546 lines: per-layout position tables, its own snapping ("LibEditMode has none"), and deferral in combat. CONFIRMED: `OLD/totemtimers/repo/EditMode.lua` header comment (lines 7-14) and lines 21-160.
- LibWindow-1.1 is 318 lines: `RegisterConfig`, `SavePosition`, `RestorePosition`, `SetScale`, `MakeDraggable`. No combat guard at all, so the caller must guard for protected frames. CONFIRMED: `DL/wowace/libwindow/LibWindow-1.1.lua`.

**Judgement:** by "used in many popular addons" LibWindow-1.1 wins; by "maintained best" and by what Forever players expect (frames moved in Edit Mode), LibEditMode wins, and the nearest peer (TotemTimers) chose it. A wheel that opens at the cursor has nothing to move, so adopt neither until a fixed-position frame exists.

### Job 4: group addon messaging

| Fact | Status | Source |
|---|---|---|
| AceComm-3.0 is MINOR 14; it ships `ChatThrottleLib.lua` version 32 in the same folder. Last change to the folder: 2026-08-05 "Ignore secret values in ChatThrottleLib hooks". | CONFIRMED | `DL/WoWUIDev_Ace3/AceComm-3.0/`; `https://github.com/WoWUIDev/Ace3/commits/master/AceComm-3.0` |
| ChatThrottleLib is public domain. | CONFIRMED | `ChatThrottleLib.lua` header line 23 |
| **CTL v32 handles the per-prefix throttle:** when a send returns `Enum.SendAddonMessageResult.AddonMessageThrottle` it moves that pipe to a "blocked" ring and retries it every 0.35 s, instead of dropping the message. | CONFIRMED | `ChatThrottleLib.lua` lines 349-382, 396-430, 462-468 |
| This contradicts the ShamanPower comment "ChatThrottleLib only paces by bytes"; ShamanPower still adds its own 10-burst / 1-per-second queue so that newer snapshots can replace queued ones. | CONFIRMED both texts; which is right in game is UNVERIFIED | `OLD/shamanpower/repo/ShamanPower.lua` lines 19446-19462 |
| CTL does **not** treat `AddOnMessageLockdown` specially: any non-throttle failure is dequeued and reported to the callback as `didSend = false` with the result code. Holding and resending after lockdown is the addon's job. | CONFIRMED | `ChatThrottleLib.lua` lines 406-426 |
| AceComm adds multipart splitting above 255 bytes and a `CHAT_MSG_ADDON` dispatcher. That dispatcher calls `Ambiguate(sender, ...)` and `match(message, ...)` with no `issecretvalue` guard. | CONFIRMED (read); whether those arguments can be secret on Forever is UNVERIFIED | `DL/WoWUIDev_Ace3/AceComm-3.0/AceComm-3.0.lua` lines 242-262 |
| Who does what on Forever: BigWigs sends raw `C_ChatInfo.SendAddonMessage`; DBM uses standalone ChatThrottleLib; ShamanPower calls `ChatThrottleLib:SendAddonMessage("NORMAL", ...)` directly and owns its `CHAT_MSG_ADDON` handler even though it bundles AceComm; ElvUI, Plater, Details, VuhDo, Questie, RCLootCouncil, Grid2 ship AceComm. | CONFIRMED | BigWigs `Loader.lua` lines 113, 1713; DBM `.pkgmeta`; `OLD/shamanpower/repo/ShamanPower.lua` lines 19477-19479, 19720; section 1 table |

**Recommendation:** include the AceComm-3.0 folder (it is the maintained home of ChatThrottleLib and comes free with Ace3), send through `ChatThrottleLib:SendAddonMessage`, and hand-build three small things: the chat-lockdown hold-and-resend, replace-older-snapshot coalescing, and a receive handler that guards secrets. Shamster's messages fit in 255 bytes, so AceComm's multipart layer adds nothing. A fully hand-rolled queue (BigWigs style) would mean re-implementing the throttle-retry CTL already has.

### Job 5: sharing a setup as a string

| Candidate | Latest | Forever | License | Repo | Used on Forever by |
|---|---|---|---|---|---|
| **Native `C_EncodingUtil`** | client API | Documented on the Forever branch: `SerializeCBOR`, `DeserializeCBOR`, `CompressString`, `DecompressString`, `EncodeBase64`, `DecodeBase64` (+ JSON, Hex) | - | `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/EncodingUtilDocumentation.lua` | BigWigs, DBM, ElvUI |
| LibSerialize | v1.2.3, 2026-10-06 | Pure Lua, no client checks; TOC stuck at 90002 (irrelevant when embedded) | MIT | `https://github.com/rossnichols/LibSerialize` | ShamanPower (MINOR 7, same as upstream) |
| LibDeflate | 1.0.2-release, 2020-06-26; last commit 2021-05-05 | Pure Lua; TOC 80300 | zlib | `https://github.com/SafeteeWoW/LibDeflate` | Details, Plater, Questie, RCLootCouncil, ShamanPower |
| AceSerializer-3.0 | part of Ace3 (MINOR 5) | as Ace3 | BSD | Ace3 | Details, Plater, VuhDo, RCLootCouncil, Grid2, BugSack |

All CONFIRMED: `DL/uisrc-forever/EncodingUtilDocumentation.lua`; BigWigs `Options/Sharing.lua` lines 655-657 and 932-936 (file is loaded unconditionally by `BigWigs_Options.toc`, which lists 16001); DBM `DBM-GUI/DBM-GUI.lua` lines 282-302; ElvUI `Distributor.lua` lines 12-17; `DL/rossnichols_LibSerialize`, `DL/SafeteeWoW_LibDeflate`; section 1 table.

**Recommendation:** the native API. Three of the largest addons moved to it, it is one dependency fewer, and LibDeflate has had no commit since 2021. Keep the string format versioned (a short prefix such as `SHAM1:`) so a later change of encoder is possible. Use LibSerialize + LibDeflate only if in-game testing shows a problem with the native calls.

### Job 6: minimap button / addon compartment

| Fact | Status | Source |
|---|---|---|
| LibDBIcon-1.0: MINOR 57; SVN trunk last changed 2026-10-21 (r167, by funkehdude); TOC `11508, 11509, 16001, 20505, 20506, 30405, 38002, 40402, 50503, 50504, 120100, 120105, 120107`. | CONFIRMED | WowAce SVN `libdbicon-1-0/trunk/LibDBIcon-1.0.toc` and PROPFIND; `DL/wowace/libdbicon/` |
| It has an addon-compartment API: `IsButtonCompartmentAvailable`, `AddButtonToCompartment`, `RemoveButtonFromCompartment`, and registers automatically when the saved table has `showInCompartment = true`. | CONFIRMED | `DL/wowace/libdbicon/LibDBIcon-1.0.lua` lines 312-313, 620-665 |
| License is inconsistent: TOC says `X-License: All Rights Reserved`; the WowAce and CurseForge project pages say "Ace3 Style BSD". | CONFIRMED (TOC) / CONFIRMED (summary) for the pages | TOC above; `https://www.wowace.com/projects/libdbicon-1-0`, `https://www.curseforge.com/wow/addons/libdbicon-1-0` |
| CurseForge: 1,572,688 downloads standalone; a "WoW Forever" file v12.1.2 dated 2026-10-21. | CONFIRMED (summary) | `https://www.curseforge.com/wow/addons/libdbicon-1-0` |
| LibDataBroker-1.1: version 4; tag v1.1.4 from 2008-11-07; no commits since 2008; no license text in the repo. It is 90 lines with no client-specific code and LibDBIcon's own repo carries a copy. | CONFIRMED | `https://github.com/tekkub/libdatabroker-1-1` (`DL/tekkub_libdatabroker-1-1`); WowAce SVN `libdbicon-1-0/trunk/LibDataBroker-1.1/` |
| Shipped on Forever by BigWigs, DBM, Bartender4, Dominos, Details, Plater, Questie, VuhDo, Grid2, ShamanPower, BugSack. | CONFIRMED | section 1 table |
| Native route: the Forever client reads `## AddonCompartmentFunc`, `AddonCompartmentFuncOnEnter/OnLeave` and `IconTexture` from the TOC. Details and ElvUI use it. | CONFIRMED | `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_Minimap/Mainline/AddonCompartment.lua` lines 102-140 (saved `DL/uisrc-forever/AddonCompartment_Mainline.lua`), loaded on camelot per `Blizzard_Minimap.toc` lines 48-51; `Details_Camelot.toc`; `ElvUI.toc` |

Use one mechanism for the compartment, not both, or the addon will likely appear twice (inference, UNVERIFIED).

### Job 7: fonts and textures

| Fact | Status | Source |
|---|---|---|
| LibSharedMedia-3.0: MINOR 12000005; SVN trunk last changed 2026-11-25 (r187, by elkano); TOC lists 16001. | CONFIRMED | WowAce SVN `libsharedmedia-3-0/trunk`; `DL/wowace/lsm/` |
| License is inconsistent: the Lua header says "License: LGPL v2.1"; the CurseForge and WowAce project pages say "All Rights Reserved". | CONFIRMED (header) / CONFIRMED (summary) | `DL/wowace/lsm/LibSharedMedia-3.0.lua` line 10; `https://www.curseforge.com/wow/addons/libsharedmedia-3-0`, `https://www.wowace.com/projects/libsharedmedia-3-0` |
| ShamanPower ships the same version (12000005) on Forever and an older one for TBC, with a TOC note that 12000004+ reports registered files that are missing. | CONFIRMED | `OLD/shamanpower/repo/ShamanPower_Mainline.toc`, `Libs/LibSharedMedia-3.0/` |
| Shipped on Forever by Bartender4, Dominos, BigWigs, DBM, ElvUI, Plater, Details, ShamanPower, TotemTimers, Questie, RCLootCouncil, VuhDo, Grid2. | CONFIRMED | section 1 table |
| AceGUI-3.0-SharedMediaWidgets (the font/texture dropdowns for AceConfig): SVN r66, 2026-10-02. | CONFIRMED | WowAce SVN `ace-gui-3-0-shared-media-widgets/trunk` |

No alternative exists. Add it when the first font or texture option is added, not before.

### Job 8: action-button helpers

#### LibActionButton-1.0 (Nevcairiel) - works on Forever, not suited to the wheel

| Fact | Status | Source |
|---|---|---|
| Repo `https://github.com/Nevcairiel/LibActionButton-1.0` (same commit on `https://repos.wowace.com/wow/libactionbutton-1-0`). MINOR 171. Latest commit 2026-11-19 ("Add an API for custom overlay glows"); latest tag 0.62, 2026-08-12. License BSD (3-clause text in the file header). | CONFIRMED | `DL/Nevcairiel_LibActionButton-1.0/LibActionButton-1.0.lua` lines 1-34; `git ls-remote` |
| TOC `11509, 16001, 20506, 50504, 120100, 120105`. Code detects Forever explicitly: `local WoWForever = (buildInfo >= 16001 and buildInfo < 20000)`, treats it as mainline for secrets, cooldown duration objects, cast bars; 2026-11-16 commit "Only show the highest known spell rank in flyouts on WoW Forever". | CONFIRMED | same file lines 44-64, 1113; `LibActionButton-1.0.toc` |
| Used on Forever by Bartender4 (including its Forever-only totem bar) and, as a private fork `LibActionButton-1.0-ElvUI`, by ElvUI. | CONFIRMED | `DL/addons/bt4_TotemBar.lua` lines 31, 177; `https://raw.githubusercontent.com/tukui-org/ElvUI/main/ElvUI_Libraries/Game/Shared/LibActionButton-1.0/LibActionButton-1.0.lua` lines 3-27 |
| `CreateButton(id, name, header, config)` **errors without a secure header**; creates a `CheckButton` from `"ActionButtonTemplate, SecureActionButtonTemplate"`; registers `AnyDown` and `AnyUp`; installs its own secure `OnClick` wrap through `header:WrapScript`; manages `useOnKeyDown`, `typerelease` and `pressAndHoldAction` attributes itself; supports drag-and-drop pickup. | CONFIRMED | same file lines 231-320, 326-380, 510-576 |
| Bartender4 has to work around it for its own Forever totem bar: "the button template is built for full-size buttons, fix up everything that has a fixed size"; "LAB re-applies its full-size style on every button update"; a wrap "must not return anything, or it would change the mouse button LAB's own click handling sees"; and its flyout entries are plain `SecureActionButtonTemplate` / `SecureHandlerClickTemplate` buttons, not LAB buttons. | CONFIRMED | `DL/addons/bt4_TotemBar.lua` lines 185, 204, 269-270, 329-402, 501-513 |
| Dominos builds its Forever totem buttons by hand: `CreateFrame('CheckButton', name, nil, 'ActionButtonTemplate, SecureActionButtonTemplate')`, `C_Spell.GetSpellCooldownDuration(spellId)` into `cooldown:SetCooldownFromDurationObject(duration)`, `C_Spell.IsSpellUsable(spellId)` for tinting, `RegisterForClicks('AnyUp', 'AnyDown')`. | CONFIRMED | `https://raw.githubusercontent.com/tullamods/Dominos/main/Dominos/bars/totemBar/spellButton.lua` lines 131-160, 214-234 (saved `DL/addons/dominos_totem/`) |
| The native calls LAB itself uses for a spell button exist on Forever: `C_Spell.GetSpellCooldown`, `GetSpellCooldownDuration`, `GetSpellCharges`, `IsSpellUsable`, `IsSpellInRange`, `EnableSpellRangeCheck`, event `SPELL_RANGE_CHECK_UPDATE`. | CONFIRMED | `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/SpellDocumentation.lua` (saved `DL/uisrc-forever/SpellDocumentation.lua` lines 62-980, 1131); LAB lines 2987-3013 |

**Verdict:** works on Forever, well maintained, and it is the reference to copy cooldown/usable/range logic from. For a radial wheel it is the wrong shape: the wheel needs its own secure click logic (open on press, pick a segment, cast on release), round or custom-sized buttons, and no drag-and-drop, and LAB's own OnClick wrap and attribute handling would compete with that. Hand-build the wheel buttons the way Dominos does. (The "compete" part is my inference from the code, UNVERIFIED in game.)

#### LibCustomGlow-1.0 (Stanzilla / WeakAuras team) - recommended for glow

| Fact | Status | Source |
|---|---|---|
| Repo `https://github.com/Stanzilla/LibCustomGlow`. MINOR 26. Latest commit 2026-12-02 "Fix boolean test on secret boolean in bgUpdate (#39)". **Latest tag 1.0.4 is from 2024-07-23**, so pull master, not a tag. License MIT (LICENSE file; the TOC says BSD). | CONFIRMED | `DL/Stanzilla_LibCustomGlow/`; GitHub API |
| TOC lists only `120001, 120000`. That does not matter when embedded, because only the host addon's TOC is read (inference). The code has no 16001 check; it uses `isRetail = WOW_PROJECT_ID == WOW_PROJECT_MAINLINE`, which is false on Forever since the client got its own project ID, and that flag only changes the AutoCast shine texture. | CONFIRMED (read) | `LibCustomGlow-1.0.lua` lines 16-27, 151 |
| Forever has its own project ID `WOW_PROJECT_CAMELOT` (18) since the 2026-10-01 beta build. | CONFIRMED as stated by two addon sources; not read in Blizzard's source | `OLD/shamanpower/repo/SPCompat.lua` lines 22-33; ElvUI LAB fork line 19 (`WOW_PROJECT_ID == WOW_PROJECT_CAMELOT`); `DL/WoWUIDev_Ace3/.luacheckrc` line 111 |
| API works on any region: `PixelGlow_Start/Stop`, `AutoCastGlow_Start/Stop`, `ButtonGlow_Start/Stop`, `ProcGlow_Start/Stop`. The proc-glow flipbook atlases it relies on are used by Blizzard's own action buttons on the Forever branch. | CONFIRMED | `LibCustomGlow-1.0.lua` lines 261-952; `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ActionBar/Shared/ActionButtonSpellAlerts.xml` lines 7-14 |
| Shipped on Forever by BigWigs, DBM, ElvUI, Plater, VuhDo, Grid2. ShamanPower copied its ProcGlow code inline instead. | CONFIRMED | section 1 table; `OLD/shamanpower/repo/ShamanPowerTextures.lua` lines 531-533 |

#### LibButtonGlow-1.0 (Nevcairiel) - works, not needed

Repo `https://repos.wowace.com/wow/libbuttonglow-1-0` (git). MINOR 11; tag 1.3.7 = HEAD, 2026-11-14 ("Guard against secret cooldowns directly, not with a version check"). TOC `120100,120105,11509,50504,20506,16001`. License BSD. API is just `ShowOverlayGlow(frame)` / `HideOverlayGlow(frame)`, the classic square proc glow. Used on Forever by Bartender4 through LAB. LibCustomGlow's header says it "contains work of" this library and offers the same glow plus three more. All CONFIRMED: `DL/wowace_libbuttonglow/`; LAB lines 2390-2404.

Native alternative: `ActionButtonSpellAlertManager:ShowAlert(button)` / `HideAlert(button)` exists on Forever and TotemTimers calls it on its own buttons. CONFIRMED: `DL/uisrc-forever/ActionButtonSpellAlerts.lua` lines 117-135; `OLD/totemtimers/repo/XiTimers.lua` lines 929-936. Whether calling Blizzard's manager on addon-made secure buttons can spread taint is UNVERIFIED; LAB sets `Feat_UseVanillaOverlayGlow = false` and avoids it (line 58).

#### LibRangeCheck-3.0 (WeakAuras) - works, not relevant

Repo `https://github.com/WeakAuras/LibRangeCheck-3.0`. MINOR 39. Latest commit 2026-11-07 "Check for secret values in Forever as well"; latest release 1.0.17 from 2024-08-25. License MIT. No TOC lists 16001, but the code has `local isForever = interfaceVersion >= 16000 and interfaceVersion < 20000` and uses the Era data tables for Forever. Shipped on Forever by Plater. All CONFIRMED: `DL/WeakAuras_LibRangeCheck-3.0/LibRangeCheck-3.0/LibRangeCheck-3.0.lua` lines 53-61, 297-394, 4078-4079; Plater `.pkgmeta`.

It estimates the distance from the player to a **unit**. Totem spells have no target, and "am I in range of my own totem" is not a unit-range question, so it does not help the wheel. For a targeted spell on the wheel (Earth Shield, for example) the native `C_Spell.IsSpellInRange` is enough. (Inference from the library's purpose, UNVERIFIED in game.)

---

## 3. Foundation libraries everything above needs

| Library | Latest | License | Source |
|---|---|---|---|
| LibStub (minor 2) | SVN r109, 2021-05-04; unchanged because it is complete | Public Domain | WowAce SVN `libstub/trunk`; also `LibStub/` inside the Ace3 repo. CONFIRMED: `DL/wowace/libstub/LibStub.lua` |
| CallbackHandler-1.0 (minor 8) | SVN r29, 2025-11-18 | BSD-2.0 (TOC) | WowAce SVN `callbackhandler/trunk`; also inside the Ace3 repo. CONFIRMED |

How LibStub works (CONFIRMED, `DL/wowace/libstub/LibStub.lua` lines 20-41): every library file starts with `LibStub:NewLibrary("Name", minor)`. If a copy with the same or higher minor is already loaded, that returns nil and the file stops. If the loaded copy is older, the new file upgrades it in place. So when several addons embed the same library, the whole UI shares one instance and it ends up being the newest copy any enabled addon carries. `LibStub("Name", true)` fetches a library and returns nil quietly if it is absent, which is how optional libraries (Masque) are detected.

A consequence worth knowing, from ShamanPower's tooling notes: "a newer copy loading later runs its upgrade over ours (2026-10-21: AceDBOptions-3.0 17 in another addon reset our Profiles page)", so that author ships the newest version of every bundled library and checks it in CI. CONFIRMED as that author's statement: `OLD/shamanpower/repo/tools/ci/lib_versions.py` docstring.

---

## 4. Packaging: how libraries get into the addon

### 4.1 What the BigWigs packager does

| Fact | Status | Source |
|---|---|---|
| `release.sh` copies the checkout into `.release/<Addon>/`, checks out each `externals:` entry of `.pkgmeta` into that tree, zips it, and can upload to CurseForge, WoWInterface, Wago and a GitHub release. Latest release v2.7.0 (2026-11-05); master commit 2026-11-30. | CONFIRMED | `https://github.com/BigWigsMods/packager` README (`DL/BigWigsMods_packager/README.md` lines 1-17); GitHub API |
| It understands Forever: maps `forever`/`camelot` game types, detects `16???` interface numbers, recognises `_Camelot.toc`, supports `@version-forever@` blocks, uploads with a Forever game id. README example: `ForeverOnly.lua [AllowLoadGameType camelot][ExcludeLoadGameType standard, classic]`. | CONFIRMED | `DL/BigWigsMods_packager/release.sh` lines 80, 212, 1187, 2909; README line 295 |
| Externals syntax: `path: url`, or a block with `url`, and optionally `tag`, `branch`, `commit`, `type`, `path`. **No tag = latest commit of the default branch (or SVN trunk). `tag: latest` = newest tag.** Git, SVN, Mercurial and zip are supported. A GitHub URL may carry a subfolder: `https://github.com/owner/repo.git/Subfolder` or `https://github.com/owner/repo/Subfolder`. | CONFIRMED | `https://github.com/BigWigsMods/packager/wiki/Preparing-the-PackageMeta-File` (saved `DL/packager-wiki/`); `release.sh` lines 2096-2113, 2319-2333 |
| WowAce URLs containing `/trunk` or `/tags/` are treated as SVN and need the `svn` client. On GitHub Actions the action installs subversion automatically when the `.pkgmeta` has such URLs. | CONFIRMED | `release.sh` lines 2300-2338; `DL/BigWigsMods_packager/setup-packager.sh` |
| Running it locally needs bash 4.3 or newer, git 2.13+, curl, zip, and svn for SVN externals. | CONFIRMED | README lines 421-437; `release.sh` lines 74-77 |
| This Mac has bash 3.2.57 and no `svn`, so `release.sh` cannot run here without `brew install bash subversion`. | CONFIRMED on this machine | `bash --version`, `which svn` |
| Secrets: `CF_API_TOKEN`, `WAGO_API_TOKEN`, `WOWI_API_TOKEN`, `GH_API_TOKEN`. The older `CF_API_KEY` and `GITHUB_OAUTH` still work but are marked deprecated in the script (the wiki example and ForeverTotems/TotemTimers workflows still use them). Project IDs come from TOC lines `## X-Curse-Project-ID`, `## X-Wago-ID`, `## X-WoWI-ID`. | CONFIRMED | README lines 31-41, 404-415; `release.sh` lines 506-512 |
| The workflow needs `permissions: contents: write` to create the GitHub release, and `fetch-depth: 0` for the changelog. Tags should be annotated. | CONFIRMED | `https://github.com/BigWigsMods/packager/wiki/GitHub-Actions-workflow`; `OLD/forevertotems/repo/.github/workflows/release.yml` |
| While copying, the packager rewrites `.lua`, `.md`, `.toc`, `.txt`, `.xml` (keyword substitution such as `@project-version@`, debug-block handling, line endings). Paths listed under `plain-copy:` are copied untouched. `embedded-libraries:` lists CurseForge slugs of libraries that are committed in the repo ("hard embed") so their authors still get credit. | CONFIRMED | wiki "Preparing the PackageMeta File" sections "Copying files without processing" and "Specifying dependencies" |
| Build keywords: `#@no-lib-strip@ ... #@end-no-lib-strip@` in a TOC removes those lines only in a "nolib" build; `#@non-debug@` blocks hold lines prefixed with `# ` that become active only in a packaged build; `--@debug@` Lua blocks run only from an unpackaged checkout. `enable-nolib-creation` defaults to no. | CONFIRMED | README lines 129-185, 68-71 |

### 4.2 The two patterns in use, and what a developer does locally under each

**Pattern A - externals only (libraries are not in the repo).** Bartender4, Dominos, BigWigs, DBM, ElvUI, TotemTimers, VuhDo, Grid2. CONFIRMED from their `.pkgmeta` files and repo trees (Dominos and DBM have no committed `libs` folder; Bartender4 commits only `LibDataBroker-1.1.lua` and `SimpleSticky.lua`).

A raw checkout has no libraries, so these authors do one of:
1. Install the libraries as standalone addons and name them in `## OptionalDeps` so they load first. Bartender4's TOC lists `Ace3, Masque, LibButtonGlow-1.0, LibActionButton-1.0, LibKeyBound-1.0, LibDBIcon-1.0, LibWindow-1.1, LibSharedMedia-3.0, ...`; BigWigs goes further and keeps its embedded-library lines inside `#@non-debug@` so a checkout loads only the standalone copies. CONFIRMED: both TOCs (URLs in section 1).
2. Run the packager locally (`release.sh -d -z` skips upload and zip) and use or copy the `Libs` folder it builds under `.release/`. Flags CONFIRMED in README usage; that this is what those authors do is UNVERIFIED.

Problem with option 1 for Shamster today: the standalone Ace3 release on CurseForge is still r1403 from August, without 16001 and without the Forever AceDB changes. CONFIRMED (summary): `https://www.curseforge.com/wow/addons/ace3`.

**Pattern B - vendored (library copies committed in the repo).** ShamanPower (no `.pkgmeta` at all), Details (`.pkgmeta` has no externals), Questie, RCLootCouncil. Plater does both: committed copies and externals for the same paths. CONFIRMED from repo trees and `.pkgmeta` files.

A raw checkout runs as-is. The developer only links the checkout into the game's AddOns folder.

### 4.3 TOC and embeds.xml ordering

Observed in every addon read (CONFIRMED: `OLD/shamanpower/repo/embeds.xml`, `OLD/totemtimers/repo/embeds.xml`, Dominos `embeds.xml`, Bartender4 TOC):

1. `LibStub\LibStub.lua` first.
2. `CallbackHandler-1.0` next.
3. Ace libraries, each through its own `.xml` (AceGUI before AceConfig, AceDB before AceDBOptions). `AceConfig-3.0.xml` itself pulls in Registry, Cmd and Dialog (CONFIRMED: `DL/WoWUIDev_Ace3/AceConfig-3.0/AceConfig-3.0.xml`).
4. LibSharedMedia before AceGUI-3.0-SharedMediaWidgets; LibDataBroker before LibDBIcon (LibDBIcon errors if LDB is missing: `DL/wowace/libdbicon/LibDBIcon-1.0.lua` lines 10-12).
5. Other libraries, then locale files, then the addon's own files.

The usual layout is one `embeds.xml` listed as the first file in the TOC. When a library repo nests its own LibStub and CallbackHandler copies (LibDBIcon, LibSharedMedia do), include only the inner library folder (`LibDBIcon-1.0\LibDBIcon-1.0\lib.xml`), as ShamanPower does, or pull only that subfolder.

`## OptionalDeps` means "addons that must load first if available" (CONFIRMED (summary): `https://warcraft.wiki.gg/wiki/TOC_format`). List `Masque` there so `LibStub("Masque", true)` finds it, and list the standalone library addon names (`Ace3, LibSharedMedia-3.0, LibDBIcon-1.0, LibEditMode, LibCustomGlow-1.0`) so a user's standalone copy loads before Shamster's embedded one. All surveyed addons do this.

Forever TOC basics (CONFIRMED (summary), same wiki page): `## Interface: 16001`; game type tokens `forever` and `camelot` in the `mainline` family; suffix files `Addon_Forever.toc` / `Addon_Camelot.toc`. A Forever-only addon can ship a single plain TOC (ForeverTotems and TotemTimers do: CONFIRMED in their TOCs).

### 4.4 Recommended approach for Shamster

**Commit the libraries (Pattern B), package with the BigWigs action, refresh deliberately.**

1. **Commit unmodified copies under `Libs/`**, taken from trunk/master (not from old tags: see Ace3 and LibCustomGlow above). Starting set: LibStub, CallbackHandler-1.0, AceAddon-3.0 (optional), AceDB-3.0, AceDBOptions-3.0, AceGUI-3.0, AceConfig-3.0, AceComm-3.0 (for ChatThrottleLib), LibDataBroker-1.1, LibDBIcon-1.0. Add LibCustomGlow-1.0, LibEditMode, LibSharedMedia-3.0 + AceGUI-3.0-SharedMediaWidgets when the feature that needs each one is built. Masque is never committed or embedded.
2. **Why this over externals:** a checkout then runs on both Windows and macOS with nothing but git; no bash 4.3, no svn, no packaging step, and what is tested is exactly what ships. The big-addon pattern (externals) optimises for many contributors and frequent releases; its cost is a local bootstrap that does not work out of the box on a Mac (bash 3.2, no svn; CONFIRMED here) and presumably not on stock Windows either (UNVERIFIED). The nearest peer with a similar library set, ShamanPower, vendors.
3. **Licensing in an MIT repo:** the libraries stay under their own licenses and are only aggregated. Keep each library's license file or header, do not modify them (LibEditMode's and Masque's licenses allow bundling only unmodified), and add one line to `LICENSE` or the README: "Files under `Libs/` are third-party and carry their own licenses" (ShamanPower's `LICENSE.txt` does this; CONFIRMED). Known oddities: LibDBIcon's TOC says All Rights Reserved while its project page says BSD-style; LibSharedMedia's header says LGPL v2.1 while its project page says All Rights Reserved; LibDataBroker states no license. All three are embedded by nearly every addon surveyed. This is a description of what was found, not legal advice.
4. **`.pkgmeta`:** `package-as: Shamster`, `manual-changelog`, an `ignore:` list (tests, docs, `.github`, tooling), `plain-copy: - Libs` so the packager does not rewrite vendored files, and `embedded-libraries:` with the CurseForge slugs (`ace3`, `libdbicon-1-0`, ...). No `externals:`.
5. **Line endings:** add a `.gitattributes` entry such as `Libs/** -text` so git never rewrites vendored files across Windows and macOS. (My suggestion; ShamanPower's vendored AceDB is CRLF while upstream is LF, which is the kind of churn this avoids. CONFIRMED for the observation.)
6. **Staying current:** a small script or checklist that re-copies each library from its source and prints the old and new `MINOR` numbers, run before each release. ShamanPower's `tools/ci/lib_versions.py` is a working model of the check.
7. **Release:** GitHub Action `BigWigsMods/packager@v2` on annotated tags, `permissions: contents: write`, `fetch-depth: 0`, secrets `CF_API_TOKEN` and `WAGO_API_TOKEN`, TOC lines `## X-Curse-Project-ID` and `## X-Wago-ID`. Because there are no SVN externals, the runner needs nothing extra.
8. **Local dev loop:** link the checkout into the game's AddOns folder once, then edit and `/reload`.
   - macOS: `ln -s <checkout> "<WoW>/_forever_/Interface/AddOns/Shamster"`.
   - Windows: `mklink /J "<WoW>\_forever_\Interface\AddOns\Shamster" <checkout>` (a directory junction).
   - Both commands and the folder name `_forever_` are UNVERIFIED: the name appears only in a ShamanPower test fixture (`OLD/shamanpower/repo/tools/ci/tests/custom_sounds.lua` line 57), and ForeverTotems' beta-era script used `_classic_beta_`.
   - The TOC must sit at the root of the linked folder and be named `Shamster.toc`.

**If externals are preferred later** (Pattern A): list each library in `.pkgmeta` with no tag; take Ace3 pieces, LibStub and CallbackHandler from `https://github.com/WoWUIDev/Ace3/<Folder>` so only LibDBIcon and LibSharedMedia need SVN (no maintained GitHub mirror of either was found: CONFIRMED by repository search, only stale third-party mirrors); git-ignore `Libs/`; and populate it locally by running `release.sh -d -z` once and copying `.release/Shamster/Libs` back, which needs bash 4.3+ and svn on the developer's machine.

---

## 5. Could not confirm

1. **Anything in a running client.** No library was loaded on Forever by me. "Works on Forever" above means: declares 16001 or has explicit Forever code, has commits after launch, and ships inside addons that have Forever releases.
2. **CurseForge's own Forever popularity ranking** (search is blocked to automated requests). The popularity baseline is Wago's Forever-filtered listing, whose download counts are lifetime totals across all game flavors.
3. **Whether `CHAT_MSG_ADDON` arguments can be secret on Forever**, and therefore whether AceComm's unguarded receive handler can error. This decides whether AceComm's `RegisterComm` is safe or whether Shamster must own the handler (recommended either way).
4. **Whether ChatThrottleLib v32's throttle retry is sufficient in practice** or ShamanPower's extra per-prefix queue is still needed; the two sources disagree in their comments.
5. **Licenses of LibDBIcon-1.0 and LibSharedMedia-3.0** (file metadata and project pages disagree) and of LibDataBroker-1.1 (none stated).
6. **How LibActionButton's click wrap interacts with a custom secure wheel.** The "not suited" verdict rests on reading its code and on Bartender4's workarounds, not on a test.
7. **Taint safety of calling `ActionButtonSpellAlertManager` on addon-made secure buttons**, and how LibCustomGlow's glows look on round wheel buttons.
8. **Masque on Forever in detail:** it takes its Classic code path there (version check); the visual result on custom buttons was not seen.
9. **LibEditMode with protected frames on Forever** beyond what TotemTimers' code implies; EditModeExpanded's library code was not read.
10. **`InterfaceOptions_AddCategory`:** the deprecated-wrappers file is empty on the Forever branch, but the whole client source was not searched.
11. **Packager behaviour when a path is both committed and listed as an external** (Plater's hybrid): not traced in `release.sh`.
12. **Windows specifics:** which bash Git for Windows ships, whether `svn` is present, the `mklink /J` form, and the Forever install folder name.
13. **Closed-source Forever totem addons** (TotemWatch, Kedge's Totem Ring, TotemWheel): which libraries they embed is unknown.
14. **CurseForge figures** were read through a summarising fetch, not the raw page, and that fetch reported some internally inconsistent date labels.
15. **GitHub `.pkgmeta` counts** are code-search totals and miss addons that vendor libraries or are not indexed.
