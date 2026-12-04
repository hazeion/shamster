# WoW Forever: shaman spells, and who each totem reaches

Research date: 2026-12-04. Client state researched: patch 1.60.1, build 1.60.1.71139 (the newest `wowf` build listed by wago.tools, dated 2026-11-25, and the build in the `forever` branch `version.txt` of Blizzard's UI source). Nothing here was tested in a running game.

Tags: **CONFIRMED** = I read it on the cited source in this session. **UNVERIFIED** = inferred, or from background knowledge, or stated only by an addon author.

## Answer

**Reach is mixed, so a raid totem-assignment window must show party groups.** Seven totems reach the whole raid; every other friendly-effect totem reaches only the shaman's own five-player party.

| Reach | Totems |
|---|---|
| **Whole raid** (party or raid members within 30 yd of the totem) | Strength of Earth, Flametongue Totem, Windfury Totem, Grace of Air, Frost Resistance, Fire Resistance, Nature Resistance |
| **Own party only** (within 30 yd) | Stoneskin, Tremor, Healing Stream, Mana Spring, Mana Tide, Poison Cleansing, Disease Cleansing, Windwall, Grounding |
| **No friendly reach** (hits enemies, or only the shaman) | Earthbind, Stoneclaw, Searing, Magma, Sentry |

- CONFIRMED three ways: Blizzard's notes, the in-game tooltip text, and the client's spell-effect data. They agree for every totem.
- The tooltips of Healing Stream, Mana Spring and Mana Tide say "group members", which is ambiguous. The client data settles it: all three are party area auras.
- UNVERIFIED: that "party" means the shaman's own raid subgroup while in a raid. No Forever source states it; it is how the game has always treated party auras, and ShamanPower is built on it. Needs an in-game check.
- **Fire Nova Totem does not exist.** Blizzard replaced it with a Fire Nova spell (408341, five ranks, level 12) that detonates at the shaman's active Fire totem.
- **Water Shield exists** (408510, Restoration talent, one rank). **Earth Shield is not obtainable** (data rows exist but nothing grants them). **Lightning Shield** has seven ranks (324 to 10432).
- **Totemic Projection no longer exists.** Blizzard renamed it Totemic Call (437009, level 22) in the November 2 notes; it now pulls the totems to the shaman instead of sending them to a targeted spot.
- **Highest known rank:** test a per-spell rank list, highest ID first, with `C_SpellBook.IsSpellKnown` or `C_SpellBook.IsSpellInSpellBook`. Do not rely on the globals `IsPlayerSpell` / `IsSpellKnown`: on this client they are Lua shims that load only when a CVar is on. Details in section 6.

## Sources and how they are cited

| Key | Source | What it is |
|---|---|---|
| B-DD | https://worldofwarcraft.blizzard.com/en-us/news/24302097 | Blizzard news, "Class Deep Dives — Mage and Shaman", published 2026-10-07 |
| B-0924 | https://us.forums.blizzard.com/en/wow/raw/2360696/1 | Blizzard (Kaivax), beta development notes, first post, 2026-09-24 |
| B-1001 | https://us.forums.blizzard.com/en/wow/raw/2360696/4 | Same thread, post 4, 2026-10-01 |
| B-1015 | https://us.forums.blizzard.com/en/wow/raw/2360696/6 | Same thread, post 6, the October 15 build notes |
| B-1102 | https://us.forums.blizzard.com/en/wow/raw/2360696/9 | Same thread, post 9, the November 2 notes |
| B-HF | https://us.forums.blizzard.com/en/wow/raw/2403040/1 | Blizzard (Kaivax), "WoW: Forever Hotfixes", running list through 2026-12-03 |
| B-TUNE | https://us.forums.blizzard.com/en/wow/raw/2438971/1 | Blizzard (Kaivax), "Class Tuning Incoming – December 4, 7" |
| GD | https://wago.tools/db2/SpellEffect?build=1.60.1.71139 (and the other tables named below) | The client's own DB2 spell tables for build 1.60.1.71139, exported as CSV by wago.tools. Tables read: SpellEffect, SpellName, Spell, SpellMisc, SpellDuration, SpellRadius, SpellRange, SpellLevels, SpellCooldowns, SpellCastTimes, SpellTotems, TotemCategory, SummonProperties, SkillLineAbility, SkillLine, TraitDefinition |
| WH | https://nether.wowhead.com/forever/tooltip/spell/ID (page: https://www.wowhead.com/forever/spell=ID) | Wowhead's Forever database tooltip for each spell ID. The full pages returned 403 to my requests; the tooltip endpoint worked |
| WK | https://warcraft.wiki.gg/wiki/Shaman_abilities_(Forever) and the per-spell pages | Warcraft Wiki, read as raw wikitext |
| UI | https://github.com/Gethe/wow-ui-source/tree/forever | Blizzard UI source, `forever` branch, `version.txt` = 1.60.1.71139 |
| SP | https://github.com/taubut/ShamanPower (commit 34d1ae0, 2026-11-29) | Shipping Forever addon |
| TT | https://github.com/Xianghar/TotemTimers (commit 882493d, 2026-12-03) | Shipping Forever addon |
| FT | https://github.com/bverger/ForeverTotems (commit 4a499e4, 2026-11-27) | Shipping Forever addon |

Local copies of everything I downloaded are under
`<research-downloads>/dl-spells/`
(`wago/` = GD tables, `wowhead/` = WH tooltips, `blizz/` = Blizzard posts, `wiki/` = wikitext, `uisrc/` = UI source files, `scripts/` = the read-only parsers I wrote).

Note on GD: wago.tools is a third-party mirror of the client's data files, not a Blizzard site. I treat it as primary because it is the game's own data, and every figure I took from it matches the Wowhead tooltip for the same spell.

## 1. Who each totem reaches: the evidence

### 1.1 What Blizzard said

| Claim | Status | Source |
|---|---|---|
| "Resistance Totems now provide their resistance bonus to the entire raid group." | CONFIRMED | B-DD |
| "Grace of Air Totem, Strength of Earth Totem, Windfury Totem, and Flametongue Totem are now Raid wide." | CONFIRMED | B-1015 |
| Before that build, Windfury Totem and Flametongue Totem were described as "No longer a weapon enchantment, and now a party-wide buff." | CONFIRMED | B-DD |
| "Flametongue Totem and Windfury Totem now correctly only affect players." | CONFIRMED | B-1015 |
| "Grace of Air Totem is no longer exclusive with Windfury Totem and Flametongue Totem. Windfury Totem and Flametongue Totem retain their exclusivity." | CONFIRMED | B-1015 |
| "Flametongue Totem no longer stacks with Windfury Totem." Windfury and Grace of Air "no longer stack together even if used by different Shamans in the same group" (the Grace of Air part was lifted on October 15, above). | CONFIRMED | B-0924 |
| "Weapon imbues and Weapon totems can now be used at the same time", e.g. Windfury Weapon with Windfury Totem (hotfix of 2026-11-10). This reverses the deep dive's statement that a shaman with Windfury Weapon cannot benefit from Windfury Totem. | CONFIRMED | B-HF |
| No hotfix from launch through 2026-12-03, and nothing in the December 4 and 7 tuning, changes any totem's reach, range or duration. I read every Shaman entry in both. | CONFIRMED | B-HF, B-TUNE |
| "All totems that provide persistent buffs have their duration increased to 5 minutes from 2 minutes." "All totems now have a 1.0 second global cooldown, down from 1.5 seconds." | CONFIRMED | B-DD |

Blizzard published no statement about the reach of Stoneskin, Tremor, Windwall, Grounding, the cleansing totems or the three Water totems that heal or restore mana. For those the evidence is the tooltip and the client data below.

### 1.2 What the client data says

Each buff totem summons a totem unit that carries an aura spell. In the SpellEffect table the aura's effect type is 35 for the party-only totems and 65 for the raid-wide ones, with radius index 10 (30 yards in SpellRadius).

| Claim | Status | Source |
|---|---|---|
| Effect 65, radius 30 yd: Strength of Earth (8076 and ranks), Flametongue Totem (8230 and ranks), Windfury Totem (8515 and ranks), Grace of Air (8836 and ranks), Frost Resistance (8182 and ranks), Fire Resistance (8185 and ranks), Nature Resistance (10596 and ranks). | CONFIRMED | GD: SpellEffect, SpellRadius |
| Effect 35, radius 30 yd: Stoneskin (8072 and ranks), Windwall (15108 and ranks), Healing Stream (5672 and ranks), Mana Spring (5677 and ranks), Mana Tide (16191, 17355, 17360, 1325257), Grounding Totem (8178). | CONFIRMED | GD: SpellEffect, SpellRadius |
| Tremor (8146), Poison Cleansing (8168) and Disease Cleansing (8171) are pulsed effects with implicit targets 22 / 33 and a 30 yd radius. | CONFIRMED | GD: SpellEffect |
| Effect 35 is `SPELL_EFFECT_APPLY_AREA_AURA_PARTY`, effect 65 is `SPELL_EFFECT_APPLY_AREA_AURA_RAID`, target 33 is `TARGET_UNIT_SRC_AREA_PARTY`. | CONFIRMED as the names used in TrinityCore's source (a community server project, not Blizzard). They fit: every effect-35 totem's tooltip says "party members" or "group members", every effect-65 totem's says "party or raid members". | https://github.com/TrinityCore/TrinityCore/blob/master/src/server/game/Miscellaneous/SharedDefines.h ; WH |
| The aura spells above were matched to their totems by name and by matching values (the buff amount equals the tooltip amount). The link from a totem unit to its aura is server data that the client files do not contain. TotemTimers lists the same buff IDs for the same totems. | CONFIRMED (the matching); the link itself is UNVERIFIED | GD; TT `Camelot/TotemData.lua` lines 151-245, 354-370 |

### 1.3 What the tooltips say

Wording per totem is in the table in section 2 (column "Tooltip wording"). All read from WH; the wiki's Forever infoboxes carry the same text for the totems it covers (WK).

### 1.4 What shipping addons assume

| Claim | Status | Source |
|---|---|---|
| ShamanPower treats Strength of Earth, Windfury, Grace of Air, Flametongue and the three resistance totems as raid-wide, and "the rest stay party-wide". Its auto-assign gives each raid-wide totem to one shaman in the raid and assigns the others by each party's makeup. | CONFIRMED | SP `ShamanPowerResist.lua` lines 4-7, 187-190; `ShamanPower.lua` lines 21097-21100; `CHANGELOG.md` lines 295, 387, 418 |
| ShamanPower treats `party1-4` as "your subgroup inside a raid" and reads each shaman's subgroup from `GetRaidRosterInfo`. | CONFIRMED | SP `ShamanPower.lua` lines 19955, 20691 |

## 2. Every totem

Element and slot come from the summon effect's SummonProperties row (slot 1 Fire, 2 Earth, 3 Water, 4 Air), which matches `FIRE_TOTEM_SLOT = 1`, `EARTH_TOTEM_SLOT = 2`, `WATER_TOTEM_SLOT = 3`, `AIR_TOTEM_SLOT = 4` in the UI source (`Blizzard_FrameXMLBase/Constants.lua` lines 226-229). Rank IDs are written `id@level`. Levels are SpellLevels in GD and equal the "Requires level" line in WH. Duration is the summon spell's SpellDuration. Every row is CONFIRMED on GD and WH unless a cell says otherwise.

Every totem spell also requires the matching totem item as a tool ("Tools: Earth Totem" and so on; GD SpellTotems, WH). All totem spells are instant with a 1.0 s global cooldown (GD SpellCooldowns `StartRecoveryTime` 1000).

### Earth (slot 2)

| Totem | Rank IDs @ level | Duration | Cooldown | Reach | Tooltip wording (WH) |
|---|---|---|---|---|---|
| Stoneskin Totem | 8071@4, 8154@14, 8155@24, 10406@34, 10407@44, 10408@54 | 5 min | none | **Party**, 30 yd | "protects party members within 30 yards" |
| Earthbind Totem | 2484@6 (one rank) | 45 s | 15 s | Enemies within 10 yd | "slows the movement speed of enemies within 10 yards" |
| Stoneclaw Totem | 5730@8, 6390@18, 6391@28, 6392@38, 10427@48, 10428@58 | 15 s | 30 s | Enemies within 8 yd | "taunts creatures within 8 yards" |
| Strength of Earth Totem | 8075@10, 8160@24, 8161@38, 10442@52, 25361@60 | 5 min | none | **Raid**, 30 yd | "increases the strength of party or raid members within 30 yards" |
| Tremor Totem | 8143@18 (one rank) | 5 min | none | **Party**, 30 yd | "removing Fear, Charm and Sleep effects from party members within 30 yards" |

- Stoneskin is taught by the quest Call of Earth (WK). CONFIRMED on WK only.
- The wiki's Tremor Totem infobox lists a 1 minute cooldown. GD and WH show none. I follow the game data.

### Fire (slot 1)

| Totem | Rank IDs @ level | Duration | Cooldown | Reach | Tooltip wording (WH) |
|---|---|---|---|---|---|
| Searing Totem | 3599@10, 6363@20, 6364@30, 6365@40, 10437@50, 10438@60 | 30, 35, 40, 45, 50, 55 s by rank | none | One enemy within 20 yd | "repeatedly attacks an enemy within 20 yards" |
| Frost Resistance Totem | 8181@24, 10478@38, 10479@54 | 5 min | none | **Raid**, 30 yd | "increases party and raid members' frost resistance by 30, if within 30 yards" |
| Magma Totem | 8190@26, 10585@36, 10586@46, 10587@56 | 20 s | none | Enemies within 8 yd | "causes 20 Fire damage to creatures within 8 yards every 2 seconds" |
| Flametongue Totem | 8227@28, 8249@38, 10526@48, 16387@58 | 5 min | none | **Raid**, 30 yd, players only | "all party or raid members ... within 30 yards" |

- Searing Totem is taught by the quest Call of Fire (WK). CONFIRMED on WK only.
- Frost Resistance Totem is a Fire totem and Fire Resistance Totem is a Water totem. CONFIRMED on GD.
- Flametongue and Windfury Totem are exclusive with each other (B-1015).

### Water (slot 3)

| Totem | Rank IDs @ level | Duration | Cooldown | Reach | Tooltip wording (WH) |
|---|---|---|---|---|---|
| Healing Stream Totem | 5394@20, 6375@30, 6377@40, 10462@50, 10463@60 | 5 min | none | **Party**, 30 yd | "heals group members within 30 yards" |
| Poison Cleansing Totem | 8166@22 (one rank) | 5 min | none | **Party**, 30 yd | "remove 1 poison effect from party members within 30 yards every 5 seconds" |
| Mana Spring Totem | 5675@26, 10495@36, 10496@46, 10497@56 | 5 min | none | **Party**, 30 yd | "restores 4 mana every 2 seconds to group members within 30 yards" |
| Fire Resistance Totem | 8184@28, 10537@42, 10538@58 | 5 min | none | **Raid**, 30 yd | "increases the fire resistance of party or raid members within 30 yards" |
| Disease Cleansing Totem | 8170@38 (one rank) | 5 min | none | **Party**, 30 yd | "remove 1 disease effect from party members within 30 yards every 5 seconds" |
| Mana Tide Totem | 16190 (talent), 17354@38, 17359@48, 1325256@58 | 12 s per tooltip (13 s in SpellDuration) | 5 min | **Party**, 30 yd | "restores 88 mana every 3 seconds to group members within 30 yards" |

- Healing Stream is taught by the quest Call of Water (WK). CONFIRMED on WK only.
- Mana Tide rank 1 is a Restoration talent (it has a TraitDefinition row in GD); Blizzard calls it the 16-point talent (B-DD) and lists its ranks at levels 25, 38, 48, 58 (B-1015). Rank 4 (1325256) is new to Forever.
- ShamanPower's duration table still lists Disease Cleansing Totem as 120 s (`ShamanPowerValues.lua` line 984). Blizzard fixed it to 5 minutes in the 2026-10-01 build (B-1001) and GD shows 300 s.

### Air (slot 4)

| Totem | Rank IDs @ level | Duration | Cooldown | Reach | Tooltip wording (WH) |
|---|---|---|---|---|---|
| Grounding Totem | 8177@30 (one rank) | 45 s | 15 s | **Party**, 30 yd per GD | "redirect one harmful spell cast on a nearby party member to itself every 10 seconds" |
| Nature Resistance Totem | 10595@30, 10600@44, 10601@60 | 5 min | none | **Raid**, 30 yd | "increases the nature resistance of party and raid members within 30 yards" |
| Windfury Totem | 8512@32, 10613@42, 10614@52 | 5 min | none | **Raid**, 30 yd, players only | "all party or raid members within 30 yards" |
| Sentry Totem | 6495@34 (one rank) | 5 min | none | Shaman only (vision) | "allows vision of nearby area and warns of enemies that attack it" |
| Windwall Totem | 15107@36, 15111@46, 15112@56 | 5 min | none | **Party**, 30 yd | "protects party members within 30 yards" |
| Grace of Air Totem | 8835@42, 10627@56, 25359@60 | 5 min | none | **Raid**, 30 yd | "increases the agility of party or raid members within 30 yards" |

- Grounding Totem "is now correctly destroyed after redirecting a spell" (B-1015), which reads oddly against the tooltip's "every 10 seconds". Which behaviour is live needs an in-game check.

### Totems that are not in Forever

| Claim | Status | Source |
|---|---|---|
| Fire Nova Totem: "Fire Nova Totem has been removed and replaced with a new Fire Nova spell." Its IDs (1535, 8498, 8499, 11314, 11315) have no SpellName row and return "Entity not found" on Wowhead's Forever database. | CONFIRMED | B-DD; GD SpellName; WH |
| Tranquil Air Totem: "Tranquil Air Totem: Removed." 25908 has no name row; a SkillLineAbility row remains with AcquireMethod 3 and no trait. | CONFIRMED | B-DD; GD |
| Totem of Wrath (30706), Wrath of Air (3738), Earth Elemental (2062), Fire Elemental (2894): no name row, not on Wowhead Forever. | CONFIRMED absent from data | GD; WH |
| Decoy Totem (425874, a Season of Discovery spell) has data rows and a Wowhead tooltip, but AcquireMethod 3 and no TraitDefinition, and is on no Forever ability or talent list. Treat as not obtainable. | Data CONFIRMED; "not obtainable" UNVERIFIED | GD; WK |

## 3. Call spells and totem management

| Spell | ID | Level | Cast | Notes | Status | Source |
|---|---|---|---|---|---|---|
| Call of the Elements | 66842 | 20 | 3 s | "Simultaneously places up to 4 totems specified in the Totem Bar." Learning it unlocks the totem bar; costs the sum of the four totems' mana. | CONFIRMED | GD; WH; B-DD |
| Call of the Ancestors | 66843 | 30 | 3 s | Second preset page | CONFIRMED | GD; WH |
| Call of the Spirits | 66844 | 40 | 3 s | Third preset page | CONFIRMED | GD; WH |
| Totemic Recall | 36936 | 20 | instant | "Returns your totems to the earth, giving you 25% of the mana required to cast each totem destroyed" | CONFIRMED | GD; WH; B-DD |
| Totemic Call | 437009 | 22 | instant, 30 yd, 30 s cooldown, 25% of base mana | "Relocates your active totems to your location." | CONFIRMED | GD; WH; B-1102 |
| Totemic Projection | none | | | "Totemic Projection renamed Totemic Call. It now teleports the Shaman's totems to the Shaman's own location, and its cooldown is reduced to 30 seconds." The retail IDs 108270 and 108287 have no name row. | CONFIRMED | B-1102; GD |

- Level conflict: Blizzard's October 7 article says Call of the Spirits is learned at 30 and Call of the Ancestors at 40. The client data, Wowhead and the wiki all say Ancestors 30, Spirits 40. I follow the game data. CONFIRMED that the sources conflict.
- The UI source lists `TOTEM_MULTI_CAST_SUMMON_SPELLS = { 66842, 66843, 66844 }` and `TOTEM_MULTI_CAST_RECALL_SPELLS = { 36936 }` (`Blizzard_FrameXMLBase/Constants.lua` lines 240-248). Totemic Call is not on Blizzard's totem bar. CONFIRMED (UI).
- ForeverTotems uses 108270 for "Totemic Projection" (`TotemBar.lua` line 72). That ID does not exist in the Forever data, so that addon's entry is stale. TotemTimers and ShamanPower use 437009. CONFIRMED (FT, TT `Camelot/TotemData.lua` line 79, SP `ShamanPower.lua` line 11196).
- Fire Nova (the spell that replaces the totem): 408341@12, 408342@22, 408343@32, 408344@42, 408345@52; instant, 10 s cooldown; "Instantly inflicts ... fire damage to enemies within 10 yd of your active Fire totem." CONFIRMED (GD; WH).

## 4. Weapon imbues and shields

All CONFIRMED on GD and WH. Imbues last 60 minutes ("Lasts for 60 minutes" in every tooltip; B-DD: "increased to 60 minutes from 5 minutes" and they can coexist with sharpening stones and oils).

| Spell | Rank IDs @ level |
|---|---|
| Rockbiter Weapon | 8017@1, 8018@8, 8019@16, 10399@24, 16314@34, 16315@44, 16316@54 |
| Flametongue Weapon | 8024@10, 8027@18, 8030@26, 16339@36, 16341@46, 16342@56 |
| Frostbrand Weapon | 8033@20, 8038@28, 10456@38, 16355@48, 16356@58 |
| Windfury Weapon | 8232@30, 8235@40, 10486@50, 16362@60 |
| Lightning Shield | 324@8, 325@16, 905@24, 945@32, 8134@40, 10431@48, 10432@56 (10 min) |
| Water Shield | 408510, one rank, Restoration talent, tooltip "Requires level 20" (10 min) |

| Claim | Status | Source |
|---|---|---|
| Water Shield is "a new 11-point gold medal talent"; "Only one shield can be active at a time." It has a TraitDefinition row (134193). | CONFIRMED | B-DD; GD TraitDefinition |
| Earth Shield: 408514 (and 974) have data rows and Wowhead tooltips, but 408514 has AcquireMethod 3 with no TraitDefinition, 974 has no SkillLineAbility row, and Earth Shield is on neither the wiki's Forever ability list nor its talent list. | CONFIRMED | GD; WK |
| "WoW Forever has no Earth Shield" (TotemTimers); ShamanPower marks 974, 32593, 32594 and 408514 as unobtainable for the same data reason. | CONFIRMED as the authors' statements | TT `Camelot/TotemData.lua` line 322; SP `SPCompat.lua` lines 997-1004 |
| So Earth Shield cannot be learned on Forever. | UNVERIFIED (inference from the above; an in-game check would settle it) | |
| Lightning Shield IDs 26363-26370 also sit in the Enhancement skill line with no class mask. They are not the castable ranks. | CONFIRMED (data); the reading is mine | GD SkillLineAbility |

## 5. Other castable shaman spells a wheel category could hold

From GD SkillLineAbility for the three shaman skill lines (373 Enhancement, 374 Restoration, 375 Elemental Combat), active spells only, cross-checked against WK's ability and talent lists. CONFIRMED on GD; names of talents CONFIRMED on WK.

| Spell | Rank IDs @ level |
|---|---|
| Lightning Bolt | 403@1, 529@8, 548@14, 915@20, 943@26, 6041@32, 10391@38, 10392@44, 15207@50, 15208@56 |
| Chain Lightning | 421@32, 930@40, 2860@48, 10605@56 |
| Earth Shock | 8042@4, 8044@8, 8045@14, 8046@24, 10412@36, 10413@48, 10414@60 |
| Flame Shock | 8050@10, 8052@18, 8053@28, 10447@40, 10448@52, 29228@60 |
| Frost Shock | 8056@20, 8058@34, 10472@46, 10473@58 |
| Purge | 370@12, 8012@32 |
| Healing Wave | 331@1, 332@6, 547@12, 913@18, 939@24, 959@32, 8005@40, 10395@48, 10396@56, 25357@60 |
| Lesser Healing Wave | 8004@20, 8008@28, 8010@36, 10466@44, 10467@52, 10468@60 |
| Chain Heal | 1064@40, 10622@46, 10623@54 |
| Ancestral Spirit | 2008@12, 20609@24, 20610@36, 20776@48, 20777@60 |
| Cure Poison / Cure Disease | 526@16 / 2870@22 |
| Ghost Wolf, Astral Recall, Far Sight | 2645@20, 556@30, 6196@26 |
| Water Breathing, Water Walking | 131@22, 546@28 |
| Reincarnation | 20608 (passive) / 21169 |
| Talents: Stormstrike, Rage of the Farseer, Lightning Mastery, Nature's Swiftness, Riptide | 17364; 425336; 16166; 16188; 408521 (rank 1), 1239242@50, 1239243@60 |

- Lava Burst was removed on November 2 ("Lava Burst: Removed. Replaced with Call of Thunder"); Elemental Mastery was renamed Lightning Mastery (B-1102). CONFIRMED.
- Season of Discovery leftovers present in the data with AcquireMethod 3 and no trait (Lava Lash 408507, Molten Blast 425339, Spirit of the Alpha 408696, Healing Rain 415236, Ancestral Guidance 409324, Decoy Totem, Earth Shield) are on no Forever ability or talent list. TotemTimers still carries their IDs. Treat as not obtainable. UNVERIFIED (inference).

## 6. How an addon finds the highest rank the player knows

Forever has spell ranks, and the spellbook shows them: the Camelot spellbook adds an "All Ranks" checkbox for every class except Rogue and Warrior (`Blizzard_PlayerSpells/Camelot/SpellBook/Blizzard_SpellBookFrame.lua`, `SetupAllRanksCheckbox`). CONFIRMED (UI).

### Functions confirmed to exist in the Forever UI source

| Function | What the source says | Status | Source (UI) |
|---|---|---|---|
| `C_SpellBook.IsSpellKnown(spellID [, spellBank])` | "Returns true if a player knows a spell. This function can also return true for spells that aren't in the spellbook, such as temporarily-granted abilities" | CONFIRMED | `Blizzard_APIDocumentationGenerated/SpellBookDocumentation.lua` line 738 |
| `C_SpellBook.IsSpellInSpellBook(spellID [, spellBank, includeOverrides])` | "Returns true if a spell should be found in the spellbook. This function can also return true for spells that aren't known, such as override spells granted by an aura linked to class talents" | CONFIRMED | same file, line 720 |
| `C_SpellBook.IsSpellKnownOrInSpellBook(spellID [, spellBank, includeOverrides])` | "Returns true if a spell is considered to be known or present in the spellbook" | CONFIRMED | same file, line 755 |
| `C_SpellBook.IsSpellBookItemLowRank(slotIndex, spellBank)` | "Returns true if the SpellBookItem is a lower rank of a known higher rank spell." | CONFIRMED | same file, line 651 |
| `C_SpellBook.GetNumSpellBookSkillLines`, `GetSpellBookSkillLineInfo`, `GetSpellBookItemInfo`, `FindBaseSpellByID`, `FindSpellOverrideByID`, `FindSpellBookSlotForSpell` | Spellbook walk and override lookups. `SpellBookItemInfo` carries `actionID`, `spellID`, `name`, `subName`, `isPassive`. | CONFIRMED | same file |
| `C_Spell.GetSpellIDForSpellIdentifier(nameOrID)` | "Meant primarily for getting a spell id from a spell name or link ... Using name will always check for an override on that spell; If passed a spell ID, will return same id as was passed" | CONFIRMED | `Blizzard_APIDocumentationGenerated/SpellDocumentation.lua` line 399 |
| `C_Spell.GetSpellName`, `GetSpellInfo`, `GetSpellSubtext`, `GetSpellTexture`, `GetSpellLevelLearned`, `GetBaseSpell`, `GetOverrideSpell`, `DoesSpellExist` | Present. `GetSpellSubtext` "May be empty if spell's data isn't loaded yet; Listen for SPELL_TEXT_UPDATE". | CONFIRMED | same file |
| `GetMultiCastTotemSpells(slot)` and `SetMultiCastSpell(action, spellID)` | Not in the generated API docs, but called by Blizzard's own totem bar and exported to the restricted environment. | CONFIRMED | `Blizzard_ActionBar/Shared/MultiCastActionBarFrame.lua` lines 275, 522, 625; `RestrictedEnvironment.lua` line 144 |
| `IsPlayerSpell`, `IsSpellKnown`, `IsSpellKnownOrOverridesKnown` (globals) | **Not native.** They are Lua shims in the addon `Blizzard_DeprecatedSpellBook`, defined only when the CVar `loadDeprecationFallbacks` is true. `IsPlayerSpell(id)` calls `C_SpellBook.IsSpellKnown(id, Player)`; `IsSpellKnown(id)` calls `C_SpellBook.IsSpellInSpellBook(id, bank, false)`; `IsSpellKnownOrOverridesKnown(id)` calls it with `true`. | CONFIRMED | `Blizzard_DeprecatedSpellBook/Deprecated_SpellBook.lua` |
| Events `SPELLS_CHANGED`, `LEARNED_SPELL_IN_SKILL_LINE` | Listed as `SpellsChanged`, `LearnedSpellInSkillLine`. Use them to recompute ranks. | CONFIRMED | `SpellBookDocumentation.lua` lines 849, 966 |

Blizzard's own totem bar decides whether the player knows a Call spell with `C_SpellBook.IsSpellInSpellBook(spellId, Enum.SpellBookSpellBank.Player, false)` (`MultiCastActionBarFrame.lua` lines 947-950, 1028-1031). CONFIRMED (UI).

### What shipping addons do

| Approach | Status | Source |
|---|---|---|
| **Rank table, highest first (ShamanPower).** A hard-coded list of every rank ID per spell, read "from each client's own game data"; `HighestKnownRank(id)` walks it from the top and returns the first ID for which `IsSpellKnown` or `IsPlayerSpell` is true. ShamanPower defines those two itself from `C_SpellBook` when the globals are nil, noting they "only exist on the Mainline line behind the loadDeprecationFallbacks CVar, so they can be nil". It asks by ID, never by name, because "a name also matched other spells (Flametongue Totem through Flametongue Weapon, Nature Resistance Totem through the Tauren racial)". | CONFIRMED | SP `SPCompat.lua` lines 414-445, 529-579, 675-720 |
| **By name (TotemTimers).** `C_Spell.GetSpellIDForSpellIdentifier(C_Spell.GetSpellName(rank1ID))`, treated as "the known spells with their highest known rank". It calls the globals `IsPlayerSpell` and `IsSpellKnownOrOverridesKnown` bare. | CONFIRMED that the addon does this; that the call returns the highest known rank on Forever is UNVERIFIED | TT `Spells.lua` lines 41, 48, 105-118, 207-216 |
| **Totem bar list (ShamanPower, ForeverTotems).** `GetMultiCastTotemSpells(slot)` with slot 1-4 (Fire, Earth, Water, Air) returns the spell IDs the totem bar accepts for that element. ShamanPower: "The slot list holds the rank the player would cast", and it can list a lower rank too, so it picks the highest ID of the family present in the list (a user reported Searing and Windfury dropping at rank 1 before that fix). ForeverTotems matches the list by spell name. | CONFIRMED as addon behaviour and comments; the return contents are UNVERIFIED | SP `ShamanPowerTotemSets.lua` lines 160-196; FT `TotemBar.lua` lines 152-187 |
| **Spellbook walk (ForeverTotems).** Iterates `C_SpellBook.GetSpellBookItemInfo` over every skill line and keeps non-passive spells. | CONFIRMED | FT `Core.lua` lines 211-241 |

### Recommendation

1. Ship a rank table per spell family (the IDs in sections 2 to 5) and test it highest first with `C_SpellBook.IsSpellKnown(id)`, falling back to `C_SpellBook.IsSpellInSpellBook(id, Enum.SpellBookSpellBank.Player, false)`. Both are documented in the Forever source and need no CVar.
2. Do not call the bare globals `IsPlayerSpell` / `IsSpellKnown` without a nil guard.
3. When writing a totem into a Call preset, take the ID from `GetMultiCastTotemSpells(slot)` and prefer the highest rank it lists.
4. Recompute on `SPELLS_CHANGED`.

That (1) returns true only for ranks the character has actually trained, and how a known higher rank affects the answer for a lower rank's ID, is UNVERIFIED and needs an in-game check. ShamanPower notes that "Classic can know a higher rank without reporting rank 1", which is why it walks from the top.

## 7. Corrections to the earlier notes

| Earlier note (`research-wow-forever-totem-addons.md`, section 2) | Finding | Status |
|---|---|---|
| Whether Fire Nova Totem exists: unverified | It does not. 408341 is the Fire Nova spell that replaced it. | CONFIRMED (B-DD, GD) |
| Totemic Projection, spell ID 108270, "new baseline ability" | Renamed Totemic Call on November 2; the ID is 437009; 108270 is not in the Forever data. | CONFIRMED (B-1102, GD) |
| Tranquil Air "presumably absent" | Removed by Blizzard. | CONFIRMED (B-DD) |
| Call of the Elements 3 s cast: unverified | 3 s for all three Call spells. | CONFIRMED (GD, WH) |
| Mana Tide 16190 "Restoration talent" with no ranks listed | Four ranks: 16190, 17354, 17359, 1325256. | CONFIRMED (GD, WH) |
| No statement on reach | Mixed party and raid; see the Answer. | CONFIRMED |

## Could not confirm / needs an in-game check

1. **"Party" inside a raid.** That a party-only totem reaches exactly the shaman's own raid subgroup, and that moving the shaman between subgroups moves the buff. Standard engine behaviour and ShamanPower's working assumption, but no Forever source states it.
2. **Totem to aura link.** I matched each totem to its aura spell by name and value. A check of the buff a party member and an out-of-party raid member actually receive from each totem would close this.
3. **Pets and "players only".** Blizzard says Flametongue and Windfury Totem "only affect players". Whether the other raid-wide and party totems reach pets was not checked.
4. **Earth Shield, Decoy Totem and the other Season of Discovery leftovers** are inferred unobtainable from the data pattern and their absence from the wiki lists. A trainer and talent-tree look would confirm.
5. **Grounding Totem**: the 30 yd radius is from the data (the tooltip says "nearby"), and the tooltip's "every 10 seconds" conflicts with the October 15 note that it is destroyed after one redirect.
6. **Mana Tide duration**: tooltip 12 s, SpellDuration 13 s.
7. **Call spell levels**: Blizzard's article (Spirits 30, Ancestors 40) conflicts with the game data (Ancestors 30, Spirits 40).
8. **API behaviour**: what `C_SpellBook.IsSpellKnown` returns for a lower rank once a higher one is trained; whether `C_Spell.GetSpellIDForSpellIdentifier(name)` returns the highest known rank; what `GetMultiCastTotemSpells` returns before Call of the Elements is learned at 20 and whether it lists lower ranks; the default of the CVar `loadDeprecationFallbacks`; whether a spellbook walk returns lower ranks when "All Ranks" is off.
9. **Totem tool items**: every totem spell lists the element's totem item as a tool. Which quest grants each (Call of Earth, Fire, Water per the wiki; Air not read) and whether an addon can detect a missing one was not researched.
10. **Wowhead full spell pages** returned 403; I read Wowhead's tooltip endpoint only, so its per-effect breakdown was not seen. The same facts came from the client data.
11. **Anything after build 1.60.1.71139.** The December 4 and 7 tuning has no totem changes, but a later build could change reach again, as the October 15 build did.
