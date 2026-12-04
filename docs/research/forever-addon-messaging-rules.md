# When does WoW Forever refuse or hide addon messages?

Researched 2026-12-04 against WoW Forever 1.60.1 (Interface 16001; Blizzard UI source build 1.60.1.71139). Nothing here was run in a game client. Every claim is tagged:

- **CONFIRMED**: I read it on the cited source (file or raw wiki text, not a summary).
- **UNVERIFIED**: inferred, taken from a secondary source, or dependent on runtime behaviour nobody has documented.

Local copies of everything cited are under `<research-downloads>/dl-messaging/` (`uisrc-forever-full/`, `wiki/`, `ace3/`, `bigwigs/`, `misc/`, `bir/`) and the earlier `scratchpad/dl/shamanpower/repo`.

---

## Answer

1. **When sends are refused.** Addon messages are refused while the client is in *chat messaging lockdown*. Blizzard's documentation defines that as: an encounter, challenge-mode run or PvP match restriction is in effect, on a communication-restricted map such as a dungeon or raid. Blizzard's own October 2025 note says the rule was relaxed from "the whole time you are inside an instance" to "only while a boss encounter is in progress, a Mythic+ run is active, or a PvP match is active". So on Forever: **boss fights in dungeons and raids, and active battleground/arena matches. Not the whole instance, and not ordinary combat** (trash, open world). That last part is the documented rule; the "not the whole instance" half has not been observed in a Forever raid by anyone I could read (raids open 2026-12-09) and needs the in-game check in the last section.
2. **What the sender is told.** Only the return value. `C_ChatInfo.SendAddonMessage` returns `Enum.SendAddonMessageResult`; `11 = AddOnMessageLockdown`, `3 = AddonMessageThrottle`, `0 = Success` (which means "queued by the client", not "delivered"). There is no event for a refused send. The client does not queue and resend a refused message; it is gone.
3. **Received messages.** In the Forever API documentation, `CHAT_MSG_ADDON` and `CHAT_MSG_ADDON_LOGGED` carry **no** secret-value flag, unlike nearly every ordinary chat event (`CHAT_MSG_PARTY`, `CHAT_MSG_RAID`, `CHAT_MSG_WHISPER`...), which are secret during lockdown. So a received addon message is plain data. What is not documented is whether a client that is itself in lockdown receives addon messages at all; one maintained library's comment implies it does not.
4. **Throttle.** Per prefix: a burst of 10 messages, refilling at 1 per second, on every chat type; whispers outside instances are exempt. Blizzard's own Forever code uses the same 10 / 1-per-second bucket.
5. **Channels.** `PARTY`, `RAID` (falls back to `PARTY` outside a raid), `INSTANCE_CHAT`, `WHISPER`, `GUILD` and `OFFICER` are documented for both client families and are what shipping Forever addons use. Lockdown appears to block all of them alike. `CHANNEL` vs `SAY`/`YELL` on Forever is unconfirmed and irrelevant to raid sync.
6. **How shipping addons recover.** Check `C_ChatInfo.InChatMessagingLockdown()` before sending; if locked, keep the latest state and mark it unsent; listen for `ADDON_RESTRICTION_STATE_CHANGED`, then re-check the lockdown and resend a full snapshot. ShamanPower (Forever) and LibSpecialization (Forever) both do this. BigWigs simply drops on result 11.
7. **Libraries.** Current ChatThrottleLib (v32) and AceComm-3.0 (minor 14) handle the per-prefix throttle by holding and retrying. They do **not** handle lockdown: a message refused with result 11 is dropped, and the only notice is the optional send callback.
8. **Logged variant.** `SendAddonMessageLogged` exists on Forever with the same signature. It is for user-written text that Blizzard may need to review. It does not matter for assignment data, and nothing suggests it is exempt from lockdown.

---

## Detail

### 1. When `SendAddonMessage` fails

#### 1.1 Chat messaging lockdown

