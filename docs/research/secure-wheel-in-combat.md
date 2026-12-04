# How can a Wheel cast and switch Category in combat?

Research for Shamster (WoW: Forever, patch 1.60.1, Interface 16001). Written 2026-12-04.
Nothing here was run in a game client. Every claim is tagged:

- **CONFIRMED**: I read it at the cited file and line (or wiki page). For addon sources this means "the shipping code does this" or "the author states this in a comment", not that I saw it work.
- **UNVERIFIED**: inferred, from memory, or not readable from source.

## Answer

**Mouse wheel and your keybinds, stated plainly:** scrolling while the cursor is over the Category Button will run Shamster's secure category switch and should **not** fire your MOUSEWHEELUP / MOUSEWHEELDOWN bindings; everywhere else your bindings fire as normal. Confidence: high (about 90%), not certain. No document says it in one sentence; it rests on Blizzard's own source comment that a wheel handler exists "to prevent event from falling through to next frame", on Blizzard's dozen no-op wheel handlers, and on two shipping addons that depend on it. A two-minute in-game test settles it (check 1 below). If it leaks, there is a fallback with documented precedence: bind the wheel to Shamster with override bindings while the cursor is over the button.

| # | Interaction | Feasible in combat? | Confidence |
|---|---|---|---|
| 1 | Hover opens ring, leaving button-plus-ring area closes it | Yes | High for open; medium-high for close (recommended close mechanism is Blizzard's own driver but no Forever addon I read uses it) |
| 2 | Switch category (spells of the ring change) | Yes, either option. Recommend one pre-built ring per category, shown/hidden by a secure state attribute | High |
| 3 | Mouse wheel over Category Button switches category; wheel keybinds do not fire there | Yes; `SecureHandlerMouseWheelTemplate` exists and has no combat gate | High for the snippet running; high-not-certain for binding suppression |
| 4 | Right-click opens a ring of categories; clicking one switches and closes | Yes | High |
| 5 | Left-click recasts last spell of the category | Yes ("last spell clicked", not "last spell that succeeded") | High |
| 6 | Hold key: wheel at cursor; release: cast spell under cursor | Yes. A snippet can anchor a frame to `$cursor` in combat. OPie ships exactly this on Forever | High for mechanism; medium for edge cases (modifiers, lost key-up) |
| 7 | One keybind per category | Yes, hidden secure buttons with `type="attribute"` | High |
| 8 | Midnight-era restrictions on secure handlers / addon cast buttons | None found on Forever. Several sharp edges listed in section 8 | Medium-high |

## Sources

Local base directory, written once: `<research-downloads>` (called `$S` below).

| Alias | What | Where |
|---|---|---|
| UISRC | Blizzard UI source, `forever` branch, commit `d9c22e32` "1.60.1 (71139)", 2026-11-25 | https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns ; local clone `$S/dl-wheel/uisrc-full/repo/Interface/AddOns` |
| TT | TotemTimers 20.32 (Forever, Interface 16001), commit `882493d`, 2026-12-03. All Rights Reserved | https://github.com/Xianghar/TotemTimers ; `$S/dl/totemtimers/repo` |
| SP | ShamanPower 3.0.9.21 (Interface 120100, 16001), commit `34d1ae0`, 2026-11-29. All Rights Reserved | https://github.com/taubut/ShamanPower ; `$S/dl/shamanpower/repo` |
| FT | ForeverTotems, commit `4a499e4`, 2026-11-27 (MIT) | https://github.com/bverger/ForeverTotems ; `$S/dl/forevertotems/repo` |
| OPIE | OPie **7.5** core, read from a third-party mirror (`luhao007/WoW-Classic-Addons` @ `8b44708`, 2025-11-01). All Rights Reserved. The current OPie 8.10.5a (2026-12-01) lists 1.60.1 as compatible and its notes describe Forever fixes, but its download is gated and I did not read that version's source | `$S/dl-wheel/opie/OPieCore.lua` ; https://www.townlong-yak.com/addons/opie/release/8.10 |
| LAB | LibActionButton-1.0 r171, master `43267bb`, 2026-11-19 (used by Bartender4) | https://github.com/Nevcairiel/LibActionButton-1.0 ; `$S/dl-wheel/lab/LibActionButton-1.0.lua` |
| WIKI | Warcraft Wiki raw wikitext, fetched 2026-12-04 | `$S/dl-wheel/wiki/*.wiki` ; URLs given per claim |

UISRC paths below are relative to `Interface/AddOns/`. "RAE" = `Blizzard_RestrictedAddOnEnvironment`.

Dominos was not read. OPie is the mouse radial reference; LAB stands in for Bartender4's flyout and click handling.

## 0. Ground facts used throughout

| Claim | Tag | Source |
|---|---|---|
| Secure snippets compile and run on the live Forever build. They did not on beta 1.60.1.69913 ("attempt to call a nil value" at RestrictedExecution.lua:79) and were fixed in 1.60.1.70009 (2026-09-26). Live is 71139. | CONFIRMED as the ShamanPower author's measured notes; TotemTimers ships on snippets with no fallback | SP `SPCompat.lua:1159-1206`; TT `TTActionBars.lua:75-129` |
| A snippet may call `Show`, `Hide`, `SetPoint`, `ClearAllPoints`, `SetAttribute`, `SetBindingClick`, `ClearBindings`, `RegisterAutoHide`, `CallMethod` on a frame handle whenever the frame is protected, in or out of combat. The only gate is "frame is protected, or not in combat". | CONFIRMED | UISRC `RAE/RestrictedFrames.lua:79-99` (gate), `394-408`, `446-498`, `522-535`, `545-562`, `647-668`, `819-835` |
| Snippet `SetAttribute`: name must not start with `_`; value must be string, number, boolean, nil or a frame handle. `GetAttribute` returns nothing for names starting with `_`. | CONFIRMED | UISRC `RAE/RestrictedFrames.lua:192-203`, `522-535` |
| Tables: `newtable(...)` creates a restricted table; it may hold strings, numbers, booleans, other restricted tables and frame handles; secret values are rejected. `pairs`, `ipairs`, `tinsert`, `wipe`, `table.sort` etc. are provided. | CONFIRMED | UISRC `RAE/RestrictedInfrastructure.lua:168-209`, `282-297`; `RAE/RestrictedExecution.lua:276-333` |
| State persists between snippets. Each explicitly protected header has one "managed environment"; a global assigned in one snippet is readable by every later snippet run against that header (its own template snippets, `Execute`, and every script wrapped with it as header). Locals do not persist. | CONFIRMED | UISRC `RAE/RestrictedExecution.lua:189-199` (reads fall back to the working table, writes go to it), `RAE/RestrictedInfrastructure.lua:591-627`; in use: TT `GamePad/GamePadWheel.lua:250-274` (`holdTicks`, `wheelOpen`), OPIE `OPieCore.lua:171-188` |
| A template snippet (`_onenter` on button X) runs in X's own environment; a wrapped script runs in the header's environment with `self` = the wrapped frame and `control`/`owner` = the header. | CONFIRMED | UISRC `RAE/SecureHandlers.lua:47-74`; `RAE/RestrictedInfrastructure.lua:608-611` (`owner`); WIKI https://warcraft.wiki.gg/wiki/RestrictedEnvironment ("control ... remains as an alias for owner") |
| A snippet body may not contain the text `function` or the characters `{` `}` anywhere, including in comments, strings and attribute names. | CONFIRMED | UISRC `RAE/RestrictedExecution.lua:58-66` |
| Insecure addon code cannot `SetAttribute`, show, hide, move or re-parent protected frames in combat, and cannot use `SecureHandlerWrapScript` / `Execute` / `SetFrameRef` in combat. Bindings cannot be set by insecure code in combat. | CONFIRMED | WIKI https://warcraft.wiki.gg/wiki/Secure_Execution_and_Tainting ("only outside combat"); UISRC `RAE/SecureHandlers.lua:430-440`; WIKI https://warcraft.wiki.gg/wiki/API_SetBinding |

## 1. Hover open / close in combat

### What the source provides

| Claim | Tag | Source |
|---|---|---|
| `SecureHandlerEnterLeaveTemplate` runs `_onenter` / `_onleave` only for real mouse motion (`motion` true) and only runs `_onleave` after an `_onenter`. Wrapping `OnEnter`/`OnLeave` with `SecureHandlerWrapScript` behaves the same but runs in the header's environment. | CONFIRMED | UISRC `RAE/SecureHandlerTemplates.xml:90-105`; `RAE/SecureHandlers.lua:292-329` |
| `handle:IsUnderMouse()` is a pure rectangle test against the cursor. It needs no mouse focus and the frame need not be mouse-enabled. Blizzard deliberately does not expose mouse focus "because an insecure frame could be appearing on top of it". | CONFIRMED | UISRC `RAE/RestrictedFrames.lua:304-342`, `360-369` |
| **`IsUnderMouse(true)` (recursive) is broken on this client.** `RF_CheckUnderMouse` returns from inside its loop at the first protected, visible child: true if that child is under the cursor, otherwise the result of recursing into that child's children. Later siblings are never tested, so it returns nil for a cursor over child 2..n. | CONFIRMED by reading the loop | UISRC `RAE/RestrictedFrames.lua:347-358` |
| ShamanPower hit this and replaced the recursive call with an explicit loop over `newtable(self:GetChildren())` calling non-recursive `IsUnderMouse()`. | CONFIRMED (author's statement and code) | SP `ShamanPower.lua:55-67` |
| TotemTimers still uses `IsUnderMouse(true)` in its `_onleave` snippets and adds an `_onenter` on every child that re-shows the menu. Whether that still closes correctly on Forever I cannot tell from source. | CONFIRMED that the code does this; behaviour UNVERIFIED | TT `TTActionBars.lua:97-98`, `207-214` |
| On Mainline/Forever, `OnLeave` fires with `motion=true` the instant a secure click casts, while the cursor is still over the button. | CONFIRMED as the ShamanPower author's statement; not tested | SP `ShamanPower.lua:84-89` |
| `RegisterAutoHide(seconds)` hands the frame to Blizzard's SecureHoverDriver, which polls the cursor every frame against a set of rectangles (the frame's rect plus any added with `AddToAutoHide`), and hides the frame `seconds` after the cursor leaves the set. It is purely geometric and independent of enter/leave events. | CONFIRMED | UISRC `RAE/SecureHoverDriver.lua:1-18`, `114-179`, `189-214`; `RAE/RestrictedFrames.lua:647-668`; WIKI https://warcraft.wiki.gg/wiki/RestrictedEnvironment (handle:RegisterAutoHide) |
| Three traps in that driver: (a) the countdown only starts after the cursor has been inside at least once; a frame the cursor never entered is never hidden. (b) If the frame's rect changed since registration, tracking is silently dropped and the frame is never auto-hidden. (c) `AddToAutoHide` must be called immediately after `RegisterAutoHide`, before the next frame, or it errors. | CONFIRMED | UISRC `RAE/SecureHoverDriver.lua:141-146`, `129-140`, `196-211` |
| None of TotemTimers, ShamanPower or ForeverTotems uses `RegisterAutoHide`; Blizzard's own UI does not call it either. | CONFIRMED (grep over the three repos and UISRC) | - |
| Alpha is not protected: Blizzard's comment "Cannot expose GetAlpha since alpha is not protected". Insecure code can therefore fade a protected frame in combat. | CONFIRMED comment; the inference that insecure `SetAlpha` works in combat is UNVERIFIED | UISRC `RAE/RestrictedFrames.lua:145` |

### The patterns compared

| Pattern | How | Pitfalls |
|---|---|---|
| **A. Enter/leave on every button** (TotemTimers, ShamanPower) | Centre `_onenter` shows children. Centre and every child have `_onleave`: "if nothing in the family is under the mouse, hide". | Needs the recursive test that is broken here, or a hand-written loop. Built for flyouts whose buttons touch; a ring has a **gap** between centre and ring, so leaving the centre finds nothing under the mouse and the ring closes before the cursor arrives, unless hit rects are padded to overlap. Flicker when a leave hides the sibling the cursor is about to enter. If an insecure frame takes focus while the cursor is geometrically inside, the leave says "still inside" and no later event closes it: stuck open. The click-cast `OnLeave` quirk has to be handled per button. |
| **B. One invisible hit frame** covering centre plus ring, with its own enter/leave | The gap is inside the hit frame. | A mouse-enabled invisible square blocks clicks into the world unless clicks are disabled on it (`SetMouseClickEnabled(false)`, as OPie does for its motion trap, OPIE `OPieCore.lua:150-157`). Moving onto a ring button fires the hit frame's `OnLeave`, so every ring button still needs a leave handler, unless ring buttons propagate motion to the frame beneath. `SetPropagateMouseMotion` exists (WIKI https://warcraft.wiki.gg/wiki/API_ScriptRegion_SetPropagateMouseMotion) but `SecureFrameTemplate` carries `propagateMouseInputMask="Clicks"` (UISRC `Blizzard_FrameXML/SecureTemplatesBase.xml:4`) whose meaning I could not determine: UNVERIFIED whether secure buttons may propagate motion. |
| **C. `RegisterAutoHide` on the ring container** (recommended) | Centre `_onenter` shows the container and registers it. The container's rect is the ring's bounding square, which contains the centre and the gap. | The three traps above. Mitigate (a) by also checking `W:IsUnderMouse()` in the centre's `_onleave` and hiding at once if the cursor is already outside; mitigate (b) by registering after every re-anchor. Corners of the bounding square count as "inside" (cosmetic). No Forever addon proves it in combat, so it is check 2. |

Two things no pattern can do: a hover **delay** before opening (there is no clock in the restricted environment, section 8), so the ring opens the instant the cursor touches the button. If that feels twitchy, show the ring securely at once and let insecure code fade its alpha in over ~100 ms (cosmetic only; relies on the alpha inference above).

## 2. Switching category in combat

| Claim | Tag | Source |
|---|---|---|
| A secure state attribute drives it: setting `state-<id>` on a `SecureHandlerStateTemplate` frame runs its `_onstate-<id>` snippet with the new value, from any secure origin (another snippet, a `type="attribute"` button, a state driver). | CONFIRMED | UISRC `RAE/SecureHandlerTemplates.xml:13-19`; `RAE/SecureHandlers.lua:107-115` |
| Option (b) is legal: a snippet may `SetAttribute("spell", id)` on a protected button in combat, reading ids from a `newtable` staged out of combat or from staged attributes. | CONFIRMED | section 0; in use: TT `TTActionBars.lua:151-170` (child click rewrites the parent's `*type1`/`*spell1`), TT `GamePad/GamePadWheel.lua:345-351`, OPIE `OPieCore.lua:566-572` |
| `type="spell"` casts by id when the attribute is numeric (`CastSpellByID`), else by name. | CONFIRMED | UISRC `Blizzard_FrameXML/SecureTemplates.lua:396-405` |
| Icons in combat: `handle:CallMethod(name, ...)` calls `frame[name]` with taint forced on, inside a pcall, so addon Lua can repaint without endangering the secure path. Blizzard's comment says this "supports already-possible functionality" otherwise done by hooking `OnAttributeChanged`. | CONFIRMED | UISRC `RAE/RestrictedFrames.lua:805-835` |
| Shipping proof of an icon repaint on a protected button in combat: TotemTimers' multicast button has an `_onattributechanged` snippet that calls `self:CallMethod("UpdateTexture")` when `*spell1` changes; the method does `self.icon:SetTexture(C_Spell.GetSpellTexture(spell))`. A sibling method is commented "secure, also in combat". | CONFIRMED (code and author comment; not tested by me) | TT `MultiSpell.lua:106-135` |
| `Texture:SetTexture` is not a protected function and accepts secret values from tainted code. | CONFIRMED | UISRC `Blizzard_APIDocumentationGenerated/SimpleTextureBaseAPIDocumentation.lua:604-606` |

**Which option.** Both work. I recommend **(a) one pre-built ring per category**.

- (a) The switch snippet is "hide every ring container, show ring N". Each button's spell, icon, position and Masque skin are fixed at build time out of combat, so what is drawn on a button can never disagree with what it casts. Cost: up to 8 x 12 = 96 secure buttons, which is trivial.
- (b) 12 buttons. The switch snippet rewrites 12 `spell` attributes, shows/hides for the category's count, and either re-lays-out the ring with secure trigonometry or leaves gaps; icons depend on an insecure repaint per change. Proven technique, but more secure code, and a failed repaint shows spell A on a button that casts spell B.

Attribute rewriting is still needed in two places regardless: the Category Button's own recast spell (section 5) and the cursor-wheel key (section 6).

## 3. Mouse wheel

### The secure wheel handler

| Claim | Tag | Source |
|---|---|---|
| `SecureHandlerMouseWheelTemplate` exists on Forever. Its `OnLoad` calls `EnableMouseWheel(true)`; `OnMouseWheel` runs the `_onmousewheel` attribute as a snippet with signature `self, delta`. No combat check anywhere on that path. | CONFIRMED | UISRC `RAE/SecureHandlerTemplates.xml:78-88`; `RAE/SecureHandlers.lua:100-105`, `47-59` |
| `OnMouseWheel` can also be wrapped with `SecureHandlerWrapScript`; the wrap's signature is `self, offset` and it runs when not in combat or when the frame is protected. | CONFIRMED | UISRC `RAE/SecureHandlers.lua:266-269`, `331-351`, `411` |
| `delta` is 1 for up, -1 for down. Setting an `OnMouseWheel` script implies `EnableMouseWheel(true)`. | CONFIRMED | WIKI https://warcraft.wiki.gg/wiki/UIHANDLER_OnMouseWheel ; https://warcraft.wiki.gg/wiki/API_ScriptRegion_EnableMouseWheel |
| It can drive the switch: the snippet computes the next index and sets `state-cat` on the header, which runs `_onstate-cat` (nested snippet calls are supported by the environment stack). | CONFIRMED mechanism | UISRC `RAE/RestrictedExecution.lua:210-249`; section 2 |
| Shipping precedent: OPie creates its core as `"SecureActionButtonTemplate,SecureHandlerAttributeTemplate,SecureHandlerMouseWheelTemplate"`, sets `_onmousewheel`, and uses it while rings are open, including in combat. | CONFIRMED in OPie 7.5 | OPIE `OPieCore.lua:119`, `128`, `714-727` |
| `EnableMouseWheel` is a protected function and is not on the restricted frame handle. Wheel capture on the Category Button cannot be switched on or off in combat; decide it before combat. | CONFIRMED | UISRC `Blizzard_APIDocumentationGenerated/SimpleScriptRegionAPIDocumentation.lua:95-97`; `RAE/RestrictedFrames.lua` (no such method; `EnableMouse` only, `631-633`) |

### Does a wheel-enabled frame stop MOUSEWHEELUP / MOUSEWHEELDOWN bindings?

I found no sentence in Blizzard's docs or the wiki that says "key bindings on MOUSEWHEELUP do not fire when a frame handles the wheel". The evidence, strongest first:

| Evidence | Tag | Source |
|---|---|---|
| Blizzard's own comment on an empty `OnMouseWheel` method: "Current custom systems don't support mouse wheel events, prevent this from doing anything / event handler exists to prevent event from falling through to next frame." This file loads on Forever (no game-type restriction in the TOC). | CONFIRMED | UISRC `Blizzard_SharedXML/CustomBindingButtonMixin.lua:54-57`; `Blizzard_SharedXML/Blizzard_SharedXML.toc:197` |
| Blizzard assigns `nop` to `OnMouseWheel` on 13 frames (menus, settings canvas, world map and flight map borders, friends list...). A no-op wheel handler has no purpose except to swallow the wheel. Two of the 13 are Forever-specific files. | CONFIRMED | UISRC `Blizzard_Menu/Camelot/Menu.xml:18`; `Blizzard_FriendsFrame/Camelot/FriendsFrame.xml:754`; `Blizzard_Settings_Shared/Blizzard_SettingsPanel.lua:96`; `Blizzard_WorldMap/Blizzard_WorldMap.xml:123`; `Blizzard_FlightMap/Blizzard_FlightMap.xml:33` |
| Wiki: "If a widget does not have an OnMouseWheel handler, the event is passed on to underlying frames." (So with a handler it is not.) | CONFIRMED | WIKI https://warcraft.wiki.gg/wiki/UIHANDLER_OnMouseWheel |
| There is no wheel pass-through switch. Wiki: "The OnMouseWheel event is not considered to be a click event and will not propagate." Blizzard's XML schema lists only `Motion`, `Clicks`, `Both` for mouse propagation, and the generated API docs have `SetPropagateMouseClicks`, `SetPropagateMouseMotion`, `SetPropagateKeyboardInput` and nothing for the wheel. | CONFIRMED | WIKI https://warcraft.wiki.gg/wiki/API_ScriptRegion_SetPropagateMouseClicks ; UISRC `Blizzard_SharedXML/UI.xsd:219-225`; `Blizzard_APIDocumentationGenerated/SimpleScriptRegionAPIDocumentation.lua:24-47`, `677-697` |
| To capture the wheel as a key, Blizzard's keybinding UI needs an `OnMouseWheel` script that translates `delta` into "MOUSEWHEELUP"/"MOUSEWHEELDOWN", and the settings scroll box forwards its own wheel event to that listener. The wheel reaches frames as `OnMouseWheel`, frame under the cursor first, not as a key press. | CONFIRMED | UISRC `Blizzard_Settings_Shared/Blizzard_Keybindings.lua:14-24`; `Blizzard_Settings_Shared/Blizzard_SettingsPanel.lua:90-94` |
| ShamanPower, shipping on Forever, toggles `EnableMouseWheel` on its mover boxes and comments: "In Unlock UI a box takes the mouse wheel (size / opacity); outside it the wheel over a box zooms the camera as usual." Camera zoom is the default MOUSEWHEEL binding. | CONFIRMED (author's comment and code) | SP `ShamanPowerUnlock.lua:312-317`, `2432` |
| OPie registers both an override binding on the wheel keys and an `_onmousewheel` on its full-screen secure frame, and calls `EnableMouseWheel(false)` on that frame when the user has no wheel-based ring binding. Both would step twice per notch, and the disable would be pointless, unless a wheel-enabled frame takes the wheel away from bindings. | CONFIRMED code; the conclusion is my inference | OPIE `OPieCore.lua:332-335`, `714-727`, `969` |
| CAMERAZOOMIN / CAMERAZOOMOUT are ordinary bindings on Forever. | CONFIRMED | UISRC `Blizzard_FrameXML/Bindings_Camelot.xml:1418-1431` |

**Conclusion.** The frame under the cursor that has a wheel handler gets the event and it goes no further; bindings are what happens when no frame takes it. Confidence about 90%. What I could not read from source: the engine's dispatch order itself, behaviour with a modifier held (SHIFT-MOUSEWHEELUP), and behaviour during mouselook (right button held, cursor hidden).

**Scope note.** Ring buttons have no wheel handler, so the wheel over a ring button or the gap passes to whatever is beneath (wiki line above). With the handler only on the Category Button, scrolling over the open ring fires your normal bindings. That matches "the keybinds still fire everywhere else"; if you would rather the whole open wheel cycle categories, the ring container needs its own wheel handler.

**Fallback if the test shows a leak.** A snippet may create override bindings in combat (`handle:SetBindingClick(priority, key, name, button)`), and override bindings take precedence over normal bindings. In the Category Button's `_onenter`: bind MOUSEWHEELUP / MOUSEWHEELDOWN to two hidden secure buttons that step the category; in `_onleave` and on hide: `ClearBindings()`. Turn the frame's own wheel handling off in that mode or each notch may step twice. OPie registers every ALT/CTRL/SHIFT variant of its wheel keys, which suggests a bare MOUSEWHEELUP override does not shadow a user's SHIFT-MOUSEWHEELUP binding (UNVERIFIED). Risk: a missed leave strands the override and kills your wheel binds until cleared.
CONFIRMED mechanism: UISRC `RAE/RestrictedFrames.lua:537-562`; WIKI https://warcraft.wiki.gg/wiki/API_SetOverrideBinding ("Override bindings take precedence over the normal SetBinding bindings"); OPIE `OPieCore.lua:296-306`.

**The exact in-game test** is check 1 in the last section.

## 4. Right-click category ring

| Claim | Tag | Source |
|---|---|---|
| A wrapped `OnClick` pre-snippet receives `self, button, down`. Returning `false` cancels the click before the button's own action; returning a string replaces `button`; a second return value, if not nil, is passed to the post-snippet, which runs after the action. | CONFIRMED | UISRC `RAE/SecureHandlers.lua:272-290` |
| So: wrap the Category Button's `OnClick`; on `RightButton`, toggle the category-ring container and return `false`. TotemTimers opens its menus this way; ShamanPower's "click to open" returns `false` the same way. | CONFIRMED | TT `TTActionBars.lua:218-233`; SP `ShamanPowerTotemSets.lua:1206-1211` |
| Category-ring buttons need no snippet: `type="attribute"` with `attribute-frame` = the header, `attribute-name` = `"state-cat"`, `attribute-value` = N sets the attribute securely on click; the header's `_onstate-cat` then swaps rings, updates the centre and hides the category ring. | CONFIRMED | UISRC `Blizzard_FrameXML/SecureTemplates.lua:566-580`; section 2. ShamanPower uses `type="attribute"` helper buttons in combat: SP `ShamanPower.lua:8323-8343` |
| Trap: if the Category Button is registered for both `AnyDown` and `AnyUp`, the wrap runs twice per click and a toggle opens on press and closes on release. Register one edge, or branch on `down`. | CONFIRMED mechanism (`down` is passed for each registered edge) | UISRC `RAE/SecureHandlers.lua:272-285`; OPIE `OPieCore.lua:127`, `623-628` shows branching on `down` |

## 5. Recast-last on left-click, and key-down versus key-up

| Claim | Tag | Source |
|---|---|---|
| Copying the spell: wrap each ring button's `OnClick` with the header; the pre-snippet reads `self:GetAttribute("spell")`, writes it to the Category Button's `spell1` via a frame ref, and stores it in an environment table keyed by category. TotemTimers does this exact child-to-parent copy in combat. | CONFIRMED | TT `TTActionBars.lua:151-170` |
| The click decision: `SecureActionButton_OnClick` acts on the down edge when `useOnKeyDown` is true and on the up edge when it is false. If the **attribute** is nil it falls back to the CVar `ActionButtonUseKeyDown`. For addon buttons `isKeyPress`/`isSecureAction` are never set, so mouse clicks and key clicks are treated alike. | CONFIRMED | UISRC `Blizzard_FrameXML/SecureTemplates.lua:792-826`; `Blizzard_FrameXML/SecureTemplates.xml:4-9` |
| Why a click can do nothing: a button registered only for `AnyUp` on a client whose CVar says key-down never sees its acting edge (and the reverse). | CONFIRMED (two authors' comments, plus the logic above) | FT `Bar.lua:14-19`; TT `CombatCDs.lua:91-93` |
| Why a click can act twice: both edges registered and a wrap that does not look at `down` (section 4). The template's own action never fires twice; only wrap logic does. | CONFIRMED | UISRC `Blizzard_FrameXML/SecureTemplates.lua:808-825` |
| Why a click can be lost: hiding the pressed button on the down edge when its action fires on the up edge. LAB guards this explicitly ("to not hide the button we're currently pressing too early"). | CONFIRMED | LAB `LibActionButton-1.0.lua:554-558` |
| Deterministic recipe used by shipping addons: set `useOnKeyDown` explicitly on every button, and register the matching edge. TotemTimers flyout buttons: `RegisterForClicks("AnyDown")` + `useOnKeyDown` true. Wiki's example: both edges + `useOnKeyDown=false`. | CONFIRMED | TT `TTActionBars.lua:101-102`; WIKI https://warcraft.wiki.gg/wiki/SecureActionButtonTemplate |
| `/click` from a macro and `type="click"` send a release only, so a target that acts on key-down ignores them; ShamanPower temporarily flips the target's `useOnKeyDown` in a wrap for that reason. Avoid chaining through `/click` or `type="click"`. | CONFIRMED (author's measured notes; `delegate:Click(button)` in source) | SP `ShamanPowerController.lua:404-432`; UISRC `Blizzard_FrameXML/SecureTemplates.lua:557-564` |
| `pressAndHoldAction` and `typerelease` exist: with `pressAndHoldAction` set the button acts on down via `type` and again on release via `typerelease`. OPie sets both to the same macro so its click acts on whichever edge it lets through. Not needed here unless a spell is a press-hold-release spell (`IsPressHoldReleaseSpell` is available to snippets). | CONFIRMED | UISRC `Blizzard_FrameXML/SecureTemplates.lua:724`, `787-790`, `809-812`; OPIE `OPieCore.lua:566-572`; UISRC `RAE/RestrictedEnvironment.lua:156` |

**Semantic limit.** The copy happens when the ring button is clicked, not when the cast succeeds. Secure code cannot see cast results, and insecure code that can (`UNIT_SPELLCAST_SUCCEEDED`) cannot write attributes in combat. So "last spell" means "last spell clicked from this category", including clicks that failed for mana, range or cooldown. UNVERIFIED that no secure signal exists; I found none in `RestrictedEnvironment.lua:24-93`, `139-159`.

## 6. Hold-and-release wheel at the cursor

| Claim | Tag | Source |
|---|---|---|
| **A snippet can position a frame at the cursor in combat.** `handle:SetPoint(point, "$cursor", x, y)` adds the cursor position (divided by the frame's effective scale) to the offsets and anchors to the screen. | CONFIRMED | UISRC `RAE/RestrictedFrames.lua:446-498` (the `$cursor` branch is `483-489`) |
| OPie does it: its ring data stores `"$cursor"` or `"$screen"` and the open snippet calls `owner:SetPoint('CENTER', ring.ofs, ...)`. | CONFIRMED in OPie 7.5 | OPIE `OPieCore.lua:433-434`, `873` |
| `handle:GetMousePosition()` returns the cursor as fractions (0..1) of the frame's rect, or nil if the cursor is outside it. | CONFIRMED | UISRC `RAE/RestrictedFrames.lua:307-322` |
| Selecting by angle: OPie makes its secure frame 32768 units square so the cursor is always inside, subtracts 0.5, and picks the slice with `atan2`, with a dead zone near the centre. `math.atan2`, `floor`, `cos`, `sin` are available to snippets. | CONFIRMED | OPIE `OPieCore.lua:125`, `514-521`; UISRC `RAE/RestrictedEnvironment.lua:24-77` |
| Selecting by button: non-recursive `IsUnderMouse()` on each ring button also works (rect test, section 1) but only hits when the cursor is exactly on an icon. | CONFIRMED mechanism | UISRC `RAE/RestrictedFrames.lua:324-342`, `360-369` |
| A binding of the form `CLICK ButtonName:button` (from Bindings.xml, `SetBindingClick` or `SetOverrideBindingClick`) clicks the button securely; registered for both edges the button receives the press and the release with `down` true then false. | CONFIRMED | WIKI https://warcraft.wiki.gg/wiki/Creating_key_bindings , https://warcraft.wiki.gg/wiki/API_SetBindingClick ; TT `GamePad/GamePad.lua:445` ("the binding sends the press and the release"); SP `ShamanPowerControllerPad.lua:226` |
| Setting the spell before the action fires: in the wrapped `OnClick` pre-snippet for the release, `self:SetAttribute("type","spell")` and `self:SetAttribute("spell", id)`, then fall through; the template reads the attributes after the pre-snippet returns. The button has `useOnKeyDown=false` so only the release acts. | CONFIRMED | UISRC `RAE/SecureHandlers.lua:272-285`; TT `GamePad/GamePadWheel.lua:276-352` (sets at `345-351`), `810` |
| Alternative with no attribute write: the pre-snippet returns a virtual button name (for example `"c2s5"`), and the key button carries one `spell-c2s5` attribute per slot staged out of combat; the template resolves `spell` with that suffix. | CONFIRMED mechanism | UISRC `RAE/SecureHandlers.lua:276-282`; `Blizzard_FrameXML/SecureTemplates.lua:101-138` |

### What transfers from TotemTimers' gamepad wheel to a mouse

Read: TT `GamePad/GamePadWheel.lua` (whole file).

Transfers directly:
- The shape: one secure action button bound to the key, `OnClick` wrapped with a header; press opens, release selects, sets `type`/`spell` on itself and lets the template cast; `return false` cancels (`276-352`).
- `useOnKeyDown=false` on that button so the release is the acting edge (`17`, `810`).
- State as environment globals shared by all the wraps (`holdSlot`, `wheelOpen`; `32-33`, `250-274`).
- The ring's own buttons are the data store: the release reads the chosen menu button's spell attribute through a frame ref (`331-333`). No separate spell table to keep in step.
- Segment maths in the snippet with `math.atan2` (`77-88`).
- Display through `CallMethod` to an unprotected frame, "also in combat" (`266`, `354`, `520-565`).
- Handling a release that has no matching press (`291-297`), and temporary override bindings set from the snippet while the wheel is open, cleared on close (`316-318`, `206`). For a mouse wheel the useful one is ESCAPE to close, as OPie does (OPIE `OPieCore.lua:389`).

Does not transfer, or is not needed:
- The hold clock. TotemTimers counts ticks of the secure state driver through a unit-watched frame and changes the global state-driver interval (`24-33`, `189-197`, `250-253`), because the same key taps to cast and holds to open. A dedicated wheel key opens on press and needs no clock. If one key should do both, open at once and treat "released inside the dead zone" as "recast last": no clock, at the price of the wheel flashing on a tap (hide the flash by fading alpha insecurely).
- Stick reading and arming (`GetGamePadState`, `53-72`). The mouse equivalent is `GetMousePosition()` plus a dead zone.
- Stick blocking after close (`708-741`).
- Its wheel is display-only and unclickable. A mouse wheel should be the real ring buttons, moved to the cursor, so clicking a button while holding also works.

Unknowns for the mouse version (all in the checks): whether the key-up still arrives if a modifier in the binding is released first or the game loses focus; whether a held key auto-repeats the down click; `$cursor` accuracy at non-default UI scale.

## 7. Per-category keybinds in combat

| Claim | Tag | Source |
|---|---|---|
| One hidden `SecureActionButtonTemplate` button per category with `type="attribute"` targeting the header's `state-cat`. Bind keys to `CLICK ShamsterCatN:LeftButton`. No snippet is needed on these buttons. | CONFIRMED mechanism | UISRC `Blizzard_FrameXML/SecureTemplates.lua:566-580`; WIKI https://warcraft.wiki.gg/wiki/Creating_key_bindings ("Perform a :Click() on an existing Button widget, securely") |
| Two ways to bind: (1) Bindings.xml entries whose `name` is the command itself (`CLICK ShamsterCat1:LeftButton`), shown in the Key Bindings UI with no binding code; (2) dummy Bindings.xml entries plus `SetOverrideBindingClick(owner, false, key, buttonName)` re-applied out of combat when bindings change, which is what TotemTimers and ShamanPower do. | CONFIRMED | WIKI https://warcraft.wiki.gg/wiki/Creating_key_bindings ; TT `Bindings.xml:1-12`, `Bindings.lua:62-156`; SP `Bindings.xml:1-13` |
| Binding targets need no size or visibility: TotemTimers' and OPie's proxies are created without size or anchors; ShamanPower notes "hidden buttons still answer /click, measured". | CONFIRMED that shipping code relies on it; not tested | TT `GamePad/GamePadWheel.lua:786-796`; OPIE `OPieCore.lua:121`, `147-148`; SP `ShamanPower.lua:8329-8330` |
| Give them `RegisterForClicks("AnyDown")` and `useOnKeyDown=true` so the key acts on press whatever the CVar says. | CONFIRMED logic | section 5 |

## 8. Other things in the secure environment that bite

| Item | Tag | Source |
|---|---|---|
| **No clock.** No `GetTime`, `time`, `date`, timers or `OnUpdate` in snippets. No hover delay, no double-tap timing, no debounce. `random` is available. | CONFIRMED | UISRC `RAE/RestrictedEnvironment.lua:24-93`, `139-159` |
| **Tables across snippets:** the earlier note "no tables across snippets unless stored on the frame" is wrong; see section 0. The real limits: one environment per header, `newtable()` only, and attributes hold only scalars and frame handles. | CONFIRMED | section 0 |
| **Forbidden text** in snippets: `function`, `{`, `}`. An attribute called `menu-function` or a comment containing "function" breaks the snippet. | CONFIRMED | UISRC `RAE/RestrictedExecution.lua:58-66` |
| **Wrappable scripts** are only OnClick, OnDoubleClick, PreClick, PostClick, OnEnter, OnLeave, OnShow, OnHide, OnDragStart, OnReceiveDrag, OnMouseWheel, OnAttributeChanged. No OnMouseDown/Up, OnUpdate, OnKeyDown, OnEvent. | CONFIRMED | UISRC `RAE/SecureHandlers.lua:396-414` |
| **Headers and frame refs must be explicitly protected.** A ref to an unprotected frame yields a handle that is unusable in combat. | CONFIRMED | UISRC `RAE/SecureHandlers.lua:496-499`, `624-627`; `RAE/RestrictedInfrastructure.lua:94-104` |
| **Attribute naming.** The template looks up `prefix..name..suffix` with `*` wildcards (`spell`, `*spell1`, `shift-spell2`); a named click button uses suffix `-name`; `""` means "explicitly nothing". A custom `type` whose `_<type>` attribute is a string is run as a snippet. | CONFIRMED | UISRC `Blizzard_FrameXML/SecureTemplates.lua:6-29`, `101-138`, `730-757` |
| **Mixing templates.** Each handler template sets `OnLoad`; with several inherited the last wins. Call `EnableMouseWheel(true)` yourself and use the global `SecureHandlerWrapScript` / `SecureHandlerSetFrameRef` / `SecureHandlerExecute` rather than the per-frame methods `OnLoad` installs. OPie does the explicit enable. | CONFIRMED that OPie does it; the "last OnLoad wins" rule is UNVERIFIED (memory) | OPIE `OPieCore.lua:119-128`; UISRC `RAE/SecureHandlers.lua:602-725` |
| **Macrotext:** limit 255 characters, and a macro "cannot /click buttons that would execute other macros"; ShamanPower measured the same. `type="spell"` with ids avoids all of it. | CONFIRMED (wiki; author's notes) | WIKI https://warcraft.wiki.gg/wiki/SecureActionButtonTemplate ; SP `ShamanPower.lua:8335-8343` |
| **Spell ranks exist on Forever** (OPie 8.10.3 notes: a lower-rank slice "is now set to use that rank ... on Classic WoW and Forever"). Casting by id casts that rank; by name the game picks. Which to store is a separate question. | CONFIRMED (release notes) | https://www.townlong-yak.com/addons/opie/release/8.10 |
| **Forbidden frames are contagious.** If a snippet or frame ref touches a frame with access constraints or forbidden aspects, Blizzard marks the frames involved, including yours, forbidden, and snippets on them stop. Never reference Blizzard frames from Shamster's snippets. (TotemTimers refs `SecureStateDriverManager`; do not copy that.) | CONFIRMED | UISRC `RAE/SecureHandlers.lua:475-487`, `566-578`; `RAE/RestrictedFrames.lua:87-99`; `RAE/RestrictedExecution.lua:397-404`, `444-449` |
| **Anchoring restrictions (Midnight-era).** `GetRect`/`GetPoint` on a handle return nil for an anchoring-restricted frame, and `IsUnderMouse`/`GetMousePosition` depend on the rect. Anchor Shamster's secure frames only to UIParent or to each other. | CONFIRMED code; which frames are restricted is UNVERIFIED | UISRC `RAE/RestrictedFrames.lua:136-143`, `307-322`, `375-379` |
| **Protection spreads** to parents and anchor targets of protected frames. Hang insecure decoration off secure frames, never the reverse. | CONFIRMED | WIKI https://warcraft.wiki.gg/wiki/Secure_Execution_and_Tainting |
| **Secret values** cannot be stored in restricted tables. Cooldown display in combat should pass duration objects straight to widgets, as TotemTimers does. | CONFIRMED | UISRC `RAE/RestrictedInfrastructure.lua:197-199`; TT `TTActionBars.lua:134-139` |
| **Masque.** TotemTimers adds its secure flyout buttons and timer buttons to a Masque group at init and ships that on Forever; Masque touches textures, not attributes. Add buttons at creation, out of combat. | CONFIRMED that it ships; in-combat reskin UNVERIFIED | TT `Masque.lua:103-128`, `TotemTimers.toc` (`OptionalDeps: Masque`) |
| **Did Midnight restrict secure handlers or casting from addon buttons?** Not that I can find. The wiki's 12.0.0 summary says Blizzard "avoided outright restricting many APIs and moving frames into the secure environment" in favour of secret values. Forever's `SecureTemplates.lua` still has every action type; TotemTimers, ShamanPower, ForeverTotems, LAB and OPie all cast from addon buttons on 1.60.1. New since Midnight: forbidden-aspect checks (above), and `SecureActionButtonTemplate`'s note that addons cannot set `isKeyPress`/`isSecureAction`. | CONFIRMED for the cited sources; absence of a restriction is UNVERIFIED | WIKI https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes ; UISRC `Blizzard_FrameXML/SecureTemplates.lua:260-663`; `Blizzard_FrameXML/SecureTemplates.xml:4-9` |
| **Wheel bursts.** High-resolution wheels and trackpads can deliver many events per gesture, each one a category step, and there is no clock to debounce. OPie accumulates deltas in a counter ("bucket") before stepping. | CONFIRMED that OPie does this; the hardware behaviour is UNVERIFIED | OPIE `OPieCore.lua:588-590` |
| **Build everything at load.** Frames, attributes, wraps and refs cannot be created in combat; changes made in combat must queue until `PLAYER_REGEN_ENABLED`. Whether a `/reload` during combat lets setup run before lockdown starts is UNVERIFIED (memory says yes). | UNVERIFIED | - |

## Recommended architecture

One header owns all state. One ring of real cast buttons per category. Closing is geometric, not event-driven. Every click edge is explicit.

```
UIParent
|- ShamsterCore            Frame, SecureHandlerStateTemplate        THE header: environment (CAT, NCATS, LAST),
|                                                                    attribute state-cat, all frame refs, all wraps
|- ShamsterCategoryButton  Button, SecureActionButtonTemplate       always shown; AnyDown; useOnKeyDown=true;
|                                                                    type1=spell, spell1=<last>; wheel enabled
|- ShamsterWheel (W)       Frame, SecureFrameTemplate, hidden       not mouse-enabled; size = ring bounding square
|   |- Ring1 .. RingN      Frame, SecureFrameTemplate               one per category; only the active one shown
|       |- Ring<c>B<i>     Button, SecureActionButtonTemplate       type=spell, spell=<id>; AnyDown; useOnKeyDown=true
|- ShamsterCatRing (W2)    Frame, SecureFrameTemplate, hidden
|   |- Pick1 .. PickN      Button, SecureActionButtonTemplate       type=attribute -> Core state-cat = c
|- ShamsterCat1 .. N       Button, no size, SecureActionButtonTemplate   keybind targets; type=attribute -> state-cat = c
|- ShamsterWheelKey        Button, no size, SecureActionButtonTemplate   AnyDown+AnyUp; useOnKeyDown=false
```

| Input | Handler (all wrapped with ShamsterCore as header) | Effect |
|---|---|---|
| Cursor enters Category Button | `OnEnter` wrap | Anchor W on the button, show it, `RegisterAutoHide` |
| Cursor leaves Category Button | `OnLeave` wrap | If `W:IsUnderMouse()` is false, hide W now (covers the "never seen inside" trap) |
| Cursor leaves the ring area | Blizzard hover driver | Hides W after the grace time |
| Wheel over Category Button | `OnMouseWheel` wrap | Set `state-cat` to next/previous |
| Right-click Category Button | `OnClick` wrap | Toggle W2, hide W, `return false` |
| Left-click Category Button | template | Casts `spell1` |
| Click ring button | `OnClick` wrap, then template | Copy spell to Category Button and `LAST[CAT]`; template casts; post-snippet may close W |
| Click category-ring button, or category key | template (`type=attribute`) | Sets `state-cat` |
| `state-cat` changes | Core `_onstate-cat` | Show Ring N only; set Category Button `spell1` from `LAST`; hide W2; `CallMethod` to repaint and save |
| Wheel key down | `OnClick` wrap, `down` | Anchor W to `$cursor`, show, register; `return false` |
| Wheel key up | `OnClick` wrap, not `down` | Angle -> slot -> read that ring button's spell -> set on self -> template casts; hide W |

Pseudo-snippets (sketches, not an implementation; note they avoid the forbidden text):

```lua
-- staged out of combat with SecureHandlerExecute(Core, ...):
--   NCATS = 3   CAT = 1   LAST = newtable()   COUNT = newtable(5, 8, 4)
-- plus frame refs: centre, wheel, catring, ring1..ringN, c<c>b<i>

-- Core "_onstate-cat"   (self, stateid, newstate)
CAT = tonumber(newstate) or 1
for c = 1, NCATS do
  local r = self:GetFrameRef("ring" .. c)
  if c == CAT then r:Show() else r:Hide() end
end
self:GetFrameRef("centre"):SetAttribute("spell1", LAST[CAT])
self:GetFrameRef("catring"):Hide()
self:CallMethod("OnCategoryChanged", CAT)        -- insecure: icon, saved variables

-- Category Button OnEnter wrap   (self)
local W = owner:GetFrameRef("wheel")
if owner:GetFrameRef("catring"):IsShown() then return end
W:ClearAllPoints()  W:SetPoint("CENTER", self, "CENTER", 0, 0)
W:Show()  W:RegisterAutoHide(0.25)

-- Category Button OnMouseWheel wrap   (self, offset)
local c = CAT - offset
if c < 1 then c = NCATS elseif c > NCATS then c = 1 end
owner:SetAttribute("state-cat", c)

-- ring button OnClick wrap, pre   (self, button, down)
local s = self:GetAttribute("spell")
LAST[CAT] = s
owner:GetFrameRef("centre"):SetAttribute("spell1", s)
return nil, "cast"                               -- non-nil message makes the post-snippet run

-- ShamsterWheelKey OnClick wrap, pre   (self, button, down)
local W = owner:GetFrameRef("wheel")
if down then
  W:ClearAllPoints()  W:SetPoint("CENTER", "$cursor", 0, 0)
  W:Show()  W:RegisterAutoHide(0.5)
  return false
end
local x, y = W:GetMousePosition()                -- nil when outside W: treat as cancel
W:Hide()
if not x then return false end
x, y = x - 0.5, y - 0.5
if x * x + y * y < 0.01 then return false end    -- dead zone; or recast LAST[CAT] here
local n = COUNT[CAT]
local seg = 2 * math.pi / n
local i = math.floor(((math.atan2(x, y) + seg / 2) % (2 * math.pi)) / seg) + 1
local b = owner:GetFrameRef("c" .. CAT .. "b" .. i)
local s = b and b:GetAttribute("spell")
if not s then return false end
self:SetAttribute("type", "spell")  self:SetAttribute("spell", s)
LAST[CAT] = s
owner:GetFrameRef("centre"):SetAttribute("spell1", s)
```

Design notes:
- Insecure code never decides anything in combat. It only repaints (through `CallMethod` or an `OnAttributeChanged` hook) and mirrors `CAT` and `LAST` into saved variables, then re-stages them out of combat at login.
- Icons for the 96 ring buttons are set once at build time. Only the Category Button's icon changes in combat. Cache textures by spell id out of combat so the repaint needs no API call.
- The prototype should include ShamanPower-style probing that a trivial snippet runs, and print from inside snippets (`print` is available: UISRC `RAE/RestrictedEnvironment.lua:237-239`).
- If check 1 fails, swap the wheel wrap for the override-binding fallback in section 3; nothing else changes.
- If check 2 fails, fall back to pattern A with ShamanPower's explicit child loop and padded hit rects.

## In-game checks for the prototype, most uncertain first

Do each out of combat first, then in combat on a target dummy.

1. **Wheel versus your keybinds.** Build a 64-pixel `SecureActionButtonTemplate` button with a wrapped `OnMouseWheel` whose snippet is `print("wheel", offset)`. With your own MOUSEWHEELUP / MOUSEWHEELDOWN binds in place: (a) scroll over it: "wheel 1 / -1" prints and your bound actions do **not** fire; (b) scroll just beside it: binds fire, nothing prints; (c) repeat (a) holding SHIFT, CTRL, ALT, especially any modifier you have a wheel bind on; (d) repeat (a) in combat; (e) hold the right mouse button (mouselook) with the cursor parked over the button and scroll: note which side gets it; (f) with the ring open, scroll over a ring button and over the gap: binds should fire. If (a) leaks, test the override-binding fallback the same way.
2. **Auto-hide close.** Hover the button: ring opens. Move across the gap onto a ring button: stays open. Leave slowly, leave fast, leave diagonally through a corner: closes after the grace time each time. Flick across the button at speed several times: ring never stays stuck open. Re-enter during the grace time: stays open. All again in combat.
3. **After a ring cast.** Click a ring button: spell casts once; note whether the ring stays open or closes as designed, whether hovering still works afterwards without moving off and on (ShamanPower's "OnLeave fires on click-cast" claim), and that the Category Button now recasts that spell.
4. **Click edges.** With CVar `ActionButtonUseKeyDown` at 1 and then 0: ring button click casts exactly once; Category Button left-click casts exactly once; right-click opens the category ring and it stays open (does not open-then-close).
5. **Cursor wheel.** Bind a plain key to `CLICK ShamsterWheelKey:LeftButton`. Press: ring appears centred on the cursor (check at UI scale other than 1 and with the button's scale changed). Hold: no repeated opens. Move and release: the spell in that direction casts once. Release in the centre: nothing casts. Then: bind SHIFT+key and release SHIFT first; alt-tab while holding; press again while open. Confirm the ring always ends up closed. In combat.
6. **Category switch chain.** In combat: category key, category-ring pick and wheel each change the ring's spells, the Category Button's icon and its recast spell. Switch away and back: each category remembers its own last spell. Confirm keys work with the category ring hidden.
7. **No taint.** Run all of the above with Lua errors shown and watch for `ADDON_ACTION_BLOCKED` / "interface action failed because of an addon", particularly on the first icon repaint in combat and after a category switch.
8. **Snippets run at all** on your client build: the probe prints once at login.
9. **Wheel bursts.** With your mouse (and a trackpad if you use one) check one notch is one category step.
10. **Reload in combat.** `/reload` on a dummy mid-fight: does the wheel come back working or inert until combat ends?
11. **Masque** (if supported): skin applied to ring buttons, switch skins out of combat, then cast in combat.
12. Optional: `/dump ShamsterCategoryButton:CanPropagateMouseMotion()` to learn what `propagateMouseInputMask` allows, only if pattern B is ever wanted. And confirm the recursive `IsUnderMouse(true)` bug with a three-child test, for the record.

## Corrections to the earlier notes (section 4.2 of the prior report)

- "No tables across snippets unless stored on the frame": wrong. Globals persist per header (section 0).
- The TotemTimers hover pattern was listed as proven; its `IsUnderMouse(true)` call hits a loop that stops at the first child on this client (section 1). Do not copy it.
- "SetAttribute from addon code is blocked in combat" was UNVERIFIED; the wiki states it (section 0).
- The mouse radial was called "design inference" with no reference implementation. There is one: OPie anchors to `$cursor` from a snippet and lists 1.60.1 as supported. `$cursor` is in Forever's `RestrictedFrames.lua`.
- All ten handler templates do exist (re-read: UISRC `RAE/SecureHandlerTemplates.xml:6-105`).

## Not confirmed

- That a wheel-handling frame suppresses wheel bindings: strongly indicated, never stated outright (section 3).
- The meaning of `propagateMouseInputMask="Clicks"` on `SecureFrameTemplate`.
- OPie 8.10.5a's actual source (gated download); technique claims are from 7.5.
- Whether `OnLeave`-after-click and the beta snippet failure behave today as ShamanPower's comments describe.
- Anything about Dominos; Bartender4 only via LibActionButton.
