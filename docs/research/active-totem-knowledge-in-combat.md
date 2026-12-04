# What can an addon know about Active Totems in combat? (WoW Forever 1.60.1)

Research date: 2026-12-04. Client build read: `1.60.1.71139` (Blizzard UI source, `forever` branch, `version.txt`).

Tags used on every claim:

- **CONFIRMED (docs)**: read in Blizzard's generated API documentation on the `forever` branch, or in the raw wikitext of a Warcraft Wiki page (fetched with `?action=raw`, so not a model summary).
- **CONFIRMED (addon source)**: read in the source of a shipping Forever addon. This proves the author relies on it, and where the author wrote "measured" that they tested it. It does not mean I saw it run.
- **UNVERIFIED**: inferred, or the sources disagree, or only a running client can settle it. Each has a test in the last section.

Nothing here was run in a game client.

## Answer

In combat the game hides *what* is in a totem slot and *how long it has left* from addon Lua, but it still lets the engine draw both, and it still tells the addon *when a slot changes* and *what the player cast*. That is enough for all five displays.

| Display | Possible in combat? | How exact | Primitive |
|---|---|---|---|
| (a) Numeric countdown text | Yes | Exact when the engine draws it from the slot's duration object; the addon never sees the number. Estimated (cast time + learned length) when drawn from a shadow model. | `GetTotemDuration(slot)` into a `DurationTextBinding`, or a Cooldown frame's own countdown numbers |
| (b) Clock-sweep | Yes | Exact, same source | `Cooldown:SetCooldownFromDurationObject(GetTotemDuration(slot))`. **Not** `Cooldown:SetCooldown(secretStart, secretDuration)`: addons lost that in 12.0.1 |
| (c) Scanline / moving fill | Yes | Exact for a fill whose edge moves across the icon. A separate thin line riding that edge is expected to work but needs an in-game check. Free-form scanline art is possible only from estimated numbers. | Vertical `StatusBar:SetTimerDuration(durationObject)` clipped to the icon |
| (d) Grey an unavailable spell | Yes | Exact yes/no for "not enough mana", "on cooldown" and "not learned". No magnitudes (mana itself is secret). | `C_Spell.IsSpellUsable` (not secret-flagged), `C_Spell.GetSpellCooldown().isActive / .isOnGCD` (never secret), `C_SpellBook.IsSpellKnown` |
| (e) Flash / glow on expiry or ready | Yes | "Expiring soon" glow: exact (engine evaluates a curve on the secret time left). Moment a totem goes: exact (`PLAYER_TOTEM_UPDATE`). *Why* it went (expired, killed, replaced, recalled): inferred, usually right. "Spell ready": exact. | Curve to `SetAlpha`; `PLAYER_TOTEM_UPDATE`; `OnCooldownDone` on a Cooldown frame used as a sensor |

**Recommended strategy: a blend.** Draw every timer through one path that takes a duration object, fed from the game (`GetTotemDuration(slot)`) so time is exact. Keep a small shadow model, fed by the player's own `UNIT_SPELLCAST_SUCCEEDED` and by `PLAYER_TOTEM_UPDATE`, only for the things Lua must *know*: which totem is in each element, and why one ended. Re-sync the model from `GetTotemInfo` whenever it is readable.

**Correction to the earlier notes (section 4.1 of the prior report):** `Cooldown:SetCooldown` does *not* accept secret values from addons on this client, and `StatusBar:SetTimerDuration` takes a duration object, not numbers. See section 2.

**Main things only a game client can settle:** whether the engine pipeline from `GetTotemDuration` renders as expected in combat (one shipping addon is built on it); whether a Call spell fires one cast event or five; whether totem data is readable out of combat inside an instance; whether `duration:IsZero()` is readable in combat.

---

## Sources and where the copies are