| Claim | Status | Source |
|---|---|---|
| Blizzard's definition of the lockdown predicate, in the Forever build: "Guarded APIs and events produce secret values when encounter, challenge mode, or PvP match addon restrictions are in effect, and when the player is on a communication-restricted map such as a dungeon or raid." (predicate `SecretInChatMessagingLockdown`) | CONFIRMED | https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/SecretPredicatesDocumentation.lua (lines 64-68); same wording at https://warcraft.wiki.gg/wiki/Secret_Values |
| Blizzard, 2025-10-11, "Addon communications and chat access": "The ability to send addon messages and read chat is currently restricted entirely while inside an instance. This has been relaxed to only apply when any of the following are true: A mythic keystone run has started and not yet completed. A PvP match has started and not yet completed. An instance encounter is in progress." | CONFIRMED (wiki transcription of a Blizzard post on the WoWUIDev Discord; I could not open the Discord original) | https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes/notes (section "Upcoming Restriction Changes (Week 3 and later)", "Coming in Alpha 3") |
| The original, stricter rule (the one that was relaxed): "While in an instance, chat messages will be sent to Lua as Secret Values, and addons are not allowed to send communications to other players (either through addon comms or regular chat)." | CONFIRMED (same transcription) | https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes/notes |
| These restrictions apply on Forever: "The addon disarmament changes introduced in Midnight, including secrets, will also be active in Forever." (Blizzard, 2026-09-15) | CONFIRMED (wiki transcription) | https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes/notes |
| `C_ChatInfo.InChatMessagingLockdown()` exists on Forever and "Returns true if API security restrictions regarding chat messaging are in effect." One boolean return (a second `lockdownReason` return was removed in 12.0.5). | CONFIRMED | https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/ChatInfoDocumentation.lua (lines 292-301); https://warcraft.wiki.gg/wiki/API_C_ChatInfo.InChatMessagingLockdown ; listed in https://github.com/Ketho/BlizzardInterfaceResources/blob/forever/Resources/GlobalAPI.lua |
| Restriction types on Forever: `Enum.AddOnRestrictionType` 0 Combat, 1 Encounter ("actively participating in an instance encounter"), 2 ChallengeMode, 3 PvPMatch ("in an active and incomplete PvP match"), 4 Map ("on a map that applies addon restrictions"), 5 Chat ("in a state where addon chat communications are restricted"; added 12.0.5). | CONFIRMED | https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/RestrictedActionsConstantsDocumentation.lua ; https://warcraft.wiki.gg/wiki/Enum.AddOnRestrictionType |
| Combat alone (type 0) is not part of the chat lockdown definition, so addon messages should work during trash and open-world combat. | UNVERIFIED (follows from the predicate text and the 2025-10-11 note; not observed) | same two sources as rows 1 and 2 |
| Being inside a dungeon or raid without an encounter running does not lock chat. | UNVERIFIED (follows from the 2025-10-11 note. The predicate sentence can also be read as "encounter/M+/PvP, *or* on a restricted map", which would mean the whole instance. The relaxation note, and the fact that ShamanPower and BigWigs exchange data inside instances between pulls, argue against that reading) | as above |
| A shipping Forever addon describes the observed behaviour as "WoW: Forever's chat lockdown (instance fights) refuses every addon message", and its changelog (v3.0.0, 2026-09-25, during the Forever beta) says: "Assignments, twisting and Earth Shield targets set while the game blocks addon messages (Forever instance fights) are sent to that group once it lifts, instead of never". | CONFIRMED as that author's statements. "Instance fights" is not precise about boss vs trash. | `scratchpad/dl/shamanpower/repo/ShamanPower.lua` lines 19416-19421; `scratchpad/dl/shamanpower/repo/CHANGELOG.md` line 817 |
| DBM treats Forever the same as retail here: its restriction check runs when `private.isRetail or private.isForever` and blocks its own group, whisper and guild sends when `C_ChatInfo.InChatMessagingLockdown()` is true. | CONFIRMED | https://github.com/DeadlyBossMods/DeadlyBossMods/blob/master/DBM-Core/DBM-Core.lua (`DBM:MidRestrictionsActive`, ~line 485); https://github.com/DeadlyBossMods/DeadlyBossMods/blob/master/DBM-Core/modules/AddonComms.lua (lines 101-167) |
| Lockdown blocks every chat type (`PARTY`, `RAID`, `INSTANCE_CHAT`, `WHISPER`, `GUILD`), not only group channels. | UNVERIFIED. No Blizzard text breaks it down by chat type. DBM and LibSpecialization both skip `GUILD` and `WHISPER` sends in lockdown; a third-party tester addon's page says "SendAddonMessage silently dropped on PARTY/RAID/WHISPER". | DBM as above; https://github.com/BigWigsMods/LibSpecialization/blob/master/LibSpecialization/LibSpecialization.lua (lines 611-616, 684); https://www.curseforge.com/wow/addons/addon-restriction-tester (secondary) |
| World bosses and other outdoor encounters do not lock chat (the definition needs a "communication-restricted map"). | UNVERIFIED (reading of the predicate) | SecretPredicatesDocumentation.lua as above |
| Mythic+ (ChallengeMode) does not exist on Forever, so that trigger never fires there. | UNVERIFIED (I did not check Forever's feature list) | - |
| The lockdown can be forced for testing with the CVar `addonChatRestrictionsForced` ("If true, force the client into the chat lockdown state. This is provided for addon author testing and will not persist across client restarts."). It exists on Forever with default 0. Sibling CVars: `addonEncounterRestrictionsForced`, `addonPvPMatchRestrictionsForced`, `addonMapRestrictionsForced`, `addonCombatRestrictionsForced`, `addonChallengeModeRestrictionsForced`. | CONFIRMED | https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes ; https://github.com/Ketho/BlizzardInterfaceResources/blob/forever/Resources/CVars.lua (lines 19-28) |
| An addon must not set those CVars itself: a tainted write taints Blizzard frames that later read the restriction state. Type `/console addonChatRestrictionsForced 1` by hand. | CONFIRMED as ShamanPower's author's warning; not independently verified | `scratchpad/dl/shamanpower/repo/ShamanPower.lua` lines 1760-1765 |
| There is a separate realm-level switch: `C_ChatInfo.AreOutgoingAddonChatMessagesRestricted()`: "Returns false if addons are allowed to send outgoing chat messages. This is controlled on a realm-by-realm basis (tournament realms allow it), and the ability for addons to receive comms is controlled separately." Blizzard's own tournament broadcaster only loads when it returns false. | CONFIRMED (text and usage). What it returns on a normal Forever realm, and exactly what it gates, is UNVERIFIED. My reading: it says whether the lockdown regime applies on this realm at all. | ChatInfoDocumentation.lua lines 10-19; https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_Game/Mainline/EventImplementation.lua line 921 |

#### 1.2 Other ways a send fails

| Claim | Status | Source |
|---|---|---|
| Signature on Forever: `result = C_ChatInfo.SendAddonMessage(prefix, message [, chatType [, target]])`. `chatType` defaults to party. Documented as `SecretArguments = "NotAllowed"`: passing a secret value as any argument is not permitted. | CONFIRMED | ChatInfoDocumentation.lua lines 515-533 |
| Prefix at most 16 characters; message at most 255 characters, any byte except NUL. Receivers must call `C_ChatInfo.RegisterAddonMessagePrefix(prefix)`; registration does not survive `/reload`. | CONFIRMED | https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage ; https://warcraft.wiki.gg/wiki/API_C_ChatInfo.RegisterAddonMessagePrefix |
| `RegisterAddonMessagePrefix` returns `Enum.RegisterAddonMessagePrefixResult`: 0 Success, 1 DuplicatePrefix, 2 InvalidPrefix, 3 MaxPrefixes. | CONFIRMED | https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/ChatConstantsDocumentation.lua lines 132-144 |
| Trial and veteran accounts cannot send addon messages on Forever ("Trial accounts can no longer send addon messages", Forever beta 4, 2026-10-08). | CONFIRMED (wiki transcription of Blizzard notes). The result code such an account gets is UNVERIFIED. | https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes/notes ; https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage |
| Sending too much across several prefixes at once can disconnect the client. | CONFIRMED (wiki statement) | https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage |

### 2. What the sender is told

| Claim | Status | Source |
|---|---|---|
| `Enum.SendAddonMessageResult` on Forever: 0 Success, 1 InvalidPrefix, 2 InvalidMessage, 3 AddonMessageThrottle, 4 InvalidChatType, 5 NotInGroup, 6 TargetRequired, 7 InvalidChannel, 8 ChannelThrottle, 9 GeneralError, 10 NotInGuild, 11 AddOnMessageLockdown, 12 TargetOffline. | CONFIRMED | ChatConstantsDocumentation.lua lines 146-167; https://warcraft.wiki.gg/wiki/Enum.SendAddonMessageResult (11 and 12 added in 12.0.0) |
| The result says only whether the client queued the message: "This does not mean that the message has yet been sent, and may still be subject to any server-side throttling." | CONFIRMED | https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage |
| A send during lockdown returns 11 immediately. | UNVERIFIED in a client, but three shipping codebases are written to that: BigWigs special-cases `result ~= 11 -- AddOnMessageLockdown`, ShamanPower's diagnostic prints "11 = AddOnMessageLockdown", ChatThrottleLib passes the code to its callback. One secondary page says the message is "silently dropped by the server" instead. | https://github.com/BigWigsMods/BigWigs/blob/master/Core/PluginPrototype.lua lines 244-254; `scratchpad/dl/shamanpower/repo/SPCompat.lua` line 2292; https://www.curseforge.com/wow/addons/addon-restriction-tester |
| No event reports a refused addon message. The ChatInfo event list has none; `CHAT_REGIONAL_SEND_FAILED` and `NOTIFY_CHAT_SUPPRESSED` belong to ordinary chat. | CONFIRMED (absence in the documented event list; their use is in Blizzard's chat frame only) | ChatInfoDocumentation.lua, Events section; https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ChatFrameBase/Mainline/ChatFrameOverrides.lua lines 26-27, 257-261 |
| The client does not hold a refused message and send it later. | UNVERIFIED as client behaviour, but every addon read treats it so (ShamanPower built a hold queue because assignments were otherwise "never" sent). | `scratchpad/dl/shamanpower/repo/CHANGELOG.md` line 817 |
| `ADDON_RESTRICTION_STATE_CHANGED(type, state)`: "Fired when the state of an addon restriction type is changing. This event is sequenced such that it will always be fired before a restriction becomes active, or after it is deactivated." States: 0 Inactive, 1 Activating ("about to become active, but won't be enforced until event dispatch has completed"), 2 Active. | CONFIRMED | https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/RestrictedActionsDocumentation.lua lines 96-107; RestrictedActionsConstantsDocumentation.lua |
| `C_RestrictedActions.IsAddOnRestrictionActive(type)` "Will always return false during dispatch of ADDON_RESTRICTION_STATE_CHANGED." `C_RestrictedActions.GetAddOnRestrictionState(type)` returns the three-way state. | CONFIRMED | RestrictedActionsDocumentation.lua lines 28-69 |
| Blizzard on timing: "The timing of these events is similar to PLAYER_REGEN_DISABLED and PLAYER_REGEN_ENABLED - they will always fire the immediate moment before a restriction activates, or after it deactivates." | CONFIRMED (wiki transcription) | https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes/notes ("Coming in Beta 4") |
| The event fires with `type = 5` (Chat) when chat lockdown starts and ends. | UNVERIFIED. The type exists and the event is documented per type, but ShamanPower's author hedges ("the lockdown may end with an encounter rather than with its own Chat restriction") and LibSpecialization ignores the type and just re-checks `InChatMessagingLockdown()` on every firing. | `scratchpad/dl/shamanpower/repo/SPCompat.lua` lines 1361-1365; LibSpecialization.lua lines 838-842 |

### 3. Received messages (`CHAT_MSG_ADDON`)

| Claim | Status | Source |
|---|---|---|
| Payload on Forever: `prefix, text, channel, sender, target, zoneChannelID, localID, name, instanceID`. | CONFIRMED | ChatInfoDocumentation.lua lines 800-818; https://warcraft.wiki.gg/wiki/CHAT_MSG_ADDON |
| `CHAT_MSG_ADDON`, `CHAT_MSG_ADDON_LOGGED` and `BN_CHAT_MSG_ADDON` are **not** flagged `SecretInChatMessagingLockdown` in the Forever documentation. In the same file about 80 other entries are flagged, including `CHAT_MSG_PARTY`, `CHAT_MSG_RAID`, `CHAT_MSG_RAID_LEADER`, `CHAT_MSG_INSTANCE_CHAT`, `CHAT_MSG_WHISPER`, `CHAT_MSG_GUILD`, `CHAT_MSG_SAY`, `CHAT_MSG_SYSTEM`; elsewhere `READY_CHECK`, `GUILD_MOTD`, `START_PLAYER_COUNTDOWN`, `UnitIsAFK`, `UnitIsDND` are flagged too. | CONFIRMED (I listed every flagged entry in the build's generated docs) | `scratchpad/dl-messaging/uisrc-forever-full/wow-ui-source-forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/` (ChatInfo, PartyInfo, GuildInfo, Unit, Club, Calendar, LFGListInfo, VoiceChat, RaidMarkers, WorldStateInfo documentation files) |
| So addon-message arguments do not arrive as secret values in any state. | UNVERIFIED in a client; it is what the documentation says. Supporting evidence: BigWigs, LibSpecialization, AceComm and ShamanPower all compare `prefix`, `channel` and `text` directly with no guard, which would be a Lua error on a secret value, and all four ship on Forever. Counter-evidence: DBM returns early `if self:issecretvalue(msg)` in its `CHAT_MSG_ADDON` handler (after comparing prefix and channel unguarded), which may be left over from the Midnight alpha. | https://github.com/BigWigsMods/BigWigs/blob/master/Loader.lua lines 1744-1771; LibSpecialization.lua lines 770-776; https://github.com/WoWUIDev/Ace3/blob/master/AceComm-3.0/AceComm-3.0.lua (OnEvent); `scratchpad/dl/shamanpower/repo/ShamanPower.lua` lines 19720-19732; DBM AddonComms.lua lines 971-981 |
| Ordinary group chat is hidden from addons during lockdown ("WoW: Forever hides party / raid chat from addons while C_ChatInfo.InChatMessagingLockdown() is true (the event payload is secret), and SendChatMessage is restricted then too"). So chat is not a fallback transport. | CONFIRMED in the documentation flags; the quoted sentence is ShamanPower's author's | docs as above; `scratchpad/dl/shamanpower/repo/ShamanPowerAnnounce.lua` lines 11-13 |
| Receiving is controlled separately from sending ("the ability for addons to receive comms is controlled separately"). | CONFIRMED (Blizzard doc text) | ChatInfoDocumentation.lua line 13 |
| A client that is in lockdown does not receive addon messages sent by others (they are lost, not delivered late). | UNVERIFIED. Implied by a comment in LibSpecialization, which resends "in case we requested group data a millisecond too early, and not everyone in the group was out of chat lockdown to hear our request". | LibSpecialization.lua lines 643-648 |
| Sender names on Forever are two-part ("First Surname", joined with a space) with no realm; `UnitName(unit)` returns the two parts separately. Blizzard's helper is `NameUtil.GetUnmodifiedUnitFullName(unit)`. | CONFIRMED for the helper (Blizzard source) and for LibSpecialization building its own name that way under `RegionalUniqueNamesEnabled()`. "Addon message senders carry the whole First Surname" is ShamanPower's author's statement. | https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_FrameXMLUtil/Camelot/NameUtil.lua ; LibSpecialization.lua lines 575-580; `scratchpad/dl/shamanpower/repo/SPCompat.lua` lines 1287-1303 |

### 4. Throttle

| Claim | Status | Source |
|---|---|---|
| "Communications on all chat types are subject to a per-prefix throttle." Each prefix has an allowance of 10 messages; each send costs 1; at zero, sends fail with `AddonMessageThrottle`; the allowance regains 1 per second up to 10. "This restriction does not apply to whispers outside of instanced content." "All numbers provided above are the default values, however these can be dynamically reconfigured by the server at any time." | CONFIRMED (wiki) | https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage |
| Blizzard's own addon-message sender in the Forever UI source uses exactly that bucket: `MAX_TOKENS = 10`, `REFILL_RATE = 1`, with a queue in which a newer message replaces a waiting one that has the same key. | CONFIRMED | https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_CooldownBroadcaster/MessageQueue.lua |
| The 10 / 1-per-second numbers are what the live Forever servers enforce today. | UNVERIFIED (server-configurable) | - |
| ShamanPower hit this limit in practice: answering each data request by whisper meant "~35 whispers ... which stalled that shaman's messages - raid calls included - for half a minute". It now answers with one group broadcast after a random 0.5-2 s delay. | CONFIRMED as the author's account | `scratchpad/dl/shamanpower/repo/ShamanPower.lua` lines 19288-19300 |

### 5. Channels for a party and a raid

| Claim | Status | Source |
|---|---|---|
| Documented chat types: `PARTY`; `RAID` ("If not in a raid group, the message will instead be sent on the PARTY chat type"); `INSTANCE_CHAT` ("grouped players in instanced content such as dungeons, raids and battlegrounds"); `GUILD`; `OFFICER`; `WHISPER` (target = player name; same or connected realm). All six are marked available on both retail and Classic. | CONFIRMED | https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage |
| `CHANNEL` is retail-only and `SAY`/`YELL` Classic-only in the wiki table. Forever is in the Mainline family, so the retail column probably applies. | UNVERIFIED for Forever | same page |
| On Forever, ShamanPower sends on `PARTY`/`RAID`/`INSTANCE_CHAT`/`WHISPER`; BigWigs and LibSpecialization on `RAID` (relying on the party fallback) and `INSTANCE_CHAT`; LibSpecialization and DBM also on `GUILD`. | CONFIRMED (source of addons that list Interface 16001) | ShamanPower.lua lines 19464-19481; BigWigs Loader.lua line 1794; LibSpecialization.lua lines 584-588 |
| Blizzard's own channel choice for a group broadcast: `RAID` if `IsInRaid()`, else `PARTY`; switch to `INSTANCE_CHAT` when `IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and not IsInGroup(LE_PARTY_CATEGORY_HOME)`. | CONFIRMED | https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_CooldownBroadcaster/Blizzard_CooldownBroadcaster.lua lines 146-152 |
| Whether Forever has instance-category groups at all (dungeon finder, cross-realm battlegrounds). | UNVERIFIED | - |
| A whisper to a two-part Forever name works when the target is given as "First Surname". | UNVERIFIED (ShamanPower does whisper on Forever, so some form works) | ShamanPower.lua line 19477 |

### 6. How shipping addons recover

**ShamanPower 3.0.9.21 (Forever, 2026-11-29)** - the closest match to what Shamster needs. CONFIRMED by reading `scratchpad/dl/shamanpower/repo/ShamanPower.lua` lines 19410-19586 and `SPCompat.lua` lines 1352-1371 and 1611-1640.

- Before sending it calls `C_ChatInfo.InChatMessagingLockdown()` (wrapped in `pcall`). If locked and in a group it does not send, sets a `sendRefused` flag, and for assignment-type messages stores them in a hold list (maximum 20). A newer message for the same thing replaces the held one, so each setting goes out once.
- It registers `ADDON_RESTRICTION_STATE_CHANGED` and `PLAYER_REGEN_ENABLED`. On a deactivation (`state == 0`) it does not query during the event; it re-checks the lockdown 0.5 s and 2.5 s later, and 2.5 s after combat ends. The author's reason: queries answer "not active" during the dispatch even if another restriction is still on.
- When the lockdown is found lifted it resumes its queue, sends the held messages, and broadcasts a fresh full-state message (`SELF`).
- Held messages belong to the group they were made in; `GROUP_JOINED`/`GROUP_LEFT` drops them.
- It runs its own 10-burst / 1-per-second queue in front of ChatThrottleLib. The stated reason, "ChatThrottleLib only paces by bytes", is out of date for the copy it bundles (see section 7), though a proactive count still avoids ever getting result 3.
- It does not pass a callback to ChatThrottleLib, so a message already queued in the library when a fight starts is lost without notice.

**LibSpecialization r32 (BigWigsMods; runs on Forever via `WOW_PROJECT_ID == 18`; last commit 2026-11-24).** CONFIRMED by reading https://github.com/BigWigsMods/LibSpecialization/blob/master/LibSpecialization/LibSpecialization.lua lines 583-760 and 815-842.

- If `InChatMessagingLockdown()` is true when it wants to send, it registers `ADDON_RESTRICTION_STATE_CHANGED` and sends nothing.
- On each firing of that event it checks `InChatMessagingLockdown()`; once false it unregisters and re-requests the group's data, plus one follow-up request about 3 s later for members who were still locked.
- On results 3, 8 or 9 it retries after 3 s, up to 5 times.

**BigWigs (master; TOC lists 16001).** CONFIRMED: calls `C_ChatInfo.SendAddonMessage` directly; retries after 1-3 s on results 3, 8, 9; silently accepts 11 (no resend); refuses `/pull` when `IsEncounterInProgress() or InChatMessagingLockdown()`. https://github.com/BigWigsMods/BigWigs/blob/master/Loader.lua lines 1709-1722, 1791-1803; `Core/PluginPrototype.lua` lines 228-262; `Plugins/Pull.lua` lines 511-516.

**DBM (master).** CONFIRMED: does not send at all while `InChatMessagingLockdown()` is true; no resend. AddonComms.lua lines 101-167.

### 7. AceComm-3.0 and ChatThrottleLib on current versions

Read from https://github.com/WoWUIDev/Ace3 master (`Ace3.toc` lists Interface 16001; latest release r1403, 2026-08-12): `AceComm-3.0/ChatThrottleLib.lua` is `CTL_VERSION = 32`, `AceComm-3.0/AceComm-3.0.lua` is minor 14. ShamanPower bundles the same two versions.

| Claim | Status | Source |
|---|---|---|
| Per-prefix throttle is handled. A send that returns `AddonMessageThrottle` (3) is kept; its queue is moved to a "blocked" ring and retried about every 0.35 s, in order. Queues are keyed by prefix by default. Added in the r1341 release (2024-05-08, "Updated ChatThrottleLib for new chat throttling in WoW 4.4.0 and 10.2.7+"). | CONFIRMED | ChatThrottleLib.lua lines 380-382, 396-433, 462-469, 592-628; https://github.com/WoWUIDev/Ace3/blob/master/changelog.txt |
| It does this reactively (send, get refused, retry). It does not count 10 / 1 per second itself; its own pacing is by bytes (`MAX_CPS = 800`, `BURST = 4000`). | CONFIRMED | ChatThrottleLib.lua lines 60-63, 315-339 |
| Lockdown is **not** handled. Only result 3 counts as "throttled". Any other non-success result, including 11 (lockdown), 8 (ChannelThrottle) and 9 (GeneralError), removes the message from the queue for good. During a fight the whole queue drains into refusals. | CONFIRMED | ChatThrottleLib.lua lines 380-382, 403-431 |
| The caller can learn of it only through the optional callback: ChatThrottleLib calls `callbackFn(callbackArg, didSend, sendResult)` per message, where `sendResult` is the enum value. | CONFIRMED | ChatThrottleLib.lua lines 427-430, 607-609 |
| Through AceComm's `SendCommMessage(prefix, text, distribution, target, prio, callbackFn, callbackArg)` the callback receives `(callbackArg, bytesSentSoFar, totalBytes, fourth)`. By my reading of the wrapper, `fourth` is ChatThrottleLib's boolean `didSend`, and the enum code does not reach the caller. | CONFIRMED by reading the two functions; not run | AceComm-3.0.lua, `SendCommMessage` (`ctlCallback`); ChatThrottleLib.lua line 429 |
| AceComm splits text over 255 bytes into parts. If lockdown starts mid-message the remaining parts are dropped and the receiver gets an incomplete message. | CONFIRMED that parts are independent sends with no resend; the consequence is inference | AceComm-3.0.lua, `SendCommMessage` |
| The only Midnight-specific change in the library is v32 (2026-08-05), "Ignore secret values in ChatThrottleLib hooks": its traffic-measuring hooks skip secret text. Changelog: "Fixed errors from secrets during chat lockdown". Nothing about holding or resending. | CONFIRMED | https://github.com/WoWUIDev/Ace3/commit/d96aeae0 ; changelog.txt (r1403) |
| ChatThrottleLib clamps output hard for 5 s after `PLAYER_ENTERING_WORLD` (login, zoning into the raid). | CONFIRMED | ChatThrottleLib.lua lines 321-324, 436-443 |

### 8. `SendAddonMessageLogged`

| Claim | Status | Source |
|---|---|---|
| Exists on Forever, same arguments, also `SecretArguments = "NotAllowed"`. "Intended for plain text payloads; logged and throttled." Its result is nilable. Receivers get `CHAT_MSG_ADDON_LOGGED` with the same payload. | CONFIRMED | ChatInfoDocumentation.lua lines 534-552, 819-836 |
| Purpose: "Addons transmitting user-generated content should use this API so recipients can report violations of the Code of Conduct." The message must be plain text; one containing unsupported non-printable characters fails silently. | CONFIRMED (wiki) | https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage |
| It is refused during lockdown like the normal call. | UNVERIFIED. DBM applies the same lockdown gate to its logged sends, and nothing suggests an exemption. | DBM AddonComms.lua lines 101-113 |
| ChatThrottleLib v32 supports it (`ChatThrottleLib:SendAddonMessageLogged`); AceComm's `SendCommMessage` always uses the unlogged call. | CONFIRMED | ChatThrottleLib.lua lines 645-656; AceComm-3.0.lua |

---

## Design consequences for syncing assignments

These follow from the findings above. Items that rest on an UNVERIFIED finding say so.

**When sync can happen**

1. Sync whenever `C_ChatInfo.InChatMessagingLockdown()` is false. By the documented rule that includes being inside the raid between pulls and during trash. It excludes boss encounters and active battleground matches. Until the "not the whole instance" check below has been run in a Forever raid, also make sure everything is synced *before* zoning in: push on group join, on roster change, and on ready check.
2. Treat the pull as a hard cut-off. Nothing sent after the encounter starts will arrive, and other clients may not hear anything either. Assignments are effectively frozen at pull, which matches the fact that the addon cannot rewrite its secure cast buttons in combat anyway.
3. Do not look for another transport during a fight. Group chat is unreadable by addons in lockdown, `SendChatMessage` is restricted, and Blizzard has closed each side channel addon authors found (AFK/DND flags, pings, ready checks, notes, calendar).

**Sending**

4. One prefix, 16 characters or fewer (for example `Shamster`), registered at load (registration is lost on `/reload`).
5. Channel: `RAID` for a home group (it falls back to `PARTY`), `INSTANCE_CHAT` when `IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and not IsInGroup(LE_PARTY_CATEGORY_HOME)`. Broadcast to the group; avoid per-player whispers (they exhausted ShamanPower's allowance).
6. Send path: a small outbox owned by the addon that calls `C_ChatInfo.SendAddonMessage` directly and reads the result. Keep a 10-token bucket refilling 1 per second; keep at most one pending message per key (newest wins). Handle results: `0` done; `3`, `8`, `9` keep and retry after a second or more; `11` keep, mark "unsynced", wait for unlock; `5` (not in group) drop; anything else drop and log. This is about 60 lines and is what Blizzard's own `MessageQueue.lua` does. Using AceComm instead is workable only with the send callback wired up, because the library drops lockdown refusals; calling the API directly is simpler for traffic this small.
7. Build payloads only from the addon's own assignment model. Never put a value read from a combat API into a message: the send functions reject secret arguments.
8. Use `SendAddonMessageLogged` only if the addon ever shares free text typed by a player (a note field). Assignment data uses the normal call.

**Protocol**

9. Every message is a complete snapshot that fits in one 255-byte message, with a revision number and the author. Receivers keep the highest revision. No multi-part messages and no deltas, so a lost message never leaves a half-applied state.
10. Add a tiny "my revision is N" announcement. Send it on group join, after every unlock, and on ready check. Anyone holding an older revision asks for the snapshot; anyone holding a newer one sends it. This repairs members who were locked, zoning, reloading or offline when the snapshot went out.
11. Jitter replies by a random 0.5-2 s and let one broadcast answer any number of requests, so five shamans do not all answer at once.

**Recovering after a refusal**

12. Before each send, check `InChatMessagingLockdown()`. If true, do not send; set a "dirty" flag.
13. Register `ADDON_RESTRICTION_STATE_CHANGED`, `PLAYER_REGEN_ENABLED` and `ENCOUNTER_END`. On any of them (for the restriction event, when `state == 0`), schedule a check about 0.5 s later and a second about 2.5 s later rather than querying inside the handler. If the lockdown is off and the dirty flag is set, send the revision announcement and the snapshot.
14. Drop pending messages on `GROUP_LEFT`/`GROUP_JOINED`, so a held snapshot is never sent to a different group.

**Receiving**

15. In the `CHAT_MSG_ADDON` handler compare the prefix first and return. Add `if issecretvalue and issecretvalue(text) then return end` before parsing: the documentation says it cannot be secret, the guard costs nothing, and DBM carries the same one.
16. Accept only `PARTY`, `RAID`, `INSTANCE_CHAT` (and `WHISPER` if used). Check that the sender is in the group and is allowed to assign (leader or assistant, or whatever rule the addon adopts) before applying.
17. Match senders to the roster by full two-part name on Forever (`NameUtil.GetUnmodifiedUnitFullName(unit)`), after `Ambiguate(sender, "none")`.

**What the player sees**

18. Show sync state plainly: "synced", "not synced - will send after the fight", "cannot sync (trial account / not in group)". A change made during an encounter is local and pending; say so at the point of change.
19. A trial or veteran account can receive but not send. Treat any persistent non-zero result as "cannot sync" rather than retrying forever.

**Testing**

20. Rehearse solo with `/console addonChatRestrictionsForced 1` typed by hand (never `SetCVar` from the addon). Unit-test the outbox with a stub `SendAddonMessage` that returns 0, 3 and 11 on demand.

---

## Could not confirm / needs an in-game check

None of the following can be settled from documents. Each test is one chat line (all are under the 255-character limit); they are untested. Run test A once per session first. Tests need a party or raid; several need a second player. `SHMT` is a throwaway prefix. Result codes: 0 success, 3 throttled, 4 invalid chat type, 5 not in group, 10 not in guild, 11 lockdown.

**A. Listener (run first; prints whether each received argument is secret)**

```
/run C_ChatInfo.RegisterAddonMessagePrefix("SHMT")local f=CreateFrame("Frame")f:RegisterEvent("CHAT_MSG_ADDON")f:SetScript("OnEvent",function(_,_,p,m,c,s)local i=issecretvalue if i(p)or p=="SHMT"then print("RX",i(p),i(m),i(c),i(s),not i(m)and m)end end)
```

**B. State probe (lockdown flag, realm switch, the six restriction types)**

```
/run local R,C,t=C_RestrictedActions,C_ChatInfo,{}for i=0,5 do t[#t+1]=i..":"..tostring(R.IsAddOnRestrictionActive(i))end print("lock",C.InChatMessagingLockdown(),"outRestr",C.AreOutgoingAddonChatMessagesRestricted(),table.concat(t," "))
```

**C. Send probe (group channels and guild)**

```
/run local C=C_ChatInfo local function s(c)return C.SendAddonMessage("SHMT",c,c)end print("lock",C.InChatMessagingLockdown(),"PARTY",s("PARTY"),"RAID",s("RAID"),"INSTANCE_CHAT",s("INSTANCE_CHAT"),"GUILD",s("GUILD"))
```

**D. Whisper probe (target a player first)**

```
/run local n=NameUtil.GetUnmodifiedUnitFullName("target")print(n,"lock",C_ChatInfo.InChatMessagingLockdown(),"WHISPER",C_ChatInfo.SendAddonMessage("SHMT","w","WHISPER",n))
```

**E. Event logger (which restriction events fire, and the lockdown flag at that moment)**

```
/run local f=CreateFrame("Frame")for _,e in ipairs{"ADDON_RESTRICTION_STATE_CHANGED","ENCOUNTER_START","ENCOUNTER_END"}do f:RegisterEvent(e)end f:SetScript("OnEvent",function(_,e,a,b)print(GetTime(),e,a,b,C_ChatInfo.InChatMessagingLockdown())end)
```

| # | Open question | Test | Expected if the documented rule holds |
|---|---|---|---|
| 1 | Is chat locked for the whole dungeon/raid instance, or only during boss encounters? **The most important one; repeat it in a raid after 2026-12-09.** | Zone into a dungeon and a raid with a group. Out of combat, run B then C. | B prints `lock false`, `4:true` (Map), `5:false`. C prints 0 for PARTY/RAID and A prints an `RX` line for your own message. |
| 2 | Do sends work during trash combat inside an instance? | Put C on a macro button; press it while fighting trash. | 0, and an `RX` line. |
| 3 | Does a send during a boss fight return 11 at once, on every chat type? | Press the C macro and the D macro (targeting a party member) during a boss fight. Have D also tried on a friend outside the instance. | `lock true` and 11 for every type. If any type returns 0, note which. |
| 4 | Does a locked client receive addon messages, and are the arguments secret? | With A running on your client, have a second player who is *outside* the instance (same guild, or whispering you with D) send during your boss fight; then again right after the kill. | No `RX` line during the fight (messages lost), or an `RX` line whose first four values are all `false`. Any `true` means the handler must guard with `issecretvalue`. |
| 5 | Which events mark the lockdown starting and ending? Does `type 5` fire? Does a wipe differ from a kill? | Run E before a pull; read the chat log after a kill and after a wipe. | `ADDON_RESTRICTION_STATE_CHANGED 1 1` and/or `5 1` just before `ENCOUNTER_START`; `... 1 0` and/or `5 0` around `ENCOUNTER_END`, printing `false` for the lockdown flag. Note the order and any delay. |
| 6 | Can one last message be sent from inside the "Activating" event (the docs say the restriction is not enforced until the event has been dispatched)? Does it arrive? | Run the line below before a pull; a second player runs A. `/run local f=CreateFrame("Frame")f:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")f:SetScript("OnEvent",function(_,_,t,s)if s==1 then print("flush",t,C_ChatInfo.SendAddonMessage("SHMT","last","PARTY"))end end)` | Prints `flush <type> 0`. Whether the other player's A prints `RX ... last` decides if a pull-time flush is usable. Do not design around it until seen. |
| 7 | Are the throttle numbers 10 and 1 per second on Forever? | In a party, out of combat: `/run local t={}for i=1,15 do t[i]=C_ChatInfo.SendAddonMessage("SHMT","x"..i,"PARTY")end print(table.concat(t," "))` Wait 5 s and run it again. | First run: ten 0s then five 3s. Second run: five 0s then ten 3s. |
| 8 | Are whispers outside instances exempt from the throttle, and inside not? Is "First Surname" the right whisper target? | In the open world, then inside a dungeon: `/run local n=NameUtil.GetUnmodifiedUnitFullName("player")local t={}for i=1,15 do t[i]=C_ChatInfo.SendAddonMessage("SHMT","w"..i,"WHISPER",n)end print(IsInInstance(),table.concat(t," "))` | Outside: fifteen 0s and fifteen `RX` lines. Inside: ten 0s then 3s. A 12 or 9 means the name format is wrong. |
| 9 | Which of `SAY`, `YELL`, `CHANNEL`, `OFFICER` does Forever accept? | `/run for _,c in ipairs{"SAY","YELL","CHANNEL","OFFICER"}do print(c,C_ChatInfo.SendAddonMessage("SHMT","x",c,c=="CHANNEL"and 1 or nil))end` | 4 (InvalidChatType) for unsupported types. Not needed for raid sync. |
| 10 | Does an active battleground match lock chat, and from when (gates opening, or zoning in)? | Run B and C in a battleground before the gates open, during the match, and on the scoreboard. | `lock true` and 11 only while the match is running. |
| 11 | Do world bosses or outdoor "encounters" lock chat? | Run B and C while fighting a world boss in a raid group. | `lock false`, sends return 0. |
| 12 | What does `AreOutgoingAddonChatMessagesRestricted()` return on a normal Forever realm? | Run B anywhere. | `outRestr true` (my reading: the lockdown regime applies on this realm). If `false`, the lockdown may not be enforced on that realm at all. |
| 13 | Does the forced CVar reproduce real lockdown closely enough to test against? | Type `/console addonChatRestrictionsForced 1`, run B and C; then `/console addonChatRestrictionsForced 0` and watch E. | `lock true`, sends return 11; E shows a `5 0` (or other) event when it is turned off. |
| 14 | What result does a trial or veteran account get when sending? | Run C on a trial account in a party. | A non-zero code; record which. |

Also not confirmed, with no in-game test that would settle it from one client:

- The Discord originals of the Blizzard notes quoted here (I read the Warcraft Wiki transcriptions).
- Whether Blizzard has changed any of this in a Forever hotfix since build 71139; the wiki's Forever notes page ends at 2026-10-16 and mentions addon messages only for the trial-account change.
- Whether Forever has Mythic+-style content or instance-category (finder) groups.
- Whether the server silently discards messages that returned 0 when it applies its own throttle (the wiki warns it may).
