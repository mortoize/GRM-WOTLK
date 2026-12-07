# Builds and profiles

BUILD 1 / BUILD 2

Talent group 1 and talent group 2 are neutral build slots. They do not mean main-spec and off-spec. GearScore belongs to the equipped gear for the active build; inactive gear stored in bags cannot be scored as if it were equipped.

Spec, GearScore and professions are independent optional components. A partially known profile remains useful. Manual values are editable fallbacks. The next successful observation of the same component becomes authoritative automatically; a failed inspect must not erase a known component.

Canonical full example:
Ret/Holy, 6.2k/4.3k (Eng, JC)

The native note limit is 31 bytes. Punctuation is compacted as needed; a QDKP2 payload is never truncated.

GRM requests inspection through InspectData. GearLensScore is a separate versioned metric read from InspectData. Informal notes such as 6.3 MM and Prot 5.4 / Holy 5.3 are interpreted for display. The tank shorthand is class-scoped and explicit specs take priority. Automatic note writes use stricter validation.

GS and GLS are saved independently for Build 1 and Build 2 when those builds are equipped and observed. Each GLS carries its GearLens profile, formula version, input identity, observation time and partial-estimate flag. The current InspectData snapshot must match the actual equipment and active talents before GRM records it. A changed set without a valid new GLS clears the former GLS for that build. The other build retains its own observed value.

Stored GLS remains available after logout and is part of the public synchronized profile. A reader can view the shared result without inspecting that character locally. GearLens 0.10.0-RC1 supplies original GS even when its compatibility API is disabled. The native Guild Note uses the compact GS-based format, while GLS travels in addon profile data. Older GRM peers receive the compatible GS-only profile. Upgraded peers exchange both scores.

Automatic capture waits for complete talent ranks and equipment data, then for 10 seconds without a real change. A talent switch does not equip gear: old unchanged gear stays pending unless an exact known build/set matches. Unknown shared or unusual player gear can be acknowledged with /grm confirmgear; stability still applies. Chicken trinket 10725 and combat postpone capture. Stat matching and quiet time cannot prove an arbitrary newly changed set is the intended final set.

More than 50% intrinsic-resilience pieces among equipped noncosmetic items means PvP. Capture and automatic Guild Note updates are skipped while keeping the last reliable PvE profile. One or two pieces are acceptable; gem/enchant resilience is excluded. Returning to PvE requires a fresh stability wait. /grm confirmgear cannot bypass PvP exclusion.

Automatic Guild Note writes require a fresh stable observation and changed data, with at least 60 seconds between actual writes per character. Same spec/GS pairs in a different order, aliases and published GS precision do not cause rewrites. Spec/GS association and duplicate builds are preserved.

Shared profiles contain an explicit allowlist of build, score and profession values. Raw profile tables, internal caches and managed Officer Note payloads are not sent as public profile data.

A viewer can automatically report observations about its own character to an authorized profile publisher. This is not permission to edit other characters. Manual profile requests still require officer approval.