Blizzard UI source, `forever` branch (https://github.com/Gethe/wow-ui-source/tree/forever). Files I downloaded today are in
`<research-downloads>/dl-timers/uisrc/`
(named `Blizzard_APIDocumentationGenerated_<File>.lua`). Below I cite them as **[doc: File.lua:line]**; the upstream URL is
`https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/<File>.lua`.

Warcraft Wiki raw wikitext is in `.../scratchpad/dl-timers/wiki/`. Cited by URL.

Client symbol lists (events, globals, CVars) for 1.60.1 from https://github.com/Ketho/BlizzardInterfaceResources/tree/1.60.1/Resources are in `.../scratchpad/dl-timers/ketho/`.

Addon clones (read only, nothing executed), under `.../scratchpad/dl/`:

- ShamanPower 3.0.9.21, commit `34d1ae0` (2026-11-29), All Rights Reserved: `shamanpower/repo` (https://github.com/taubut/ShamanPower)
- TotemTimers Forever, commit `882493d` (2026-12-03), All Rights Reserved: `totemtimers/repo` (https://github.com/Xianghar/TotemTimers)
- Forever Totems 1.0.6, commit `4a499e4` (2026-11-27), MIT: `forevertotems/repo` (https://github.com/bverger/ForeverTotems)

How to read the doc flags (CONFIRMED (docs), https://warcraft.wiki.gg/wiki/Secret_Values):

- `SecretArguments = "AllowedWhenTainted"`: addon code may pass secret values to this function.
- `SecretArguments = "AllowedWhenUntainted"`: only Blizzard code may pass secrets; addon code passing a secret gets a Lua error.
- `SecretWhen... = true` on a function or event: its returns or payload are secret while that predicate holds, except fields marked `NeverSecret`.
- Addon code cannot compare, boolean-test, do arithmetic on, index with, or take the length of a secret. It can store it, pass it on, and `string.format` / concatenate it.

---

## 1. `GetTotemInfo`, its siblings and the totem events, per state

### 1.1 The API surface

| Claim | Status | Source |
|---|---|---|
| Totem functions on Forever: `GetTotemInfo`, `GetTotemTimeLeft`, `GetTotemDuration`, `GetNumTotemSlots`, `GetTotemCannotDismiss`, `DestroyTotem`, `TargetTotem`. All exist in the 1.60.1 global list. | CONFIRMED (docs) | [doc: TotemDocumentation.lua:9-107]; `dl-timers/ketho/1.60.1_GlobalAPI.lua` lines 5181, 5702, 5933-5936, 6630 |
| `GetTotemInfo(slot)` returns `haveTotem, totemName, startTime, duration, icon, modRate, spellID`. Slot 1 Fire, 2 Earth, 3 Water, 4 Air. | CONFIRMED (docs) | [doc: TotemDocumentation.lua:59-80]; https://warcraft.wiki.gg/wiki/API_GetTotemInfo |
| `GetTotemInfo` is flagged `SecretWhenTotemSlotSecret` at function level and **no return is marked `NeverSecret`**. So all seven returns, including `haveTotem`, `icon` and `spellID`, are secret while the predicate holds. It is also `MayReturnNothing`. | CONFIRMED (docs) | [doc: TotemDocumentation.lua:59-80] |
| `GetTotemTimeLeft(slot)` is flagged the same way. | CONFIRMED (docs) | [doc: TotemDocumentation.lua:82-96]; https://warcraft.wiki.gg/wiki/API_GetTotemTimeLeft |
| `GetTotemDuration(slot)` returns a `LuaDurationObject` and carries **no** secret flag. It was added in 12.0.1 for exactly this purpose. | CONFIRMED (docs) | [doc: TotemDocumentation.lua:44-57]; https://warcraft.wiki.gg/wiki/Patch_12.0.1/API_changes/notes ("Added a new GetTotemDuration(slot) API that returns a duration object.") |
| The predicate: "Guarded APIs and events produce secret values when combat, encounter, challenge mode, or PvP match addon restrictions are in effect. Individual totem spell auras may be flagged as never or always secret, which takes priority over restrictions." | CONFIRMED (docs) | [doc: SecretPredicatesDocumentation.lua:110-113]; https://warcraft.wiki.gg/wiki/Secret_Values |
| Helpers to ask before reading: `C_Secrets.ShouldTotemSlotBeSecret(slot)`, `C_Secrets.ShouldTotemSpellBeSecret(spellID)`. Restriction state: `C_RestrictedActions.IsAddOnRestrictionActive(type)` with types Combat 0, Encounter 1, ChallengeMode 2, PvPMatch 3, Map 4, Chat 5. | CONFIRMED (docs) | [doc: SecretPredicateAPIDocumentation.lua:188-217]; [doc: RestrictedActionsConstantsDocumentation.lua]; [doc: RestrictedActionsDocumentation.lua] |
| `ADDON_RESTRICTION_STATE_CHANGED(type, state)` "will always be fired before a restriction becomes active, or after it is deactivated". State `Activating` (1) is the last moment everything is still readable. | CONFIRMED (docs) | [doc: RestrictedActionsDocumentation.lua], [doc: RestrictedActionsConstantsDocumentation.lua] |
| Which individual Forever totem spells, if any, are flagged never-secret or always-secret. | UNVERIFIED | Test T9 |

### 1.2 Events

| Claim | Status | Source |
|---|---|---|
| `PLAYER_TOTEM_UPDATE` is the only event with "TOTEM" in its name on 1.60.1. | CONFIRMED (docs) | `dl-timers/ketho/1.60.1_Events.lua` line 1768 (only match) |
| Payload is `totemSlot` (`luaIndex`). The event has **no** secret predicate, so the slot number is readable in every state. | CONFIRMED (docs) | [doc: SpellBookDocumentation.lua:870-879] |
| It "fires whenever a totem is dropped (cast) or destroyed (either recalled or killed)". | CONFIRMED (docs) | https://warcraft.wiki.gg/wiki/PLAYER_TOTEM_UPDATE |
| Both ShamanPower and TotemTimers read the slot number in combat and act on it. | CONFIRMED (addon source) | `shamanpower/repo/ShamanPower.lua:2633` (`ShadowTotemSlotUpdate`); `totemtimers/repo/SetupTimers.lua:513-524` |
| The event also fires when a totem simply runs out, about 0.3 s after its timer reaches zero (author's measurement, Stoneclaw, 2026-09-27). | CONFIRMED (addon source), not re-measured | `shamanpower/repo/ShamanPower.lua:2745-2748` |
| `UNIT_SPELLCAST_SUCCEEDED(unitTarget, castGUID, spellID, castBarID)` carries predicate `SecretWhenUnitSpellCastRestricted`: secret "if the unit being queried for cast information is not the player or their pet. Individual spells may be flagged as never or always secret". So the player's own `spellID` is readable in combat. | CONFIRMED (docs) | [doc: UnitDocumentation.lua:4845-4857]; [doc: SecretPredicatesDocumentation.lua:115-118]; https://warcraft.wiki.gg/wiki/UNIT_SPELLCAST_SUCCEEDED |
| All three addons build on that. ShamanPower: own casts are "never secret, even in combat". TotemTimers: "UNIT_SPELLCAST_SUCCEEDED spell IDs of the player are not secret". | CONFIRMED (addon source) | `shamanpower/repo/ShamanPower.lua:19859`; `totemtimers/repo/SetupTimers.lua:455-456`; `forevertotems/repo/Core.lua:658-667` |
| `UNIT_DIED(unitGUID)` exists as a frame event (12.0.0), secret when the unit's identity is restricted (unit "isn't player-controlled or in the party/raid"). Whether it fires for the shaman's own totem with a readable GUID is unknown; no addon I read uses it for totems. | Event CONFIRMED (docs); totem use UNVERIFIED | [doc: UnitDocumentation.lua:4224-4233]; https://warcraft.wiki.gg/wiki/UNIT_DIED ; Test T5 |
| The combat log is closed to addons: registering `COMBAT_LOG_EVENT(_UNFILTERED)` errors (wiki) / raises the forbidden-action popup (ShamanPower's measurement). | CONFIRMED (docs) + CONFIRMED (addon source) | https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes ; `shamanpower/repo/SPCompat.lua:2814-2818` |
| `UPDATE_MULTI_CAST_ACTIONBAR` exists (preset bar changed). | CONFIRMED (docs) | `dl-timers/ketho/1.60.1_Events.lua` line 36 |

### 1.3 What you get in each state

| State | Restrictions active | `GetTotemInfo`, `GetTotemTimeLeft` | `GetTotemDuration` | `PLAYER_TOTEM_UPDATE` slot, own `UNIT_SPELLCAST_SUCCEEDED` spellID |
|---|---|---|---|---|
| Out of combat, open world | none | Plain values. CONFIRMED (docs) by the predicate; CONFIRMED (addon source): all three addons read and learn from them here | Duration object without secrets (inferred) | Plain |
| In combat, open world | Combat | All returns secret. CONFIRMED (docs); CONFIRMED (addon source): `totemtimers/repo/SetupTimers.lua:455`, `shamanpower/repo/ShamanPower.lua:2233-2235`, `forevertotems/repo/README.md:48` | Object holding secrets; usable by widgets (section 2) | Plain. CONFIRMED (docs) |
| Boss encounter | Encounter (and usually Combat) | Secret for the whole encounter, including moments when the player is out of combat (dead, reset pending). CONFIRMED (docs) by predicate text; behaviour at the edges UNVERIFIED | same | Plain. CONFIRMED (docs) |
| Inside a dungeon or raid, out of combat, no encounter | Map (and Chat) | **Readable according to the predicate**, which lists combat, encounter, challenge mode and PvP match but not map. Forever Totems' code comment says dungeons hide it. Docs versus one author's comment: UNVERIFIED, Test T1 | same as out of combat (inferred) | Plain |
| PvP match (battleground) | PvPMatch | Secret for the whole match. CONFIRMED (docs) by predicate | Object holding secrets | Plain |

Other things that change in instances and matter to a totem addon: player position (`UnitPosition`) is unavailable, so "am I in range of my totem" by distance works only in the open world (CONFIRMED (addon source): `shamanpower/repo/ShamanPower.lua:2447-2456`, "measured"); addon messages are locked during encounters.

Blizzard's own totem frame (`Blizzard_UnitFrame/Mainline/TotemFrame.lua`, loaded on Forever per `Blizzard_UnitFrame.toc` lines 58-59) still calls `GetTotemInfo` and `GetTotemTimeLeft` and branches on the results. It can, because it is untainted. An addon cannot copy that code. CONFIRMED (docs/source): `dl-timers/uisrc/Blizzard_UnitFrame_Mainline_TotemFrame.lua`, `dl-timers/uisrc/UnitFrame.toc`.

---

## 2. Which widgets take secret data, and what they can draw

### 2.1 The one that changed: Cooldown frames

| Claim | Status | Source |
|---|---|---|
| `Cooldown:SetCooldown`, `SetCooldownDuration`, `SetCooldownFromExpirationTime`, `SetCooldownUNIX` are `SecretArguments = "AllowedWhenUntainted"`. Addon code passing a secret start or duration errors. | CONFIRMED (docs) | [doc: FrameAPICooldownDocumentation.lua:281-340] |
| Blizzard's note (2026-03-21, 12.0.1): "Removed the ability for tainted code to configure cooldown frames with secret values via SetCooldown, SetCooldownFromExpirationTime, SetCooldownDuration, and SetCooldownUNIX. This does not impact SetCooldownFromDurationObject which, going forward, is the only way to configure a cooldown frame with secret values." | CONFIRMED (docs) | https://warcraft.wiki.gg/wiki/Patch_12.0.1/API_changes/notes |
| `Cooldown:SetCooldownFromDurationObject(duration [, clearIfZero = true])` exists on Forever. | CONFIRMED (docs) | [doc: FrameAPICooldownDocumentation.lua:308-321]; https://warcraft.wiki.gg/wiki/API_Cooldown_SetCooldownFromDurationObject |
| `SetCooldown` with plain numbers (for example from a shadow model) still works. Forever Totems draws its swipe that way. | CONFIRMED (addon source) | `forevertotems/repo/Bar.lua:643` |
| Since 12.1.5, `SetCooldown` and `Clear` "can no longer be called from tainted code when the cooldown frame itself is protected". Keep the Cooldown frame an ordinary, unprotected child. | CONFIRMED (docs) | https://warcraft.wiki.gg/wiki/Patch_12.1.5/API_changes/notes |
| Styling methods that addons may call freely with plain values: `SetDrawSwipe`, `SetDrawEdge`, `SetDrawBling`, `SetSwipeColor`, `SetEdgeColor`, `SetSwipeTexture`, `SetEdgeTexture`, `SetBlingTexture`, `SetReverse`, `SetRotation`, `SetUseCircularEdge`, `SetEdgeScale`, `SetHideCountdownNumbers`, `SetCountdownFont`, `SetCountdownFormatter`, `SetCountdownAbbrevThreshold`, `SetCountdownMillisecondsThreshold`, `SetMinimumCountdownDuration`, `Pause`/`Resume`, `GetCountdownFontString`. | CONFIRMED (docs) | [doc: FrameAPICooldownDocumentation.lua] (whole file); https://warcraft.wiki.gg/wiki/UIOBJECT_Cooldown |
| The frame draws its own countdown numbers (subject to the player's "Show Numbers for Cooldowns" setting, CVar `countdownForCooldowns`), with a formatter since 12.0.5. | CONFIRMED (docs) for the API; CVar behaviour CONFIRMED (addon source) | https://warcraft.wiki.gg/wiki/Patch_12.0.5/API_changes/notes ; `shamanpower/repo/ShamanPower.lua:4762-4765` |
| `CooldownFrameTemplate` shows and hides itself by alpha and carries the Alpha secret aspect, so `GetAlpha()` on it can return a secret. | CONFIRMED (docs) | https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes/notes (Beta 6 "Exploit Fixes") |
| Script `OnCooldownDone` fires when the cooldown finishes. Both big addons use a hidden Cooldown frame fed a duration object as an "it ended" sensor. ShamanPower's author hedges that "the end signal may not come". | CONFIRMED (docs) for the script; CONFIRMED (addon source) for the use | https://warcraft.wiki.gg/wiki/UIOBJECT_Cooldown ; `totemtimers/repo/XiTimers.lua:240-256, 617-622`; `shamanpower/repo/ShamanPower.lua:5021-5032, 5091-5100` |

### 2.2 Duration objects, text bindings, curves

| Claim | Status | Source |
|---|---|---|
| `C_DurationUtil.CreateDuration()`, `CreateDurationTextBinding()`, `CreateManualClock()` exist on Forever. | CONFIRMED (docs) | [doc: DurationUtilDocumentation.lua:11-40]; `dl-timers/ketho/1.60.1_GlobalAPI.lua:1518-1520` |
| Duration objects "perform calculations natively on potentially secret data and return secrets back to Lua". | CONFIRMED (docs) | https://warcraft.wiki.gg/wiki/ScriptObject_DurationObject |
| Game functions that return one: `GetTotemDuration(slot)`, `C_Spell.GetSpellCooldownDuration(spell [, ignoreGCD])`, `C_Spell.GetSpellChargeDuration`, `C_ActionBar.GetActionCooldownDuration`, `C_UnitAuras.GetAuraDuration`, `UnitCastingDuration`, and others. | CONFIRMED (docs) | https://warcraft.wiki.gg/wiki/ScriptObject_DurationObject ("Used by") |
| An addon can build its own from plain numbers: `d:SetTimeFromStart(start, duration [, modRate])`, `SetTimeFromEnd`, `SetTimeSpan`. These three do not accept secrets from addons. | CONFIRMED (docs) | [doc: LuaDurationObjectAPIDocumentation.lua:445]; https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes/notes ("These three APIs do not accept secret values from tainted callers.") |
| `d:HasSecretValues()` is `ReturnsNeverSecret`: a safe way to ask "may I read numbers from this?". | CONFIRMED (docs) | [doc: LuaDurationObjectAPIDocumentation.lua:351] |
| `d:GetRemainingDuration()`, `GetElapsedPercent()`, `IsZero()`, `HasExpired()` and friends exist. On an object holding secrets their results are presumably secret; the docs do not flag it per method. | Existence CONFIRMED (docs); secrecy of results UNVERIFIED | [doc: LuaDurationObjectAPIDocumentation.lua]; Test T2 |
| `d:EvaluateRemainingDuration(curve)`, `EvaluateRemainingPercent(curve)`, `EvaluateElapsedDuration(curve)`, `EvaluateElapsedPercent(curve)` return the curve's value for the (secret) time: a secret number, or a colour for a colour curve. | CONFIRMED (docs) | [doc: LuaDurationObjectAPIDocumentation.lua:37-125]; https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes/notes |
| `d:FormatRemainingDuration(formatter)` returns a (secret) string. Formatters: `C_StringUtil.CreateSecondsFormatter()`, `CreateNumericRuleFormatter()`, `CreateAbbreviatedNumberFormatter()`. | CONFIRMED (docs) | [doc: LuaDurationObjectAPIDocumentation.lua]; [doc: StringUtilDocumentation.lua:11-31]; https://warcraft.wiki.gg/wiki/Patch_12.0.5/API_changes/notes |
| `DurationTextBinding` (12.0.7): bind a duration to a FontString and the engine rewrites the text itself. Methods include `SetFontString`, `SetDuration`, `SetFormatter`, `SetTextFormat`, `SetTextColorCurve(curve, property)`, `SetExpiredText`, `SetZeroDurationText`, `SetUpdateInterval`, `SetEnabled`. | CONFIRMED (docs) | [doc: DurationTextBindingObjectAPIDocumentation.lua]; https://warcraft.wiki.gg/wiki/Patch_12.0.7/API_changes/notes (with Blizzard's example) |
| Gotcha: a text binding's `RemainingPercent` property runs 0..100 while the duration object's own percent getters run 0..1 (author's measurement on build 70425). | CONFIRMED (addon source), not re-measured | `shamanpower/repo/ShamanPowerCountdown.lua:188-193` |
| Curves: `C_CurveUtil.CreateCurve()`, `CreateColorCurve()`; types Linear, Step, Cosine, Cubic; `curve:AddPoint(x, y)`. Booleans: `C_CurveUtil.EvaluateColorValueFromBoolean(secretBool, ifTrue, ifFalse)` and `EvaluateColorFromBoolean` accept secrets from addons. | CONFIRMED (docs) | [doc: CurveUtilDocumentation.lua]; [doc: LuaCurveObjectConstantsDocumentation.lua:13-16]; [doc: LuaCurveObjectAPIDocumentation.lua] |

### 2.3 Other widgets

"Secrets OK" means `SecretArguments = "AllowedWhenTainted"` in the Forever docs.

| Widget method | Secrets OK from an addon? | Side effect | Source |
|---|---|---|---|
| `FontString:SetText`, `SetFormattedText`, `SetTextToFit` | Yes | Adds the Text aspect: `GetText()` then returns a secret | [doc: SimpleFontStringAPIDocumentation.lua:539, 664] |
| `FontString:SetTextColor` | Yes | VertexColor and Alpha aspects | [doc: SimpleFontStringAPIDocumentation.lua:675] |
| `Texture:SetTexture`, `SetAtlas`, `SetColorTexture` | Yes | none listed | [doc: SimpleTextureBaseAPIDocumentation.lua:604] |
| `Texture:SetDesaturated(bool)`, `SetDesaturation(0..1)` | Yes | Desaturation aspect | [doc: SimpleTextureBaseAPIDocumentation.lua:417, 428] |
| `Texture:SetTexCoord`, `SetRotation` | Yes | TexCoords / Rotation aspects | [doc: SimpleTextureBaseAPIDocumentation.lua:527, 580] |
| `Region:SetAlpha`, `SetAlphaFromBoolean(bool, ifTrue, ifFalse)` (textures, font strings, frames) | Yes | Alpha aspect | [doc: SimpleRegionAPIDocumentation.lua:123, 134]; [doc: SimpleFrameAPIDocumentation.lua] |
| `Region:SetVertexColor`, `SetVertexColorFromBoolean` | Yes | VertexColor and Alpha aspects | [doc: SimpleRegionAPIDocumentation.lua:191, 205] |
| `StatusBar:SetValue`, `SetMinMaxValues`, `SetStatusBarColor`, `SetStatusBarDesaturated`, `SetStatusBarDesaturation` | Yes | Object is marked as holding secret values; its anchoring data becomes secret too | [doc: SimpleStatusBarAPIDocumentation.lua:296, 355]; https://warcraft.wiki.gg/wiki/Secret_Values ("Secret anchors") |
| `StatusBar:SetTimerDuration(durationObject [, interpolation [, direction]])` | Takes a duration object (which may hold secrets). Direction `ElapsedTime` (0) or `RemainingTime` (1). | Bar animates natively | [doc: SimpleStatusBarAPIDocumentation.lua:334]; [doc: SimpleStatusBarConstantsDocumentation.lua:44-53]; https://warcraft.wiki.gg/wiki/API_StatusBar_SetTimerDuration |
| `StatusBar:SetOrientation`, `SetReverseFill`, `SetFillStyle` (Standard, Center, Reverse...), `SetRenderMode` (Linear, **Radial**) | Plain values only (fine: they are configuration) | | [doc: SimpleStatusBarConstantsDocumentation.lua:6-42] |
| `ScriptRegion:SetPoint`, `SetHeight`, `SetWidth`, `SetSize`; `Frame:SetShown`, `SetScale`, `SetFrameLevel` | **No** (`AllowedWhenUntainted`) | | [doc: SimpleScriptRegionResizingAPIDocumentation.lua:124-175]; [doc: SimpleFrameAPIDocumentation.lua] |
| Animation `Alpha:SetFromAlpha/SetToAlpha` | No | | [doc: SimpleAnimAlphaAPIDocumentation.lua] |

Two rules that follow (CONFIRMED (docs), https://warcraft.wiki.gg/wiki/Secret_Values):

1. Once a widget has taken a secret, reading that property back gives a secret, and the aspect "presently can only be cleared by calling `SetToDefaults()`". Give each secret-fed property its own dedicated region and never read it back. TotemTimers does exactly this for its flashing icon (`totemtimers/repo/XiTimers.lua:826-842`).
2. An addon cannot move or resize a region by a secret amount. Motion has to come from a StatusBar fill, a Cooldown swipe, texture coordinates, rotation, alpha or colour.

### 2.4 What that means for the secret totem data specifically

| Want | In-combat route | Status |
|---|---|---|
| Icon of whatever is in slot N | `tex:SetTexture((select(5, GetTotemInfo(N))))`, passing the secret straight through | API CONFIRMED (docs). TotemTimers passes the possibly-secret `icon` on to `SetTexture` as a fallback (`totemtimers/repo/SetupTimers.lua:458-477, 492-493`). Rendering UNVERIFIED, Test T4 |
| Name | `fs:SetText((select(2, GetTotemInfo(N))))` | API CONFIRMED (docs); rendering UNVERIFIED, Test T4 |
| Dim the button when the slot is empty | `btn:SetAlphaFromBoolean((GetTotemInfo(N)), 1, 0.4)` | API CONFIRMED (docs); UNVERIFIED in game, Test T4 |
| Time left as text | `DurationTextBinding` on `GetTotemDuration(N)`; or the Cooldown frame's numbers; or `fs:SetFormattedText("%.0f", GetTotemTimeLeft(N))` on a ticker | First route CONFIRMED (addon source): `totemtimers/repo/XiTimers.lua:175-182, 791-814` with `SetupTimers.lua:485-489`. |
| Swipe | `cd:SetCooldownFromDurationObject(GetTotemDuration(N))` | CONFIRMED (addon source): `totemtimers/repo/XiTimers.lua:632-634`. ShamanPower ships a diagnostic that tries exactly this (`shamanpower/repo/SPCompat.lua:2263-2280`) and states the same pipeline is "measured" working in combat for spell cooldowns (`shamanpower/repo/ShamanPower.lua:4753-4757`). Test T3 |
| Bar / fill | `bar:SetTimerDuration(GetTotemDuration(N), 0, 1)` | CONFIRMED (addon source): `totemtimers/repo/XiTimers.lua:617` |
| Compare, branch, add, or use as a table key | Impossible | CONFIRMED (docs) |

---

## 3. Learning that a totem was cast outside the addon

| Claim | Status | Source |
|---|---|---|
| Any successful cast by the player, whatever triggered it (default action bar, macro, key binding, another addon's secure button), raises `UNIT_SPELLCAST_SUCCEEDED` for unit `player` with a readable `spellID`, in and out of combat. Register with `RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")`. | Readability CONFIRMED (docs); "whatever triggered it" is how the event is defined (it is about the unit, not the button) and is what all three addons assume, but UNVERIFIED on Forever | [doc: UnitDocumentation.lua:4845-4857]; `totemtimers/repo/SetupTimers.lua:214`; Test T5 |
| The `spellID` is the rank cast. Map ranks to a base totem with your own table; TotemTimers does (`GetBaseSpellID`), ShamanPower maps by ID for every rank and falls back to the spell name. | CONFIRMED (addon source) | `totemtimers/repo/SetupTimers.lua:541`; `shamanpower/repo/ShamanPower.lua:2507-2513` |
| `PLAYER_TOTEM_UPDATE(slot)` follows each totem placed, also readable in combat. It tells you a slot changed, not what it holds. | CONFIRMED (docs) | section 1.2 |
| **Order is not guaranteed**: the slot update can arrive before the cast event. ShamanPower binds the two within 0.5 s in either order; TotemTimers accepts a cast up to 1 s before the update only. | CONFIRMED (addon source), author observation | `shamanpower/repo/ShamanPower.lua:2421-2433, 2557-2578`; `totemtimers/repo/SetupTimers.lua:452-453, 476` |
| **Call spells (66842 / 66843 / 66844)**: ShamanPower treats a Call as one cast event with no per-totem casts, followed by one slot update per totem actually placed. It reads which totems the Call holds from the preset page via `GetActionInfo`, which can itself be secret in combat, so it keeps a copy taken at combat start, bar change and login. A totem the Call could not place (no mana, not known) gets no slot update and is dropped from the model after a short confirm window. | CONFIRMED (addon source); the one-event claim is UNVERIFIED by me | `shamanpower/repo/ShamanPower.lua:2520-2522, 2580-2631`; `shamanpower/repo/ShamanPowerTotemSets.lua:122-155`; Test T5 |
| TotemTimers' timer handler has no Call branch: it only records a pending totem when the cast spell is itself a totem of that element. If a Call really fires no per-totem cast events, its in-combat logic would read each resulting slot update as "destroyed or recalled". Either the game fires per-totem events or this is a gap in that addon. | Reading of the code CONFIRMED (addon source); consequence UNVERIFIED | `totemtimers/repo/SetupTimers.lua:455-480, 540-545`; Test T5 |
| Out of combat none of this guessing is needed: read `GetTotemInfo(slot)` on `PLAYER_TOTEM_UPDATE` and you get name, icon, start, duration and spellID. | CONFIRMED (docs) | section 1 |
| Anything else? `UNIT_SPELLCAST_SENT` (also readable for the player), `SPELL_UPDATE_COOLDOWN` (fires on every cast, payload `spellID` may be nil), `UNIT_AURA` for the totem's buff on the player (aura data is secret in combat). None adds information the two events above lack. | CONFIRMED (docs) for existence and flags | [doc: UnitDocumentation.lua:4803-4815]; https://warcraft.wiki.gg/wiki/SPELL_UPDATE_COOLDOWN |

---

## 4. Learning that a totem died, was replaced, expired or was recalled

Out of combat: `PLAYER_TOTEM_UPDATE(slot)` then `GetTotemInfo(slot)`. `haveTotem` false or an empty name means gone; a different name means replaced; compare the previous `startTime + duration` with `GetTime()` to tell expiry from an early end. All plain values. CONFIRMED (docs); this is what Forever Totems does (`forevertotems/repo/Core.lua:436-501`, `Warnings.lua:179-187`).

In combat the slot update still arrives but the slot's contents are secret, so the *reason* has to be worked out from what else the addon saw:

| Situation | Signals available in combat | How shipping addons decide | Status |
|---|---|---|---|
| Replaced by another totem of the same element | Own `UNIT_SPELLCAST_SUCCEEDED` (new totem spell, same element) within about 0.5 s of the slot update, either order | Cast and update pair up: new totem, restart timer. One element holds one totem, so the old record is simply overwritten. ShamanPower uses a tighter 0.25 s window when the update came first, so a kill followed by a quick re-drop is not swallowed. | CONFIRMED (addon source): `shamanpower/repo/ShamanPower.lua:2423-2433, 2555-2578`; `totemtimers/repo/SetupTimers.lua:476-477, 540-545` |
| Totemic Recall | Own cast of 36936, then a slot update per totem | Recall cast seen within 2 s of the update: "recalled", no alert. TotemTimers stops all four timers quietly on the cast itself. | CONFIRMED (addon source): `shamanpower/repo/ShamanPower.lua:2523-2525, 2703-2706`; `totemtimers/repo/SetupTimers.lua:570-573` |
| Right-click dismiss (`DestroyTotem(slot)`) | No cast event. ShamanPower `hooksecurefunc`s `DestroyTotem` and stamps the slot. | Stamp within 2 s of the update: "dismissed". | CONFIRMED (addon source): `shamanpower/repo/ShamanPower.lua:2435-2448` |
| Natural expiry | Slot update with no cast behind it, arriving about when the timer ends | ShamanPower: update at or after `start + learnedDuration - 1` is "expired"; it keeps the record alive 3 s past its end so the late update still finds it. TotemTimers: a hidden Cooldown sensor on the duration object fired `OnCooldownDone` first, so the stop counts as a normal expiry. | CONFIRMED (addon source): `shamanpower/repo/ShamanPower.lua:2708-2710, 2745-2749`; `totemtimers/repo/XiTimers.lua:656-670, 774-779` |
| Killed by an enemy | Slot update with no cast behind it, well before the timer ends | ShamanPower: none of the above matched and the length is known: "destroyed". If the length was only a default guess: "unknown". TotemTimers: the timer was stopped before its sensor fired; it waits 0.2 s on a second sensor to make sure the natural end was not about to arrive, then plays the "destroyed" warning. Forever Totems: does not act on the update while data is secret and keeps counting down ("we cannot know if it was killed"). | CONFIRMED (addon source): `shamanpower/repo/ShamanPower.lua:2680-2716`; `totemtimers/repo/XiTimers.lua:507-534, 536-600`; `forevertotems/repo/Core.lua:447-454, 497-500` |
| Player died | `UnitIsDeadOrGhost("player")` (not secret-flagged) | ShamanPower labels it "died". | CONFIRMED (addon source): `shamanpower/repo/ShamanPower.lua:2694-2695, 2707`; [doc: UnitDocumentation.lua:1931-1944] |
| Totemic Call (spell 437009; called Totemic Projection in earlier notes) moving totems to the player | Own cast, then slot updates that are totems *landing*, not leaving | ShamanPower keeps each record and its running time for 2 s after that cast. | CONFIRMED (addon source): `shamanpower/repo/ShamanPower.lua:2525-2537, 2663-2676`. Spell behaviour itself UNVERIFIED |
| Zoning | `PLAYER_ENTERING_WORLD` | Both stop quietly and rescan. | CONFIRMED (addon source): `totemtimers/repo/SetupTimers.lua:516-518, 570-572` |

When combat ends (`PLAYER_REGEN_ENABLED`, or better `ADDON_RESTRICTION_STATE_CHANGED` to Inactive) everything is readable again and both big addons overwrite their guesses with the truth. CONFIRMED (addon source): `totemtimers/repo/SetupTimers.lua:525-539`; `shamanpower/repo/ShamanPower.lua:2727-2743, 2820-2832`.

Open question: whether `UNIT_DIED` gives a readable GUID for the shaman's own totem (which would make "killed" certain and give the NPC ID). Test T5.

---

## 5. Spell availability in combat

| Question | Answer | Status | Source |
|---|---|---|---|
| Not enough mana? | `local usable, noPower = C_Spell.IsSpellUsable(spell)`. Neither return carries a secret predicate. TotemTimers polls it every 0.2 s in combat and states "The returns of C_Spell.IsSpellInRange and C_Spell.IsSpellUsable aren't secret." ShamanPower uses it too but guards with `issecretvalue` and treats a secret as "unknown, leave the icon alone". | CONFIRMED (docs) that it is unflagged; CONFIRMED (addon source) for in-combat use. Worth one in-game confirmation, Test T6 | [doc: SpellDocumentation.lua:980-995]; https://warcraft.wiki.gg/wiki/API_C_Spell.IsSpellUsable ; `totemtimers/repo/XiTimers.lua:1409-1432`; `shamanpower/repo/ShamanPowerManaTint.lua:33-38` |
| Why not compare mana with cost yourself? | Because `UnitPower("player")` for mana is secret on Forever, in combat and (per the author's test of 2026-11-28) out of combat as well. `UnitPowerMax` stays plain. `UnitPowerPercent(unit, type, false, curve)` lets the engine evaluate a curve on it. | CONFIRMED (docs) for the predicate (`SecretWhenUnitPowerRestricted`: secret "for power types not explicitly flagged as being never secret"); specifics CONFIRMED (addon source), not re-measured | [doc: UnitDocumentation.lua:2732-2748, 2838-2857]; `shamanpower/repo/ShamanPowerManaBar.lua:21-28, 113-116` |
| Ask about the right rank | A button that casts by name casts the highest rank; asking `IsSpellUsable` about the rank-1 ID can say "affordable" when the rank you will cast is not. Ask by name or by the exact rank ID. | CONFIRMED (addon source) | `shamanpower/repo/ShamanPowerManaTint.lua:18-31` |
| On cooldown? | `local info = C_Spell.GetSpellCooldown(spell)`. The function is `SecretWhenCooldownsRestricted` (combat, encounter, M+, PvP), so `startTime`, `duration`, `modRate` are secret in combat. But `isEnabled`, `isActive` and `isOnGCD` are marked `NeverSecret`. "Really on cooldown" is `info.isActive and not info.isOnGCD`. | CONFIRMED (docs); used that way by TotemTimers | [doc: SpellDocumentation.lua:309-325]; [doc: SpellSharedDocumentation.lua:19-31]; https://warcraft.wiki.gg/wiki/Patch_12.0.1/API_changes/notes ; `totemtimers/repo/SetupTimers.lua:546-568` |
| Draw the cooldown | `C_Spell.GetSpellCooldownDuration(spell, true)` (true = ignore the global cooldown) into `SetCooldownFromDurationObject`, a text binding or a StatusBar. ShamanPower's author reports this measured working in combat. | CONFIRMED (docs) for the API; CONFIRMED (addon source) | [doc: SpellDocumentation.lua:327-343]; `shamanpower/repo/ShamanPower.lua:4753-4765, 4981, 5008` |
| `isOnGCD` caveat | Blizzard's field doc: "do not trust this field unless responding to a SPELL_UPDATE_COOLDOWN event". | CONFIRMED (docs) | [doc: SpellSharedDocumentation.lua:30] |
| When does it change? | `SPELL_UPDATE_COOLDOWN` fires on every cast but, per the wiki, not when a cooldown finishes. `SPELL_UPDATE_USABLE` fires when usability flips. For "cooldown just ended", use `OnCooldownDone` on the Cooldown frame showing it, then re-read `isActive`. | CONFIRMED (docs) for the wiki statements (old page text, not Forever-specific); pattern CONFIRMED (addon source) | https://warcraft.wiki.gg/wiki/SPELL_UPDATE_COOLDOWN ; https://warcraft.wiki.gg/wiki/SPELL_UPDATE_USABLE ; `shamanpower/repo/ShamanPower.lua:5021-5032` |
| Not learned? | `C_SpellBook.IsSpellKnown(spellID)`, `IsSpellKnownOrInSpellBook`, both unflagged. Static in combat anyway (you cannot train mid-fight); refresh on `SPELLS_CHANGED` / `LEARNED_SPELL_IN_SKILL_LINE`. `IsSpellUsable` also returns false for an unlearned spell. | CONFIRMED (docs) | [doc: SpellBookDocumentation.lua:738-770]; https://warcraft.wiki.gg/wiki/API_C_SpellBook.IsSpellKnown |
| Static cooldown length without state | `GetSpellBaseCooldown(spellID)` returns plain numbers in and out of combat (author's measurement); ignores talents. | CONFIRMED (addon source), not re-measured; function exists per `1.60.1_GlobalAPI.lua:5896` | `shamanpower/repo/SPCompat.lua:1447-1462` |
| Per-spell overrides | `C_Secrets.ShouldSpellCooldownBeSecret(spell)`, `GetSpellCooldownSecrecy`, `GetSpellCastSecrecy` report whether Blizzard flagged a spell never or always secret. | CONFIRMED (docs) | [doc: SecretPredicateAPIDocumentation.lua:61-83, 172-186] |

So greying is straightforward in combat: plain booleans in, `icon:SetDesaturated(true)` or `SetVertexColor(...)` out. Blizzard's own action buttons do the same thing with `C_ActionBar.IsUsableAction` (also unflagged): white when usable, `(0.5, 0.5, 1.0)` when lacking mana, `(0.4, 0.4, 0.4)` otherwise. CONFIRMED (docs/source): `dl-timers/uisrc/Blizzard_ActionBar_Shared_ActionButton.lua:721-740`; [doc: ActionBarFrameDocumentation.lua:919-934].

---

## 6. The five displays in detail

### (a) Numeric countdown text

- **Exact, engine-drawn.** Create one `DurationTextBinding` per slot, give it the FontString and a `SecondsFormatter`, and call `binding:SetDuration(GetTotemDuration(slot))` on every `PLAYER_TOTEM_UPDATE(slot)`. Colour by time left with `SetTextColorCurve`. Set `SetZeroDurationText("")` and `SetExpiredText("")` so an empty slot shows nothing. This is TotemTimers' implementation (`totemtimers/repo/XiTimers.lua:32-48, 175-182, 791-814`). CONFIRMED (addon source); Test T3.
- **Exact, cheaper.** Let the Cooldown frame print its own numbers (`SetHideCountdownNumbers(false)`, `SetCountdownFormatter`). The catch: it obeys the player's global "Show Numbers for Cooldowns" setting. CONFIRMED (addon source): `shamanpower/repo/ShamanPower.lua:4762-4765`.
- **Estimated.** Shadow model: `castTime + learnedDuration - GetTime()` formatted in Lua. Free styling, but wrong when the length is unknown or changed, and only as good as the kill detection. Forever Totems marks this text blue as "estimated" (`forevertotems/repo/README.md:48-50`).

### (b) Clock-sweep

- **Exact.** `cd:SetCooldownFromDurationObject(GetTotemDuration(slot))`. With `clearIfZero` left true the swipe clears itself when the slot is empty. Style with `SetReverse`, `SetSwipeColor`, `SetDrawEdge`, `SetUseCircularEdge`, `SetSwipeTexture`. CONFIRMED (docs) for the API, CONFIRMED (addon source) for the use; Test T3.
- **Estimated.** `cd:SetCooldown(castTime, learnedDuration)` with plain numbers (Forever Totems).
- A StatusBar in `Radial` render mode is a second way to draw a sweep from a duration object. CONFIRMED (docs) that the mode exists ([doc: SimpleStatusBarConstantsDocumentation.lua:32-41]); UNVERIFIED how it looks.

### (c) Scanline

An addon cannot place a line at "fraction x height" when the fraction is secret (`SetPoint`/`SetHeight` refuse secrets). What it can do:

1. **Moving fill, exact.** A `StatusBar` clipped to the icon, vertical, fed with `SetTimerDuration(durationObject, Immediate, ElapsedTime or RemainingTime)`. Its fill edge sweeps across the icon natively. Make the fill a desaturated or tinted copy of the icon, or a translucent colour wash. ShamanPower ships this as its "Grays Out / Fills Back In" sweep: a clip frame over the icon, a vertical StatusBar whose bar texture is the icon's own texture, desaturated (`shamanpower/repo/ShamanPower.lua:4892-4943`, fed at `:5003`). Its comments note two layout traps: use the standard fill style so the texture is cropped rather than stretched, and always fill from the bottom. CONFIRMED (addon source). For totem lifetimes, feed it `GetTotemDuration(slot)` instead of a spell cooldown.
2. **A thin bright line on that edge.** Anchor a 1-2 px texture to the StatusBar's bar texture (`bar:GetStatusBarTexture()`), bottom corners to its top corners. Anchors are set once with plain values; the engine moves the line because the bar texture moves. The wiki says secret anchoring "propagates downwards to dependent anchored regions", which implies this is allowed. UNVERIFIED; set the anchor out of combat. Test T10.
3. **Curve-driven effects, exact.** Each frame, `d:EvaluateElapsedPercent(curve)` returns a secret number you may hand to `StatusBar:SetValue`, `Texture:SetTexCoord`, `SetAlpha`, `SetVertexColor` or `SetRotation`. A sawtooth curve gives a repeating scan; a step curve gives a blink in the last N seconds. TotemTimers drives a pulse bar this way (`totemtimers/repo/XiTimers.lua:860-872`) and its warning flash (`:234-238, 826-842`). CONFIRMED (addon source).
4. **Free-form, estimated.** With shadow-model numbers everything is plain Lua: an `OnUpdate` that moves a line with `SetPoint`. Looks however you like; accuracy is the model's.

### (d) Greying an unavailable spell

See section 5. Drive it from events (`SPELL_UPDATE_USABLE`, `SPELL_UPDATE_COOLDOWN`, `SPELLS_CHANGED`) or a 0.2 s poll. Because the inputs are plain booleans, the icon keeps no secret aspects and can be styled freely. To grey for "this totem is currently down in a slot whose contents are secret" you would use `SetAlphaFromBoolean` or `EvaluateColorValueFromBoolean` with the secret `haveTotem`, on a dedicated texture.

### (e) Flash or glow

| Moment | Detection in combat | Exactness |
|---|---|---|
| Totem about to expire (last N seconds) | Curve on the duration object: `glow:SetAlpha(d:EvaluateRemainingDuration(stepCurve))`, re-evaluated on a ticker. The engine decides; Lua never learns the time. | Exact. CONFIRMED (addon source): `totemtimers/repo/XiTimers.lua:196-238, 826-856` |
| Totem gone | `PLAYER_TOTEM_UPDATE(slot)` with no own cast paired to it | Exact moment; reason inferred (section 4) |
| Totem expired naturally | `OnCooldownDone` on a hidden Cooldown frame fed the slot's duration object, or the slot update arriving at the expected end | Exact with the sensor, if the script fires reliably (Test T7); otherwise within about a second |
| Totem destroyed early | Slot update, no cast, no recall, sensor not fired / time left on the learned length | Inferred. Wrong if the learned length is wrong, or if the totem ended for a reason the addon does not model |
| Spell ready again | `OnCooldownDone` on its Cooldown frame as a wake-up, then confirm with `C_Spell.GetSpellCooldown(spell).isActive == false` | Exact |
| Spell becomes affordable | `SPELL_UPDATE_USABLE`, then `C_Spell.IsSpellUsable` | Exact |

The animation itself is ordinary: an `AnimationGroup` with plain alpha/scale values on a dedicated glow texture. Sounds are unrestricted.

---

## 7. The two strategies shipping addons use

### 7.1 Pass the game's data straight to widgets (TotemTimers Forever)

How it works (CONFIRMED (addon source), `totemtimers/repo/XiTimers.lua:27-30` and `SetupTimers.lua:455-524`): every timer is a duration object. Bars use `SetTimerDuration`, swipes `SetCooldownFromDurationObject`, text a `DurationTextBinding`, warnings a curve evaluated on the object, and the end of a timer is noticed by a Cooldown frame used as a sensor. "Remaining times of DurationObjects may be secret, so they are never read in Lua." For totems the object comes from `GetTotemDuration(element)` on each `PLAYER_TOTEM_UPDATE`. The only thing taken from the player's casts is *which* totem it is (a cast of that element up to 1 s before the update).

Strengths: time is the game's own, including talent- or gear-modified lengths, and survives a `/reload` mid-fight. No per-frame Lua for the basics.

Failure cases:

- **Killed by an enemy.** The display is right as soon as the slot update is handled (timer stops). Knowing it was a *kill* rather than an expiry needs the sensor trick and a 0.2 s wait. If `OnCooldownDone` is late or missing the label is wrong; the display is still right.
- **Replaced.** Fine when the cast event precedes the slot update. If the update comes first (ShamanPower's author saw this happen) the 1 s "pending cast" lookup finds nothing and the code path reads it as gone until the next update. UNVERIFIED how often that occurs.
- **Call spells in combat.** No per-element pending cast is recorded for a Call, so identification depends on the game also firing per-totem cast events. UNVERIFIED (Test T5).
- **Out of range.** Not addressed by this strategy at all: the timer says nothing about whether the totem's effect reaches you.
- **Logic is blind.** The addon cannot compare the active totem with the assigned one, sort by time left, or trigger at "10 s left" in Lua. Everything conditional has to be expressed as a curve or boolean handed to a widget.
- **Aspect residue.** Regions that took secrets return secrets when read back; code that reads `GetAlpha()` or `GetPoint()` on them later can error. ShamanPower hit this with `GetPoint` on text in a fight (`shamanpower/repo/ShamanPower.lua:11951-11962`).

### 7.2 Shadow model from own casts plus learned durations (ShamanPower for totems; Forever Totems)

How it works (CONFIRMED (addon source), `shamanpower/repo/ShamanPower.lua:2232-2243`): while data is readable, mirror `GetTotemInfo` into a table and remember each spell's duration (per character). When data is secret, open an entry on the player's own totem cast (start = `GetTime()`, length = learned, else a table of base durations from spell data, else 120 s), bind it to a slot with the next `PLAYER_TOTEM_UPDATE`, and retire it on a slot update that has no cast behind it. Everything downstream draws from plain numbers, exactly as out of combat.

Strengths: full knowledge in Lua, so any drawing style, any logic (assigned versus active, alerts with reasons, range by drop position), and identical code paths in and out of combat.

Failure cases:

- **Killed by an enemy.** Only noticed if the addon treats an unexplained slot update as an end. ShamanPower does. Forever Totems does not while data is secret: a dead totem keeps counting down until combat ends (`forevertotems/repo/Core.lua:447-454`).
- **Wrong length.** First drop of a totem in combat before its length was ever learned; talents, set bonuses or ranks changing the length. The countdown is then off, and "expired" versus "destroyed" is mislabelled. ShamanPower flags such entries as "length not known" and refuses to call them destroyed (`:2548-2551, 2708`).
- **Replaced.** Handled by "one totem per element", but needs the event-order windows described in section 3. A mis-bound slot makes a later update retire the wrong entry.
- **Call spells.** Needs the cached preset; wrong if the preset changed in a way the cache missed, and has to un-place totems the Call could not afford.
- **Totems that moved or were re-placed by a spell** (Totemic Call): slot updates that are not ends must be special-cased by spell ID.
- **Reload or login mid-combat.** The model starts empty; nothing is shown until the next cast or the end of combat.
- **Out of range.** Still not known from the model. ShamanPower adds a separate estimate: the player's position at the drop versus now (`UnitPosition`, open world only), and the totem's buff on the player where auras are readable (`shamanpower/repo/ShamanPower.lua:2447-2500`). In instances during a fight both inputs are hidden.
- **Drift.** A few tenths of a second between the cast event and the server's start time. Negligible for totems.

### 7.3 Recommendation: blend, with the game as the clock and the model as the memory

1. **One rendering path that consumes a duration object** for text, swipe, scanline and "expiring" glow. Feed it `GetTotemDuration(slot)` on every `PLAYER_TOTEM_UPDATE(slot)`, on `PLAYER_ENTERING_WORLD`, and when restrictions lift. Time on screen is then exact in every state, with no branch on "are we in combat". If the engine path turns out not to render in some state (Test T3), feed the same widgets an addon-built object: `C_DurationUtil.CreateDuration()` + `SetTimeFromStart(castTime, learnedLength)`. The rendering code does not change.
2. **A small shadow model for identity and reasons only**: per element `{ spellID, castTime, learnedLength, slot }`. Sources, in priority order: `GetTotemInfo` whenever `C_Secrets.ShouldTotemSlotBeSecret(slot)` is false; otherwise the player's own `UNIT_SPELLCAST_SUCCEEDED` paired with `PLAYER_TOTEM_UPDATE` in either order within about 0.5 s; for Call spells, a preset snapshot taken out of combat and on `ADDON_RESTRICTION_STATE_CHANGED` (Activating).
3. **Icon**: show the model's icon (known spell, plain texture, free to desaturate and tint). When the model has no entry for a slot that just updated (reload mid-fight, unknown Call contents), fall back to passing the secret `icon` from `GetTotemInfo` to a dedicated texture so the button is never wrong, only less styled.
4. **Ends**: treat a slot update with no paired cast as "gone", and classify the reason from recall cast, `DestroyTotem` hook, player death and elapsed-versus-learned length. Use an `OnCooldownDone` sensor as a second opinion for expiry if Test T7 shows it reliable.
5. **Availability**: `C_Spell.IsSpellUsable` by exact rank or name, `GetSpellCooldown().isActive / isOnGCD`, `IsSpellKnown`. No model needed.
6. **Keep secret-fed regions separate** from anything the addon reads back or re-anchors, and never call `SetCVar` on the `addon...RestrictionsForced` test CVars from addon code (ShamanPower warns that taints Blizzard frames; noted in the prior report).

Why not pure pass-through: Shamster needs to *know* the active totem per element (to compare with what is assigned, and to say why one ended), and that is exactly what pass-through cannot give. Why not pure shadow: it throws away an exact clock the game offers for free and inherits every wrong-length and missed-death case.

---

## Could not confirm / needs an in-game check

Type the test CVars by hand; do not set them from addon code. Solo simulation of states: `/console addonCombatRestrictionsForced 1`, `/console addonEncounterRestrictionsForced 1`, `/console addonMapRestrictionsForced 1`, `/console addonPvPMatchRestrictionsForced 1` (set back to 0 afterwards; they do not persist). CONFIRMED (docs) that these exist on 1.60.1: `dl-timers/ketho/1.60.1_CVars.lua:19-28`, https://warcraft.wiki.gg/wiki/Secret_Values . Real combat on a training dummy or mob is the better test.

Each `/run` line below is under the 255-character chat limit. Slot 2 is Earth; have an Earth totem down unless told otherwise. Never `print` a value that might be secret; the snippets print `issecretvalue(...)` instead.

**T1. Which `GetTotemInfo` returns are secret, per state** (settles section 1.3, including the instance row).

```
/run local s,h,n,st,d,i,m,id=issecretvalue,GetTotemInfo(2) print(s(h),s(n),s(st),s(d),s(i),s(m),s(id),C_Secrets.ShouldTotemSlotBeSecret(2))
```

Run it (1) out of combat in the open world, (2) in combat, (3) inside a dungeon out of combat, (4) during a boss, (5) dead during a boss. Expect all `false` in (1), all `true` in (2) and (4). The unknown is (3): all `false` means the docs are right and only fights hide totems; `true` means instances hide them too.

**T2. Is anything readable from the duration object in combat?**

```
/run local d=GetTotemDuration(2) print(type(d),d:HasSecretValues(),issecretvalue(d:IsZero()),issecretvalue(d:GetRemainingDuration()))
```

Run in combat with a totem down, then again after destroying it. If the third value is `false`, `IsZero()` is a plain boolean and totem *presence* is knowable in combat without any model. Also note whether `GetTotemDuration` on an empty slot returns an object (expected) or nil.

**T3. Do the engine widgets draw a totem's time in combat?** (settles (a), (b), (c))

```
/run C1=C1 or CreateFrame("Cooldown",nil,UIParent,"CooldownFrameTemplate") C1:SetSize(48,48) C1:SetPoint("CENTER") C1:SetCooldownFromDurationObject(GetTotemDuration(2))
/run B1=B1 or CreateFrame("StatusBar",nil,UIParent) B1:SetSize(48,48) B1:SetPoint("CENTER",60,0) B1:SetOrientation("VERTICAL") B1:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
/run B1:SetTimerDuration(GetTotemDuration(2),0,1)
/run F1=F1 or UIParent:CreateFontString(nil,"OVERLAY","GameFontNormalHuge") F1:SetPoint("CENTER",0,60) TB=C_DurationUtil.CreateDurationTextBinding() TB:SetFontString(F1)
/run TB:SetFormatter(C_StringUtil.CreateSecondsFormatter()) TB:SetDuration(GetTotemDuration(2)) TB:SetEnabled(true)
```

Create the frames out of combat, then run the three feeding lines (1, 3, 5) in combat. Look for: a swipe, a draining bar and a counting number that all agree with Blizzard's own totem frame. Then let an enemy kill the totem and run the feeding lines again: all three should clear. Also check whether they clear *by themselves* without being re-fed (tells you whether the object is a snapshot).

**T4. Pass-through of icon, name and presence.**

```
/run X1=X1 or UIParent:CreateTexture() X1:SetSize(48,48) X1:SetPoint("CENTER",-60,0) local h,n,_,_,i=GetTotemInfo(2) X1:SetTexture(i) X1:SetAlphaFromBoolean(h,1,0.3) F1:SetText(n)
```

Run `/run TB:SetEnabled(false)` first so the text binding does not overwrite the name. In combat: the correct icon and name should show; with the slot empty the texture should dim or blank. A Lua error naming a secret value means that argument is not accepted.

**T5. Event order, Call spells, and `UNIT_DIED`.** (settles sections 3 and 4)

```
/run E1=E1 or CreateFrame("Frame") E1:RegisterEvent("PLAYER_TOTEM_UPDATE") E1:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED","player") E1:RegisterEvent("UNIT_DIED")
/run local s=issecretvalue E1:SetScript("OnEvent",function(_,e,a,b,c) print(format("%.2f",GetTime()),e,s(a) and "<secret>" or a,s(c) and "<secret>" or c) end)
```

Then, in combat, one at a time: (i) cast a totem from the default action bar; (ii) from a macro; (iii) re-drop the same element; (iv) cast Call of the Elements; (v) Totemic Recall; (vi) right-click a totem off Blizzard's totem frame; (vii) let a short totem (Stoneclaw, Earthbind) expire; (viii) let a mob kill one. Record for each: how many `UNIT_SPELLCAST_SUCCEEDED` lines and with which spell IDs (for (iv): only 66842, or also one per totem?), how many `PLAYER_TOTEM_UPDATE` lines and for which slots (for (iii): one or two?), which came first, and the gap. For (vii) note the delay after the timer hit zero. For (viii) note whether a `UNIT_DIED` line appears and whether its GUID is readable (a `Creature-0-...` string contains the totem's NPC ID).

**T6. Spell availability flags in combat.**

```
/run local s,u,m=issecretvalue,C_Spell.IsSpellUsable("Stoneskin Totem") print("secret?",s(u),s(m),not s(u) and tostring(u),not s(m) and tostring(m))
/run local c=C_Spell.GetSpellCooldown("Stoneclaw Totem") print(issecretvalue(c.startTime),issecretvalue(c.duration),c.isActive,c.isOnGCD,C_Secrets.ShouldSpellCooldownBeSecret("Stoneclaw Totem"))
```

Run in combat with enough mana, then with too little, then right after casting Stoneclaw. Expect line 1 to print `false false` then real booleans that flip when mana runs short; line 2 to print `true true` for the numbers and plain `true`/`false` flags. If line 1 shows `true`, mana greying needs `SetVertexColorFromBoolean` / a curve instead of a Lua branch.

**T7. Is `OnCooldownDone` a reliable expiry signal for a secret duration?**

```
/run C1:SetScript("OnCooldownDone",function() print("done",format("%.2f",GetTime())) end)
```

With T5's logger still on, drop Stoneclaw in combat, feed `C1` (T3 line 1), and compare the "done" time with the `PLAYER_TOTEM_UPDATE` time at expiry. Repeat with the totem killed early, and with the same element re-dropped (re-feeding `C1`): "done" should not print for the old duration.

**T8. Curve-driven glow in the last seconds.**

```
/run CV=C_CurveUtil.CreateCurve() CV:SetType(Enum.LuaCurveType.Step) CV:AddPoint(0,1) CV:AddPoint(10,0)
/run X1:SetScript("OnUpdate",nil) C_Timer.NewTicker(0.1,function() X1:SetAlpha(GetTotemDuration(2):EvaluateRemainingDuration(CV)) end,600)
```

In combat with an Earth totem: `X1` should be invisible until 10 s remain, then visible. Confirms the "expiring soon" glow needs no Lua knowledge of the time.

**T9. Per-spell secrecy overrides for Forever's totems.**

```
/run for _,id in ipairs({3599,8071,5394,8512,5730,2484,8177,66842}) do print(id,C_Secrets.ShouldTotemSpellBeSecret(id),C_Secrets.GetSpellCastSecrecy(id),C_Secrets.GetSpellCooldownSecrecy(id)) end
```

Run in combat. Secrecy levels: 0 never, 1 always, 2 contextual. Any totem showing `false` / 0 is fully readable in combat; any cast secrecy of 1 would break the shadow model for that spell.

**T10. A scanline that rides the fill edge.** Out of combat, after T3 created `B1`:

```
/run local t=B1:GetStatusBarTexture() L1=L1 or B1:CreateTexture(nil,"OVERLAY") L1:SetColorTexture(1,1,1,1) L1:SetHeight(2) L1:SetPoint("BOTTOMLEFT",t,"TOPLEFT") L1:SetPoint("BOTTOMRIGHT",t,"TOPRIGHT")
```

Then in combat feed `B1` (T3 line 3). The white line should travel with the fill edge. Also try setting the anchors *during* combat after the bar has taken a secret duration: an error there means anchors must be set up beforehand.

### Other open points

1. **Whether a Call's per-totem results are distinguishable in combat when the preset snapshot is stale.** No source covers it. Follows from T5 (iv).
2. **Encounter edges.** Whether totem data stays secret while the player is dead or out of combat during an active encounter. Predicate text says yes; T1 step (5).
3. **Totemic Call / Totemic Projection.** Spell ID 437009 and its "slot updates are totems landing" behaviour come only from ShamanPower's comments. Not on the wiki pages I read.
4. **`GetActionInfo` on preset slots in combat.** ShamanPower guards it as possibly secret; I did not find its doc entry. Check with `/run print(issecretvalue((select(2,GetActionInfo(133)))))` in combat.
5. **StatusBar `Radial` render mode** as an alternative sweep. Documented, not seen used.
6. **What the earlier report said that I could not support:** "Cooldown:SetCooldown ... accept[s] secrets". The Forever docs and Blizzard's 12.0.1 note say the opposite for addon code; treat that line of the earlier notes as wrong.
